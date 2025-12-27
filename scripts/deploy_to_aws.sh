#!/bin/bash
# Complete AWS deployment script for CortexOne Agent

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🚀 CortexOne Agent - AWS Deployment Script"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check prerequisites
echo "🔍 Checking prerequisites..."

# Check AWS CLI
if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI is not installed"
    echo "   Install from: https://aws.amazon.com/cli/"
    exit 1
fi
echo "✅ AWS CLI installed"

# Check Terraform
if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform is not installed"
    echo "   Install from: https://www.terraform.io/downloads"
    exit 1
fi
echo "✅ Terraform installed"

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS credentials not configured"
    echo "   Run: aws configure"
    exit 1
fi
echo "✅ AWS credentials configured"

# Get AWS details
echo ""
echo "📋 Getting AWS account details..."
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region || echo "us-east-1")
export REGION  # Export for use later in script
echo "   Account ID: $ACCOUNT_ID"
echo "   Region: $REGION"
echo ""

# Check if terraform.tfvars exists
TERRAFORM_DIR="$PROJECT_ROOT/terraform"
TFVARS_FILE="$TERRAFORM_DIR/terraform.tfvars"

if [ ! -f "$TFVARS_FILE" ]; then
    echo "📝 Creating terraform.tfvars from example..."
    cp "$TERRAFORM_DIR/terraform.tfvars.example" "$TFVARS_FILE"
    
    # Update S3 bucket name with account ID
    sed -i.bak "s/<your-account-id>/$ACCOUNT_ID/g" "$TFVARS_FILE"
    rm -f "$TFVARS_FILE.bak"
    
    echo "⚠️  Please review and update terraform/terraform.tfvars before continuing"
    echo "   Press Enter to continue or Ctrl+C to cancel..."
    read
else
    echo "✅ terraform.tfvars exists"
fi

# Build Lambda package
echo ""
echo "📦 Building Lambda deployment package..."
cd "$PROJECT_ROOT"
chmod +x scripts/build_lambda_package.sh
./scripts/build_lambda_package.sh

if [ ! -d "lambda_package" ]; then
    echo "❌ Lambda package directory not found"
    exit 1
fi

echo "✅ Lambda package built"
echo ""

# Initialize Terraform
echo "🔧 Initializing Terraform..."
cd "$TERRAFORM_DIR"
terraform init

# Plan deployment
echo ""
echo "📋 Planning deployment..."
terraform plan

echo ""
echo "⚠️  Review the plan above"
echo "   Press Enter to deploy or Ctrl+C to cancel..."
read

# Apply deployment
echo ""
echo "🚀 Deploying to AWS..."
terraform apply -auto-approve

# Get outputs
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "✅ Deployment Complete!"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 ACCESS YOUR DEPLOYED APPLICATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get API endpoint
API_ENDPOINT=$(terraform output -raw api_endpoint 2>/dev/null || echo "")
HEALTH_ENDPOINT="${API_ENDPOINT}/api/health"
CHAT_ENDPOINT="${API_ENDPOINT}/api/chat"

if [ -n "$API_ENDPOINT" ]; then
    echo "📋 API Endpoints:"
    echo ""
    echo "   🔗 Main API Endpoint:"
    echo "      $API_ENDPOINT"
    echo ""
    echo "   🔗 Health Check Endpoint:"
    echo "      $HEALTH_ENDPOINT"
    echo ""
    echo "   🔗 Chat Endpoint:"
    echo "      $CHAT_ENDPOINT"
    echo ""
    echo "   🔗 Document Types Endpoint:"
    echo "      ${API_ENDPOINT}/api/document-types"
    echo ""
else
    echo "⚠️  Could not retrieve API endpoint. Run: terraform output api_endpoint"
    echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💻 FRONTEND ACCESS OPTIONS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Option 1: Update Local Frontend to Use AWS API"
echo "   • Edit: frontend/src/app/services/api.service.ts"
echo "   • Change apiUrl to: $API_ENDPOINT/api"
echo "   • Run locally: cd frontend && npm start"
echo "   • Access at: http://localhost:4200"
echo ""
echo "Option 2: Deploy Frontend to AWS (Recommended)"
echo "   • Deploy Angular app to AWS Amplify or S3 + CloudFront"
echo "   • Update API URL in frontend code before building"
echo "   • Build: cd frontend && npm run build"
echo "   • Deploy to S3/Amplify with API URL: $API_ENDPOINT/api"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🧪 TEST YOUR DEPLOYMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1. Test Health Check:"
echo "   curl $HEALTH_ENDPOINT"
echo ""
echo "2. Test Document Types:"
echo "   curl ${API_ENDPOINT}/api/document-types"
echo ""
echo "3. Test Chat (example):"
echo "   curl -X POST $CHAT_ENDPOINT \\"
echo "     -H 'Content-Type: application/json' \\"
echo "     -d '{\"question\":\"test\",\"document_type\":\"HR\",\"include_reasoning\":true}'"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 MONITORING & MAINTENANCE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "• View Lambda Logs:"
echo "   aws logs tail /aws/lambda/cortexone-agent --follow"
echo ""
echo "• View API Gateway Logs:"
echo "   aws logs tail /aws/apigateway/cortexone-agent --follow"
echo ""
echo "• Monitor in AWS Console:"
# Use region from earlier in script or default
CONSOLE_REGION=${REGION:-us-east-1}
echo "   Lambda: https://console.aws.amazon.com/lambda/home?region=$CONSOLE_REGION"
echo "   API Gateway: https://console.aws.amazon.com/apigateway/home?region=$CONSOLE_REGION"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "✨ Deployment successful! Your CortexOne Agent API is now live!"
echo ""
echo "📝 Quick Access Summary:"
echo "   API Base URL: $API_ENDPOINT"
echo "   Health Check: $HEALTH_ENDPOINT"
echo "   Update Frontend: frontend/src/app/services/api.service.ts"
echo ""

