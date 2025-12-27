#!/bin/bash
# Build and push Docker image to ECR for ECS Fargate

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Get AWS account ID and region
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=${AWS_REGION:-us-east-1}
ECR_REPO_NAME="cortexone-agent"

ECR_REPO_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO_NAME}"

echo "🐳 Building and pushing Docker image for ECS Fargate..."
echo ""
echo "AWS Account ID: ${AWS_ACCOUNT_ID}"
echo "Region: ${AWS_REGION}"
echo "ECR Repository: ${ECR_REPO_NAME}"
echo "ECR URI: ${ECR_REPO_URI}"
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Error: Docker is not installed"
    echo "   Please install Docker: https://www.docker.com/get-started"
    exit 1
fi

# Check if Docker daemon is running
if ! docker ps >/dev/null 2>&1; then
    echo "❌ Error: Docker daemon is not running"
    echo ""
    echo "Please start Docker Desktop:"
    echo "  1. Open Docker Desktop from Applications"
    echo "  2. Wait for it to fully start (whale icon in menu bar)"
    echo "  3. Verify with: docker ps"
    echo ""
    echo "Or start Docker Desktop from command line:"
    echo "  open -a Docker"
    echo ""
    exit 1
fi

echo "✅ Docker daemon is running"

# Create ECR repository if it doesn't exist
echo "📦 Checking ECR repository..."
if ! aws ecr describe-repositories --repository-names ${ECR_REPO_NAME} --region ${AWS_REGION} &>/dev/null; then
    echo "   Creating ECR repository..."
    aws ecr create-repository \
        --repository-name ${ECR_REPO_NAME} \
        --region ${AWS_REGION} \
        --image-scanning-configuration scanOnPush=true \
        --encryption-configuration encryptionType=AES256
    echo "   ✅ Repository created"
else
    echo "   ✅ Repository exists"
fi

# Configure NO_PROXY to exclude ECR endpoints (prevents proxy timeout issues)
echo ""
echo "🔧 Configuring proxy exclusions for ECR..."
ECR_NO_PROXY="localhost,127.0.0.1,*.dkr.ecr.*.amazonaws.com,*.ecr.*.amazonaws.com,*.amazonaws.com,169.254.169.254"
if [ -n "${NO_PROXY}" ]; then
    export NO_PROXY="${NO_PROXY},${ECR_NO_PROXY}"
else
    export NO_PROXY="${ECR_NO_PROXY}"
fi
if [ -n "${no_proxy}" ]; then
    export no_proxy="${no_proxy},${ECR_NO_PROXY}"
else
    export no_proxy="${ECR_NO_PROXY}"
fi
echo "   NO_PROXY configured to exclude ECR endpoints"

# Login to ECR
echo ""
echo "🔐 Logging in to ECR..."
aws ecr get-login-password --region ${AWS_REGION} | \
    docker login --username AWS --password-stdin ${ECR_REPO_URI}

# Build Docker image (using Dockerfile for ECS, not Dockerfile.lambda)
# Build for linux/amd64 platform (required for ECS Fargate, even on ARM Macs)
echo ""
echo "🔨 Building Docker image for linux/amd64 (ECS Fargate)..."
cd "${PROJECT_ROOT}"
docker build --platform linux/amd64 -f Dockerfile -t ${ECR_REPO_NAME}:latest .

# Tag image
echo ""
echo "🏷️  Tagging image..."
docker tag ${ECR_REPO_NAME}:latest ${ECR_REPO_URI}:latest

# Push image
echo ""
echo "📤 Pushing image to ECR..."
docker push ${ECR_REPO_URI}:latest

echo ""
echo "✅ Docker image built and pushed successfully!"
echo ""
echo "📋 Image URI: ${ECR_REPO_URI}:latest"
echo ""
echo "💡 Update Terraform to use this image URI:"
echo "   container_image_uri = \"${ECR_REPO_URI}:latest\""
echo ""

