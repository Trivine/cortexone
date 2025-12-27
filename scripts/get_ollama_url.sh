#!/bin/bash
# Script to get the Ollama connection URL

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔗 OLLAMA CONNECTION URL - $ENVIRONMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

cd "$TERRAFORM_DIR"

# Get from Terraform output
echo "1️⃣  From Terraform Output:"
echo "─────────────────────────────────────────"
OLLAMA_ENDPOINT=$(terraform output -raw ollama_endpoint 2>/dev/null || echo "")
if [ -n "$OLLAMA_ENDPOINT" ] && [ "$OLLAMA_ENDPOINT" != "null" ]; then
    echo "   ✅ $OLLAMA_ENDPOINT"
else
    echo "   ❌ Not found in Terraform output"
fi
echo ""

# Get from ECS task definition
echo "2️⃣  From ECS Task Definition:"
echo "─────────────────────────────────────────"
TASK_DEF_ENV=$(aws ecs describe-task-definition \
    --task-definition cortexone-agent-dev \
    --region us-east-1 \
    --query 'taskDefinition.containerDefinitions[0].environment[?name==`OLLAMA_BASE_URL`].value' \
    --output text 2>/dev/null || echo "")
if [ -n "$TASK_DEF_ENV" ] && [ "$TASK_DEF_ENV" != "None" ]; then
    echo "   ✅ $TASK_DEF_ENV"
else
    echo "   ❌ Not found in task definition"
fi
echo ""

# Get from EC2 instance directly
echo "3️⃣  From EC2 Instance:"
echo "─────────────────────────────────────────"
INSTANCE_ID=$(terraform output -raw ollama_instance_id 2>/dev/null || echo "")
if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" == "null" ]; then
    # Try to find by tag
    INSTANCE_ID=$(aws ec2 describe-instances \
        --region us-east-1 \
        --filters "Name=tag:Name,Values=cortexone-agent-dev-ollama" \
        --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' \
        --output text 2>/dev/null | grep -v terminated | head -1 | awk '{print $1}' || echo "")
fi

if [ -n "$INSTANCE_ID" ] && [ "$INSTANCE_ID" != "null" ]; then
    INSTANCE_STATE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region us-east-1 \
        --query 'Reservations[0].Instances[0].State.Name' \
        --output text 2>/dev/null || echo "unknown")
    
    if [ "$INSTANCE_STATE" == "running" ]; then
        PRIVATE_IP=$(aws ec2 describe-instances \
            --instance-ids "$INSTANCE_ID" \
            --region us-east-1 \
            --query 'Reservations[0].Instances[0].PrivateIpAddress' \
            --output text 2>/dev/null || echo "")
        
        if [ -n "$PRIVATE_IP" ]; then
            EC2_ENDPOINT="http://${PRIVATE_IP}:11434"
            echo "   ✅ $EC2_ENDPOINT"
            echo "   Instance ID: $INSTANCE_ID"
            echo "   State: $INSTANCE_STATE"
        else
            echo "   ⚠️  Instance running but IP not found"
        fi
    else
        echo "   ⚠️  Instance state: $INSTANCE_STATE"
        echo "   (Instance must be running to get IP)"
    fi
else
    echo "   ❌ EC2 instance not found"
fi
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 SUMMARY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ -n "$OLLAMA_ENDPOINT" ] && [ "$OLLAMA_ENDPOINT" != "null" ]; then
    echo "✅ Ollama Connection URL (from Terraform):"
    echo "   $OLLAMA_ENDPOINT"
    echo ""
    
    if [ "$OLLAMA_ENDPOINT" == "$TASK_DEF_ENV" ]; then
        echo "✅ ECS task definition matches Terraform output"
    else
        echo "⚠️  ECS task definition differs from Terraform output"
        echo "   Run: ./scripts/update_ecs_ollama_endpoint.sh $ENVIRONMENT"
    fi
else
    echo "❌ Ollama endpoint not found"
    echo "   Make sure Ollama EC2 is deployed:"
    echo "   cd terraform/environments/$ENVIRONMENT && terraform apply"
fi

echo ""
echo "💡 This URL is used by ECS tasks to connect to Ollama"
echo "   It should be a private IP address (for VPC communication)"
echo "   Format: http://<private_ip>:11434"
echo ""

cd "$PROJECT_ROOT"

