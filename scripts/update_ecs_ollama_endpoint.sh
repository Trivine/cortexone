#!/bin/bash
# Script to update ECS task definition with Ollama EC2 endpoint after deployment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

echo "🔧 Updating ECS task definition with Ollama EC2 endpoint..."

# Get Ollama endpoint from Terraform
cd "$TERRAFORM_DIR"
OLLAMA_ENDPOINT=$(terraform output -raw ollama_endpoint 2>/dev/null || echo "")

if [ -z "$OLLAMA_ENDPOINT" ]; then
    echo "❌ Error: Could not get Ollama endpoint from Terraform"
    echo "   Make sure Ollama EC2 is deployed first: terraform apply"
    exit 1
fi

echo "✅ Ollama endpoint: $OLLAMA_ENDPOINT"

# Get current task definition and save to temp file
TEMP_FILE=$(mktemp)
aws ecs describe-task-definition \
    --task-definition cortexone-agent-dev \
    --region us-east-1 \
    --query 'taskDefinition' \
    --output json > "$TEMP_FILE"

# Update OLLAMA_BASE_URL using jq
jq --arg endpoint "$OLLAMA_ENDPOINT" \
   '.containerDefinitions[0].environment = (.containerDefinitions[0].environment | map(if .name == "OLLAMA_BASE_URL" then .value = $endpoint else . end))' \
   "$TEMP_FILE" > "${TEMP_FILE}.updated"

# Remove fields that can't be specified when registering a new task definition
jq 'del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)' \
   "${TEMP_FILE}.updated" > "${TEMP_FILE}.final"

# Register new task definition
echo "📝 Registering new task definition..."
NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
    --cli-input-json "file://${TEMP_FILE}.final" \
    --region us-east-1 \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text)

echo "✅ New task definition registered: $NEW_TASK_DEF_ARN"

# Update ECS service to use new task definition
echo "🔄 Updating ECS service..."
aws ecs update-service \
    --cluster cortexone-agent-dev-cluster \
    --service cortexone-agent-dev-service \
    --task-definition "$NEW_TASK_DEF_ARN" \
    --force-new-deployment \
    --region us-east-1 \
    > /dev/null

echo "✅ ECS service updated with new Ollama endpoint"
echo ""
echo "⏳ Wait 2-3 minutes for new tasks to start..."
echo "   Monitor: aws ecs describe-services --cluster cortexone-agent-dev-cluster --services cortexone-agent-dev-service --region us-east-1"

# Cleanup
rm -f "$TEMP_FILE" "${TEMP_FILE}.updated" "${TEMP_FILE}.final"
