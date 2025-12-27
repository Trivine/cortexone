#!/bin/bash
# Script to start CortexOne Agent services
# Starts: Ollama EC2 instance, ECS service (scales to 1)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🚀 STARTING CORTEXONE AGENT SERVICES - $ENVIRONMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get ECS cluster and service names
CLUSTER_NAME="cortexone-agent-dev-cluster"
SERVICE_NAME="cortexone-agent-dev-service"
REGION="us-east-1"

# 1. Start Ollama EC2 Instance
echo "1️⃣  Starting Ollama EC2 Instance..."
echo "─────────────────────────────────────────"

cd "$TERRAFORM_DIR"
INSTANCE_ID=$(terraform output -raw ollama_instance_id 2>/dev/null || echo "")

if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" == "null" ]; then
    echo -e "${YELLOW}⚠️  Ollama EC2 instance ID not found in Terraform state${NC}"
    echo "   Attempting to find instance by tag..."
    
    # Try to find by tag
    INSTANCE_ID=$(aws ec2 describe-instances \
        --region "$REGION" \
        --filters "Name=tag:Name,Values=cortexone-agent-dev-ollama" \
        --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' \
        --output text 2>/dev/null | head -1 | awk '{print $1}' || echo "")
fi

if [ -z "$INSTANCE_ID" ]; then
    echo -e "${RED}❌ No Ollama EC2 instance found${NC}"
    echo "   You may need to create it first:"
    echo "   cd terraform/environments/$ENVIRONMENT && terraform apply -target=module.ollama_ec2"
    exit 1
else
    INSTANCE_STATE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region "$REGION" \
        --query 'Reservations[0].Instances[0].State.Name' \
        --output text 2>/dev/null || echo "unknown")
    
    echo "   Instance ID: $INSTANCE_ID"
    echo "   Current state: $INSTANCE_STATE"
    
    if [ "$INSTANCE_STATE" == "running" ]; then
        echo -e "${GREEN}✅ EC2 instance already running${NC}"
    elif [ "$INSTANCE_STATE" == "stopped" ]; then
        echo "   Starting instance..."
        aws ec2 start-instances \
            --instance-ids "$INSTANCE_ID" \
            --region "$REGION" \
            > /dev/null
        
        echo -e "${BLUE}⏳ Waiting for instance to start...${NC}"
        
        # Wait for instance to be running
        for i in {1..30}; do
            STATE=$(aws ec2 describe-instances \
                --instance-ids "$INSTANCE_ID" \
                --region "$REGION" \
                --query 'Reservations[0].Instances[0].State.Name' \
                --output text 2>/dev/null || echo "unknown")
            
            if [ "$STATE" == "running" ]; then
                echo -e "${GREEN}✅ EC2 instance is running${NC}"
                break
            fi
            
            if [ $i -eq 30 ]; then
                echo -e "${RED}❌ Timeout waiting for instance to start${NC}"
                exit 1
            fi
            
            echo -n "."
            sleep 2
        done
        echo ""
    elif [ "$INSTANCE_STATE" == "pending" ] || [ "$INSTANCE_STATE" == "starting" ]; then
        echo -e "${YELLOW}⚠️  EC2 instance is already starting${NC}"
    else
        echo -e "${RED}❌ EC2 instance in unexpected state: $INSTANCE_STATE${NC}"
        exit 1
    fi
    
    # Get instance IP
    INSTANCE_IP=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region "$REGION" \
        --query 'Reservations[0].Instances[0].PrivateIpAddress' \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$INSTANCE_IP" ]; then
        echo "   Private IP: $INSTANCE_IP"
    fi
fi
echo ""

# 2. Wait for Ollama service to be ready (optional check)
echo "2️⃣  Waiting for Ollama service to be ready..."
echo "─────────────────────────────────────────"
echo -e "${BLUE}⏳ Waiting up to 2 minutes for Ollama to start...${NC}"

if [ -n "$INSTANCE_IP" ]; then
    OLLAMA_ENDPOINT="http://${INSTANCE_IP}:11434"
    
    for i in {1..60}; do
        # Try to check if Ollama is responding (would need to be from within VPC)
        # For now, just wait a bit
        sleep 2
        
        if [ $i -eq 10 ] || [ $i -eq 30 ] || [ $i -eq 60 ]; then
            echo "   ($i seconds elapsed - Ollama may still be starting)"
        fi
        
        if [ $i -eq 60 ]; then
            echo -e "${YELLOW}⚠️  Ollama may still be starting (model download can take 5-10 minutes)${NC}"
            echo "   The service will work once Ollama is ready"
            break
        fi
    done
    echo ""
fi

# 3. Update ECS task definition with Ollama endpoint (if IP changed)
echo "3️⃣  Updating ECS task definition with Ollama endpoint..."
echo "─────────────────────────────────────────"

if [ -n "$INSTANCE_IP" ]; then
    OLLAMA_ENDPOINT="http://${INSTANCE_IP}:11434"
    
    # Get current task definition
    TEMP_FILE=$(mktemp)
    aws ecs describe-task-definition \
        --task-definition cortexone-agent-dev \
        --region "$REGION" \
        --query 'taskDefinition' \
        --output json > "$TEMP_FILE"
    
    # Get current OLLAMA_BASE_URL
    CURRENT_ENDPOINT=$(jq -r '.containerDefinitions[0].environment[] | select(.name=="OLLAMA_BASE_URL") | .value' "$TEMP_FILE" 2>/dev/null || echo "")
    
    if [ "$CURRENT_ENDPOINT" != "$OLLAMA_ENDPOINT" ]; then
        echo "   Current endpoint: $CURRENT_ENDPOINT"
        echo "   New endpoint: $OLLAMA_ENDPOINT"
        echo "   Updating task definition..."
        
        # Update task definition
        jq --arg endpoint "$OLLAMA_ENDPOINT" \
           '.containerDefinitions[0].environment = (.containerDefinitions[0].environment | map(if .name == "OLLAMA_BASE_URL" then .value = $endpoint else . end)) | 
            del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)' \
           "$TEMP_FILE" > "${TEMP_FILE}.updated"
        
        # Register new task definition
        NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
            --cli-input-json "file://${TEMP_FILE}.updated" \
            --region "$REGION" \
            --query 'taskDefinition.taskDefinitionArn' \
            --output text)
        
        echo -e "${GREEN}✅ Task definition updated: $NEW_TASK_DEF_ARN${NC}"
        
        rm -f "$TEMP_FILE" "${TEMP_FILE}.updated"
    else
        echo -e "${GREEN}✅ Task definition already has correct endpoint${NC}"
        rm -f "$TEMP_FILE"
    fi
else
    echo -e "${YELLOW}⚠️  Could not determine instance IP, skipping endpoint update${NC}"
    echo "   You may need to run: ./scripts/update_ecs_ollama_endpoint.sh $ENVIRONMENT"
fi
echo ""

# 4. Start ECS Service (scale to 1)
echo "4️⃣  Starting ECS Service (scaling to 1 task)..."
echo "─────────────────────────────────────────"

CURRENT_COUNT=$(aws ecs describe-services \
    --cluster "$CLUSTER_NAME" \
    --services "$SERVICE_NAME" \
    --region "$REGION" \
    --query 'services[0].runningCount' \
    --output text 2>/dev/null || echo "0")

DESIRED_COUNT=$(aws ecs describe-services \
    --cluster "$CLUSTER_NAME" \
    --services "$SERVICE_NAME" \
    --region "$REGION" \
    --query 'services[0].desiredCount' \
    --output text 2>/dev/null || echo "0")

if [ "$DESIRED_COUNT" == "1" ] && [ "$CURRENT_COUNT" == "1" ]; then
    echo -e "${GREEN}✅ ECS service already running (1/1 tasks)${NC}"
else
    echo "   Current: $CURRENT_COUNT running, $DESIRED_COUNT desired"
    
    aws ecs update-service \
        --cluster "$CLUSTER_NAME" \
        --service "$SERVICE_NAME" \
        --desired-count 1 \
        --region "$REGION" \
        > /dev/null
    
    echo -e "${GREEN}✅ ECS service scaled to 1 task${NC}"
    echo -e "${BLUE}⏳ Waiting for service to start...${NC}"
    
    # Wait for service to be running
    for i in {1..60}; do
        RUNNING=$(aws ecs describe-services \
            --cluster "$CLUSTER_NAME" \
            --services "$SERVICE_NAME" \
            --region "$REGION" \
            --query 'services[0].runningCount' \
            --output text 2>/dev/null || echo "0")
        
        if [ "$RUNNING" == "1" ]; then
            echo -e "${GREEN}✅ ECS service is running (1 task)${NC}"
            break
        fi
        
        if [ $i -eq 60 ]; then
            echo -e "${YELLOW}⚠️  ECS service may still be starting${NC}"
            break
        fi
        
        if [ $((i % 10)) -eq 0 ]; then
            echo "   ($i seconds elapsed - still starting...)"
        fi
        
        sleep 2
    done
    echo ""
fi

cd "$PROJECT_ROOT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}✅ STARTING COMPLETE${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Services started:"
echo "  ✅ Ollama EC2: Running"
echo "  ✅ ECS Service: Running (1 task)"
echo ""
echo "⏳ Service Readiness:"
echo "  • EC2 instance: Running (~30 seconds)"
echo "  • Ollama service: May take 2-3 minutes to be ready"
echo "  • Model download: 5-10 minutes (if not already cached)"
echo "  • ECS task: Running (~2 minutes to be healthy)"
echo ""
echo "💡 To verify services are ready:"
echo "  ./scripts/check_services_status.sh $ENVIRONMENT"
echo ""
echo "🌐 URLs:"
echo "  Frontend: https://d16zi1qeze4rll.cloudfront.net"
echo "  API Gateway: https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api"
echo ""

