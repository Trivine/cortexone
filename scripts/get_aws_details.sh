#!/bin/bash
# Script to get required AWS account details

echo "🔍 Gathering AWS Account Details..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI is not installed."
    echo "   Install it from: https://aws.amazon.com/cli/"
    exit 1
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS credentials are not configured."
    echo "   Run: aws configure"
    exit 1
fi

echo "✅ AWS CLI is configured"
echo ""

# Get Account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "📋 AWS Account ID:"
echo "   $ACCOUNT_ID"
echo ""

# Get User/Role ARN
USER_ARN=$(aws sts get-caller-identity --query Arn --output text)
echo "👤 AWS User/Role:"
echo "   $USER_ARN"
echo ""

# Get default region
DEFAULT_REGION=$(aws configure get region)
if [ -z "$DEFAULT_REGION" ]; then
    DEFAULT_REGION="us-east-1"
fi
echo "🌍 Default Region:"
echo "   $DEFAULT_REGION"
echo ""

# Generate S3 bucket name
S3_BUCKET_NAME="cortexone-agent-lambda-$ACCOUNT_ID"
echo "🪣 Recommended S3 Bucket Name:"
echo "   $S3_BUCKET_NAME"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 Use these values in terraform/terraform.tfvars:"
echo ""
echo "aws_region = \"$DEFAULT_REGION\""
echo "s3_bucket_name = \"$S3_BUCKET_NAME\""
echo ""
echo "✨ Ready to deploy!"

