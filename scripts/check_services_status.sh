#!/bin/bash
# Script to check status of all CortexOne Agent services

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 CHECKING ALL SERVICES STATUS - $ENVIRONMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 1. ECS Service
echo "1️⃣  ECS Fargate Service"
echo "─────────────────────────────────────────"
ECS_STATUS=$(aws ecs describe-services \
    --cluster cortexone-agent-dev-cluster \
    --services cortexone-agent-dev-service \
    --region us-east-1 \
    --query 'services[0].[status,runningCount,desiredCount]' \
    --output text 2>/dev/null || echo "ERROR ERROR ERROR")

if echo "$ECS_STATUS" | grep -q "ERROR"; then
    echo -e "${RED}❌ Could not get ECS service status${NC}"
else
    STATUS=$(echo $ECS_STATUS | awk '{print $1}')
    RUNNING=$(echo $ECS_STATUS | awk '{print $2}')
    DESIRED=$(echo $ECS_STATUS | awk '{print $3}')
    if [ "$STATUS" == "ACTIVE" ] && [ "$RUNNING" == "$DESIRED" ] && [ "$RUNNING" -gt 0 ]; then
        echo -e "${GREEN}✅ Status: $STATUS | Running: $RUNNING/$DESIRED${NC}"
    else
        echo -e "${YELLOW}⚠️  Status: $STATUS | Running: $RUNNING/$DESIRED${NC}"
    fi
fi
echo ""

# 2. Ollama EC2 Instance
echo "2️⃣  Ollama EC2 Instance"
echo "─────────────────────────────────────────"
cd "$TERRAFORM_DIR"
INSTANCE_ID=$(terraform output -raw ollama_instance_id 2>/dev/null || echo "")

if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" == "null" ]; then
    echo -e "${RED}❌ Ollama EC2 instance not found${NC}"
else
    INSTANCE_INFO=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region us-east-1 \
        --query 'Reservations[0].Instances[0].[State.Name,InstanceType,PrivateIpAddress]' \
        --output text 2>/dev/null || echo "ERROR")
    
    if echo "$INSTANCE_INFO" | grep -q "ERROR"; then
        echo -e "${RED}❌ Could not get EC2 instance status${NC}"
    else
        STATE=$(echo $INSTANCE_INFO | awk '{print $1}')
        TYPE=$(echo $INSTANCE_INFO | awk '{print $2}')
        IP=$(echo $INSTANCE_INFO | awk '{print $3}')
        if [ "$STATE" == "running" ]; then
            echo -e "${GREEN}✅ State: $STATE | Type: $TYPE | IP: $IP${NC}"
        else
            echo -e "${YELLOW}⚠️  State: $STATE | Type: $TYPE | IP: $IP${NC}"
        fi
    fi
fi
echo ""

# 3. Application Load Balancer
echo "3️⃣  Application Load Balancer"
echo "─────────────────────────────────────────"
ALB_ARN=$(aws elbv2 describe-load-balancers --region us-east-1 \
    --query 'LoadBalancers[?contains(LoadBalancerName, `cortexone-agent-dev`)].LoadBalancerArn' \
    --output text 2>/dev/null | head -1)

if [ -z "$ALB_ARN" ]; then
    echo -e "${RED}❌ ALB not found${NC}"
else
    ALB_INFO=$(aws elbv2 describe-load-balancers \
        --load-balancer-arns "$ALB_ARN" \
        --region us-east-1 \
        --query 'LoadBalancers[0].[State.Code,DNSName]' \
        --output text 2>/dev/null || echo "ERROR")
    
    if echo "$ALB_INFO" | grep -q "ERROR"; then
        echo -e "${RED}❌ Could not get ALB status${NC}"
    else
        STATE=$(echo $ALB_INFO | awk '{print $1}')
        DNS=$(echo $ALB_INFO | awk '{print $2}')
        if [ "$STATE" == "active" ]; then
            echo -e "${GREEN}✅ State: $STATE${NC}"
            echo "   DNS: $DNS"
        else
            echo -e "${YELLOW}⚠️  State: $STATE${NC}"
        fi
        
        # Check target health
        TG_ARN=$(aws elbv2 describe-target-groups --load-balancer-arn "$ALB_ARN" \
            --region us-east-1 --query 'TargetGroups[0].TargetGroupArn' --output text 2>/dev/null)
        if [ -n "$TG_ARN" ]; then
            HEALTHY=$(aws elbv2 describe-target-health --target-group-arn "$TG_ARN" \
                --region us-east-1 --query 'TargetHealthDescriptions[?TargetHealth.State==`healthy`] | length(@)' \
                --output text 2>/dev/null || echo "0")
            TOTAL=$(aws elbv2 describe-target-health --target-group-arn "$TG_ARN" \
                --region us-east-1 --query 'TargetHealthDescriptions | length(@)' \
                --output text 2>/dev/null || echo "0")
            if [ "$HEALTHY" -gt 0 ]; then
                echo -e "${GREEN}✅ Target Health: $HEALTHY/$TOTAL healthy${NC}"
            else
                echo -e "${YELLOW}⚠️  Target Health: $HEALTHY/$TOTAL healthy${NC}"
            fi
        fi
    fi
fi
echo ""

# 4. API Gateway Health Check
echo "4️⃣  API Gateway"
echo "─────────────────────────────────────────"
API_GW_URL="https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api/health"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$API_GW_URL" 2>/dev/null || echo "000")

if [ "$HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}✅ Health Check: HTTP $HTTP_CODE${NC}"
    RESPONSE=$(curl -s "$API_GW_URL" 2>/dev/null)
    echo "   Response: $RESPONSE"
else
    echo -e "${YELLOW}⚠️  Health Check: HTTP $HTTP_CODE${NC}"
fi
echo ""

# 5. Frontend
echo "5️⃣  Frontend (CloudFront)"
echo "─────────────────────────────────────────"
FRONTEND_URL=$(terraform output -raw frontend_url 2>/dev/null || echo "")
if [ -z "$FRONTEND_URL" ] || [ "$FRONTEND_URL" == "null" ]; then
    echo -e "${YELLOW}⚠️  Frontend URL not found${NC}"
else
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$FRONTEND_URL" 2>/dev/null || echo "000")
    if [ "$HTTP_CODE" == "200" ]; then
        echo -e "${GREEN}✅ Status: HTTP $HTTP_CODE${NC}"
        echo "   URL: $FRONTEND_URL"
    else
        echo -e "${YELLOW}⚠️  Status: HTTP $HTTP_CODE${NC}"
    fi
fi
echo ""

# 6. Ollama Configuration
echo "6️⃣  Ollama Configuration"
echo "─────────────────────────────────────────"
OLLAMA_ENDPOINT=$(terraform output -raw ollama_endpoint 2>/dev/null || echo "")
if [ -z "$OLLAMA_ENDPOINT" ] || [ "$OLLAMA_ENDPOINT" == "null" ]; then
    echo -e "${RED}❌ Ollama endpoint not found${NC}"
else
    echo "   Endpoint: $OLLAMA_ENDPOINT"
    
    # Check ECS task definition
    TASK_DEF_ENV=$(aws ecs describe-task-definition \
        --task-definition cortexone-agent-dev \
        --region us-east-1 \
        --query 'taskDefinition.containerDefinitions[0].environment[?name==`OLLAMA_BASE_URL`].value' \
        --output text 2>/dev/null || echo "")
    
    if [ "$TASK_DEF_ENV" == "$OLLAMA_ENDPOINT" ]; then
        echo -e "${GREEN}✅ ECS task definition has correct Ollama endpoint${NC}"
    else
        echo -e "${YELLOW}⚠️  ECS task definition endpoint: $TASK_DEF_ENV${NC}"
        echo "   (Mismatch detected - run: ./scripts/update_ecs_ollama_endpoint.sh dev)"
    fi
fi
echo ""

# 7. Test Chat Endpoint
echo "7️⃣  Chat Endpoint Test"
echo "─────────────────────────────────────────"
CHAT_RESPONSE=$(curl -X POST -s -w "\n%{http_code}" \
    "https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api/chat" \
    -H "Content-Type: application/json" \
    -d '{"question":"test","document_type":"HR"}' 2>/dev/null || echo -e "\n000")

HTTP_CODE=$(echo "$CHAT_RESPONSE" | tail -1)
BODY=$(echo "$CHAT_RESPONSE" | sed '$d')

if [ "$HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}✅ Chat endpoint: HTTP $HTTP_CODE${NC}"
    echo "   (Ollama connection working)"
elif [ "$HTTP_CODE" == "500" ]; then
    echo -e "${YELLOW}⚠️  Chat endpoint: HTTP $HTTP_CODE${NC}"
    ERROR=$(echo "$BODY" | jq -r '.detail' 2>/dev/null || echo "$BODY" | head -1)
    echo "   Error: $ERROR"
    if echo "$ERROR" | grep -q "Connection refused"; then
        echo "   💡 Ollama may not be listening on 0.0.0.0"
        echo "      Fix: Recreate EC2 instance or run fix_ollama_listener.sh"
    fi
else
    echo -e "${YELLOW}⚠️  Chat endpoint: HTTP $HTTP_CODE${NC}"
fi
echo ""

cd "$PROJECT_ROOT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Status check complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

