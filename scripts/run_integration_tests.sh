#!/bin/bash
# Run integration tests against deployed AWS infrastructure

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ENVIRONMENT=${1:-dev}

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🧪 Running Integration Tests${NC}"
echo "Environment: $ENVIRONMENT"
echo ""

# Get URLs from Terraform
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

if [ ! -d "$TERRAFORM_DIR" ]; then
    echo -e "${RED}❌ Error: Terraform directory not found: $TERRAFORM_DIR${NC}"
    exit 1
fi

cd "$TERRAFORM_DIR"

echo -e "${GREEN}📋 Getting API URLs from Terraform...${NC}"
ALB_URL=$(terraform output -raw api_url 2>/dev/null || echo "")
API_GATEWAY_URL=$(terraform output -raw api_gateway_url 2>/dev/null || echo "")

if [ -z "$ALB_URL" ]; then
    echo -e "${RED}❌ Error: Could not get ALB URL from Terraform${NC}"
    echo "   Make sure backend is deployed: cd $TERRAFORM_DIR && terraform apply"
    exit 1
fi

echo -e "${GREEN}✅ ALB URL: ${ALB_URL}${NC}"
if [ -n "$API_GATEWAY_URL" ]; then
    echo -e "${GREEN}✅ API Gateway URL: ${API_GATEWAY_URL}${NC}"
else
    echo -e "${YELLOW}⚠️  API Gateway URL not found (optional)${NC}"
fi
echo ""

# Export environment variables
export ALB_URL
export API_GATEWAY_URL

# Change to project root
cd "$PROJECT_ROOT"

# Check if pytest is installed
if ! command -v pytest &> /dev/null; then
    echo -e "${YELLOW}📥 Installing test dependencies...${NC}"
    pip install -r tests/integration/requirements.txt
fi

# Run tests
echo -e "${GREEN}🚀 Running integration tests...${NC}"
echo ""

# Remove environment argument if passed (it's for this script, not pytest)
TEST_ARGS=()
for arg in "$@"; do
    if [ "$arg" != "$ENVIRONMENT" ]; then
        TEST_ARGS+=("$arg")
    fi
done

pytest tests/integration/test_api_integration.py \
    -v \
    --tb=short \
    "${TEST_ARGS[@]}"

EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✅ All integration tests passed!${NC}"
else
    echo ""
    echo -e "${RED}❌ Some tests failed${NC}"
fi

exit $EXIT_CODE

