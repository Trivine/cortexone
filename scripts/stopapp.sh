#!/bin/bash
# Script to stop CortexOne Agent services to save costs
# Stops: ECS service (scales to 0), Ollama EC2 instance

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🛑 STOPPING CORTEXONE AGENT SERVICES - $ENVIRONMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get ECS cluster and service names
CLUSTER_NAME="cortexone-agent-dev-cluster"
SERVICE_NAME="cortexone-agent-dev-service"
REGION="us-east-1"

# 1. Stop ECS Service (scale to 0)
echo "1️⃣  Stopping ECS Service (scaling to 0 tasks)..."
echo "─────────────────────────────────────────"

CURRENT_COUNT=$(aws ecs describe-services \
    --cluster "$CLUSTER_NAME" \
    --services "$SERVICE_NAME" \
    --region "$REGION" \
    --query 'services[0].runningCount' \
    --output text 2>/dev/null || echo "0")

if [ "$CURRENT_COUNT" == "0" ]; then
    echo -e "${YELLOW}⚠️  ECS service already stopped (0 tasks)${NC}"
else
    echo "   Current running tasks: $CURRENT_COUNT"
    aws ecs update-service \
        --cluster "$CLUSTER_NAME" \
        --service "$SERVICE_NAME" \
        --desired-count 0 \
        --region "$REGION" \
        > /dev/null
    
    echo -e "${GREEN}✅ ECS service scaled to 0 tasks${NC}"
    echo "   (This may take 1-2 minutes to fully stop)"
fi
echo ""

# 2. Stop Ollama EC2 Instance
echo "2️⃣  Stopping Ollama EC2 Instance..."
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
        --output text 2>/dev/null | grep -v terminated | head -1 | awk '{print $1}' || echo "")
fi

if [ -z "$INSTANCE_ID" ]; then
    echo -e "${YELLOW}⚠️  No running Ollama EC2 instance found${NC}"
else
    INSTANCE_STATE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region "$REGION" \
        --query 'Reservations[0].Instances[0].State.Name' \
        --output text 2>/dev/null || echo "unknown")
    
    if [ "$INSTANCE_STATE" == "stopped" ]; then
        echo -e "${YELLOW}⚠️  EC2 instance already stopped${NC}"
    elif [ "$INSTANCE_STATE" == "stopping" ]; then
        echo -e "${YELLOW}⚠️  EC2 instance is already stopping${NC}"
    elif [ "$INSTANCE_STATE" == "running" ]; then
        echo "   Instance ID: $INSTANCE_ID"
        echo "   Current state: $INSTANCE_STATE"
        
        aws ec2 stop-instances \
            --instance-ids "$INSTANCE_ID" \
            --region "$REGION" \
            > /dev/null
        
        echo -e "${GREEN}✅ Stopping EC2 instance...${NC}"
        echo "   (This takes ~1-2 minutes)"
    else
        echo -e "${YELLOW}⚠️  EC2 instance state: $INSTANCE_STATE${NC}"
    fi
fi
echo ""

cd "$PROJECT_ROOT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}✅ STOPPING COMPLETE${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Services stopped:"
echo "  ✅ ECS Service: Scaled to 0 tasks"
echo "  ✅ Ollama EC2: Stopping/Stopped"
echo ""
echo "💡 Cost Savings:"
echo "  • ECS: ~$0.04/hour per task (saved)"
echo "  • EC2 t3.large: ~$0.08/hour (saved)"
echo "  • Total: ~$0.12/hour (~$87/month if stopped 24/7)"
echo ""
echo "To start services again, run:"
echo "  ./scripts/startapp.sh $ENVIRONMENT"
echo ""

