#!/bin/bash
# Deploy to AWS with environment selection (dev/prod)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if environment is provided
if [ -z "$1" ]; then
    echo -e "${RED}❌ Error: Environment not specified${NC}"
    echo ""
    echo "Usage: $0 <environment>"
    echo ""
    echo "Environments:"
    echo "  dev  - Development environment"
    echo "  prod - Production environment"
    echo ""
    echo "Example:"
    echo "  $0 dev"
    echo "  $0 prod"
    exit 1
fi

ENVIRONMENT=$1

# Validate environment
if [ "$ENVIRONMENT" != "dev" ] && [ "$ENVIRONMENT" != "prod" ]; then
    echo -e "${RED}❌ Error: Invalid environment '${ENVIRONMENT}'${NC}"
    echo "Valid environments: dev, prod"
    exit 1
fi

# Set environment-specific paths
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"
TFVARS_FILE="$TERRAFORM_DIR/terraform.tfvars"

ENV_UPPER=$(echo "$ENVIRONMENT" | tr '[:lower:]' '[:upper:]')
echo -e "${GREEN}🚀 Deploying CortexOne Agent to AWS - ${ENV_UPPER} Environment${NC}"
echo ""

# Check if terraform.tfvars exists
if [ ! -f "$TFVARS_FILE" ]; then
    echo -e "${YELLOW}⚠️  terraform.tfvars not found${NC}"
    echo "Creating from example..."
    
    if [ ! -f "$TERRAFORM_DIR/terraform.tfvars.example" ]; then
        echo -e "${RED}❌ Error: terraform.tfvars.example not found${NC}"
        exit 1
    fi
    
    cp "$TERRAFORM_DIR/terraform.tfvars.example" "$TFVARS_FILE"
    
    # Get AWS account ID and region for container image URI
    if command -v aws &> /dev/null; then
        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "000000000000")
        AWS_REGION=$(aws configure get region 2>/dev/null || echo "us-east-1")
        IMAGE_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/cortexone-agent:latest"
        
        # Update container_image_uri in tfvars
        if grep -q "container_image_uri" "$TFVARS_FILE"; then
            sed -i.bak "s|container_image_uri = .*|container_image_uri = \"${IMAGE_URI}\"|g" "$TFVARS_FILE"
        else
            echo "" >> "$TFVARS_FILE"
            echo "container_image_uri = \"${IMAGE_URI}\"" >> "$TFVARS_FILE"
        fi
        rm -f "$TFVARS_FILE.bak"
    fi
    
    echo -e "${YELLOW}⚠️  Please review and update $TFVARS_FILE before continuing${NC}"
    echo "   Make sure container_image_uri is set correctly"
    echo "   Press Enter to continue or Ctrl+C to cancel..."
    read
else
    echo -e "${GREEN}✅ terraform.tfvars exists${NC}"
fi

# Production warning
if [ "$ENVIRONMENT" == "prod" ]; then
    echo ""
    echo -e "${RED}⚠️  WARNING: This is a PRODUCTION deployment!${NC}"
    echo -e "${RED}   Make sure you have:${NC}"
    echo "   1. Reviewed all configuration values"
    echo "   2. Set restrictive CORS origins"
    echo "   3. Configured production Ollama endpoint"
    echo "   4. Set up Terraform state backend (recommended)"
    echo ""
    echo "   Press Enter to continue or Ctrl+C to cancel..."
    read
fi

# Build and push container image
echo ""
echo -e "${GREEN}🐳 Building and pushing container image...${NC}"
cd "$PROJECT_ROOT"
chmod +x scripts/build_and_push_container.sh
./scripts/build_and_push_container.sh

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error: Container image build/push failed${NC}"
    exit 1
fi

# Get the container image URI from the build script output
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null)
AWS_REGION=${AWS_REGION:-us-east-1}
CONTAINER_IMAGE_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/cortexone-agent:latest"

echo ""
echo -e "${GREEN}✅ Container image ready: ${CONTAINER_IMAGE_URI}${NC}"

# Navigate to terraform directory
cd "$TERRAFORM_DIR"

# Initialize Terraform
echo ""
echo -e "${GREEN}🔧 Initializing Terraform...${NC}"
terraform init

# Plan deployment
echo ""
echo -e "${GREEN}📋 Planning deployment...${NC}"
PLAN_FILE="terraform.tfplan"
terraform plan -out="$PLAN_FILE"

# Check if plan was successful
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Terraform plan failed${NC}"
    exit 1
fi

# Confirm before applying
echo ""
echo -e "${YELLOW}⚠️  Review the plan above${NC}"
echo "   Press Enter to apply or Ctrl+C to cancel..."
read

# Apply deployment using saved plan
echo ""
echo -e "${GREEN}🚀 Applying Terraform configuration...${NC}"
terraform apply "$PLAN_FILE"

# Clean up plan file after successful apply
if [ $? -eq 0 ]; then
    rm -f "$PLAN_FILE"
fi

# Get outputs
echo ""
echo -e "${GREEN}✅ Deployment complete!${NC}"
echo ""
echo -e "${GREEN}📊 Deployment Information:${NC}"
echo ""
echo "Environment: $(echo "$ENVIRONMENT" | tr '[:lower:]' '[:upper:]')"
echo ""

# Get API Gateway URL
API_URL=$(terraform output -raw api_gateway_url 2>/dev/null || echo "N/A")
LAMBDA_NAME=$(terraform output -raw lambda_function_name 2>/dev/null || echo "N/A")

echo -e "${GREEN}🌐 API Gateway URL:${NC} $API_URL"
echo -e "${GREEN}🔧 Lambda Function:${NC} $LAMBDA_NAME"
echo ""

# Show endpoint URLs
if [ "$API_URL" != "N/A" ]; then
    echo -e "${GREEN}📚 API Endpoints:${NC}"
    echo "   Health:        $API_URL/api/health"
    echo "   Document Types: $API_URL/api/document-types"
    echo "   Chat:          $API_URL/api/chat"
    echo ""
fi

# Frontend instructions
echo -e "${YELLOW}💡 Frontend Configuration:${NC}"
echo ""
echo "To connect your Angular frontend to this API:"
echo "1. Update frontend/src/app/services/api.service.ts"
echo "2. Set the API base URL to: $API_URL"
echo ""
if [ "$ENVIRONMENT" == "prod" ]; then
    echo "   Or deploy your frontend to S3/CloudFront and configure CORS accordingly."
    echo ""
fi

# Testing commands
echo -e "${GREEN}🧪 Test Commands:${NC}"
echo ""
echo "# Health check:"
echo "curl $API_URL/api/health"
echo ""
echo "# Chat test:"
echo "curl -X POST $API_URL/api/chat \\"
echo "  -H 'Content-Type: application/json' \\"
echo "  -d '{\"question\": \"Hello\", \"document_type\": \"HR\", \"n_results\": 5}'"
echo ""

# Monitoring
echo -e "${GREEN}📊 Monitoring:${NC}"
echo ""
echo "# View Lambda logs:"
echo "aws logs tail /aws/lambda/$LAMBDA_NAME --follow"
echo ""
echo "# View API Gateway logs:"
echo "aws logs tail /aws/apigateway/$LAMBDA_NAME --follow"
echo ""

echo -e "${GREEN}✨ Deployment successful!${NC}"

