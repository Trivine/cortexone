#!/bin/bash
# Build and deploy Angular frontend to AWS S3 + CloudFront

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

ENVIRONMENT=${1:-dev}

echo -e "${GREEN}🚀 Building and deploying Angular frontend to AWS${NC}"
echo ""

# Check if environment is provided
if [ -z "$ENVIRONMENT" ]; then
    ENVIRONMENT="dev"
fi

# Set environment-specific paths
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"
FRONTEND_DIR="$PROJECT_ROOT/frontend"
DIST_DIR="$FRONTEND_DIR/dist/cortexone-agent"

# Navigate to frontend directory
cd "$FRONTEND_DIR"

# Check if node_modules exists
if [ ! -d "node_modules" ]; then
    echo -e "${YELLOW}📥 Installing npm dependencies...${NC}"
    npm install
fi

# Get API URL from Terraform (prefer API Gateway for HTTPS, fallback to ALB)
echo -e "${GREEN}📋 Getting API URL from Terraform...${NC}"
cd "$TERRAFORM_DIR"

# Try to get API Gateway URL first (HTTPS - required for CloudFront frontend)
# Fallback to ALB URL if API Gateway not available
API_URL=$(terraform output -raw api_gateway_url 2>/dev/null || terraform output -raw api_url 2>/dev/null || echo "")

if [ -z "$API_URL" ]; then
    echo -e "${RED}❌ Error: Could not get API URL from Terraform${NC}"
    echo "   Make sure backend is deployed first: cd terraform/environments/$ENVIRONMENT && terraform apply"
    exit 1
fi

# For API Gateway URLs, add /api path
# For ALB URLs, add /api path as well
if [[ "$API_URL" == *"execute-api"* ]]; then
    # API Gateway URL (HTTPS)
    API_URL_WITH_PATH="${API_URL}/api"
    echo -e "${GREEN}✅ Using API Gateway URL (HTTPS): ${API_URL_WITH_PATH}${NC}"
else
    # ALB URL (HTTP) - will cause mixed content issues with HTTPS frontend
    API_URL_WITH_PATH="${API_URL}/api"
    echo -e "${YELLOW}⚠️  Using ALB URL (HTTP) - may cause mixed content issues${NC}"
    echo -e "${YELLOW}   Consider deploying API Gateway for HTTPS support${NC}"
fi
echo ""

# Update API service to use AWS API URL (API Gateway or ALB)
echo -e "${GREEN}🔧 Updating frontend API service with AWS URL...${NC}"
cd "$FRONTEND_DIR"
API_SERVICE_FILE="src/app/services/api.service.ts"

# Create backup
cp "$API_SERVICE_FILE" "${API_SERVICE_FILE}.bak"

# Update API URL (works for both localhost and AWS URL patterns)
sed -i.bak "s|private apiUrl = .*|private apiUrl = '${API_URL_WITH_PATH}';|g" "$API_SERVICE_FILE"
rm -f "${API_SERVICE_FILE}.bak"

echo -e "${GREEN}✅ Updated API service URL${NC}"
echo ""

# Build Angular app for production
echo -e "${GREEN}🔨 Building Angular app for production...${NC}"
npm run build -- --configuration production

if [ ! -d "$DIST_DIR" ]; then
    echo -e "${RED}❌ Error: Build failed - dist directory not found${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Build completed${NC}"
echo ""

# Get S3 bucket name from Terraform
echo -e "${GREEN}📋 Getting S3 bucket name from Terraform...${NC}"
cd "$TERRAFORM_DIR"
S3_BUCKET=$(terraform output -raw frontend_s3_bucket 2>/dev/null || echo "")

if [ -z "$S3_BUCKET" ]; then
    echo -e "${YELLOW}⚠️  S3 bucket not found in Terraform outputs${NC}"
    echo "   Deploying Terraform infrastructure first..."
    terraform init
    terraform apply -auto-approve
    S3_BUCKET=$(terraform output -raw frontend_s3_bucket 2>/dev/null || echo "")
    
    if [ -z "$S3_BUCKET" ]; then
        echo -e "${RED}❌ Error: Could not get S3 bucket name${NC}"
        exit 1
    fi
fi

echo -e "${GREEN}✅ S3 Bucket: ${S3_BUCKET}${NC}"
echo ""

# Sync to S3
echo -e "${GREEN}📤 Uploading frontend to S3...${NC}"
aws s3 sync "$DIST_DIR" "s3://${S3_BUCKET}/" --delete --cache-control "public, max-age=31536000, immutable"

# Exclude index.html from long cache (SPA routing)
aws s3 cp "${DIST_DIR}/index.html" "s3://${S3_BUCKET}/index.html" --cache-control "public, max-age=0, must-revalidate"

echo -e "${GREEN}✅ Frontend uploaded to S3${NC}"
echo ""

# Invalidate CloudFront cache
echo -e "${GREEN}🔄 Invalidating CloudFront cache...${NC}"
DISTRIBUTION_ID=$(terraform output -raw frontend_cloudfront_distribution_id 2>/dev/null || echo "")

if [ ! -z "$DISTRIBUTION_ID" ] && [ "$DISTRIBUTION_ID" != "None" ]; then
    INVALIDATION_ID=$(aws cloudfront create-invalidation \
        --distribution-id "$DISTRIBUTION_ID" \
        --paths "/*" \
        --query 'Invalidation.Id' \
        --output text 2>/dev/null || echo "")
    
    if [ ! -z "$INVALIDATION_ID" ]; then
        echo -e "${GREEN}✅ CloudFront cache invalidation created: ${INVALIDATION_ID}${NC}"
        echo "   (This may take a few minutes to complete)"
    else
        echo -e "${YELLOW}⚠️  Could not create CloudFront invalidation${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Could not find CloudFront distribution ID${NC}"
fi

echo ""
echo -e "${GREEN}✅ Frontend deployment complete!${NC}"
echo ""

# Get frontend URL
FRONTEND_URL=$(terraform output -raw frontend_url 2>/dev/null || echo "")
if [ ! -z "$FRONTEND_URL" ]; then
    echo -e "${GREEN}🌐 Frontend URL:${NC} ${FRONTEND_URL}"
else
    CLOUDFRONT_DOMAIN=$(terraform output -raw frontend_cloudfront_domain 2>/dev/null || echo "")
    if [ ! -z "$CLOUDFRONT_DOMAIN" ]; then
        echo -e "${GREEN}🌐 Frontend URL:${NC} https://${CLOUDFRONT_DOMAIN}"
    fi
fi

echo ""
echo -e "${YELLOW}💡 Note: CloudFront distribution may take 10-15 minutes to fully deploy${NC}"
echo "   The URL will be available once deployment completes."
echo ""

