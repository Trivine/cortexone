# AWS Deployment Guide - CortexOne Agent

This guide walks you through deploying CortexOne Agent to AWS Lambda.

## Prerequisites

### 1. AWS Account Setup

You need the following AWS account details:

- **AWS Account ID**: Your 12-digit AWS account ID
- **AWS Region**: Preferred region (e.g., `us-east-1`, `us-west-2`, `eu-west-1`)
- **AWS Access Key ID**: IAM user access key
- **AWS Secret Access Key**: IAM user secret key
- **IAM Permissions**: User needs permissions for:
  - Lambda (create, update, invoke functions)
  - API Gateway (create, update APIs)
  - S3 (create buckets, upload objects)
  - CloudWatch (create log groups)
  - IAM (create roles and policies)

### 2. Local Tools Required

- **AWS CLI**: Installed and configured
- **Terraform**: Version >= 1.0
- **Python 3.11+**: For building Lambda package
- **Zip utility**: For creating deployment packages

## Step 1: Configure AWS Credentials

### Option A: AWS CLI Configuration (Recommended)

```bash
# Configure AWS CLI
aws configure

# Enter your credentials when prompted:
AWS Access Key ID [None]: YOUR_ACCESS_KEY_ID
AWS Secret Access Key [None]: YOUR_SECRET_ACCESS_KEY
Default region name [None]: us-east-1
Default output format [None]: json

# Verify configuration
aws sts get-caller-identity
```

### Option B: Environment Variables

```bash
export AWS_ACCESS_KEY_ID=your_access_key_id
export AWS_SECRET_ACCESS_KEY=your_secret_access_key
export AWS_DEFAULT_REGION=us-east-1
```

### Option C: Terraform Variables

You can also set credentials via Terraform variables (not recommended for secrets).

## Step 2: Get AWS Account Details

Run this command to get your AWS account ID:

```bash
aws sts get-caller-identity --query Account --output text
```

Note your:
- **Account ID**: 12-digit number
- **Region**: Your preferred region

## Step 3: Configure Terraform Variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your AWS details:

```hcl
# AWS Configuration
aws_region = "us-east-1"  # Your preferred AWS region
environment = "prod"      # or "dev", "staging"

# Lambda Configuration
function_name = "cortexone-agent"
lambda_timeout = 300      # 5 minutes (adjust if needed)
lambda_memory = 2048      # 2GB (required for embeddings)

# S3 Configuration - MUST BE UNIQUE
s3_bucket_name = "cortexone-agent-lambda-YOUR_ACCOUNT_ID"

# API Gateway Configuration
api_stage = "v1"
cors_origins = [
  "https://your-frontend-domain.com",  # Your frontend domain
  "http://localhost:4200"              # For local testing
]

# Ollama Configuration
# Option 1: Use external Ollama service
ollama_base_url = "https://your-ollama-service.com"

# Option 2: Use AWS Bedrock (recommended for production)
# ollama_base_url = "https://bedrock-runtime.us-east-1.amazonaws.com"

ollama_model = "llama3.2"

# CloudWatch Logs
log_retention_days = 7
```

## Step 4: Build Lambda Deployment Package

```bash
# From project root
chmod +x scripts/build_lambda_package.sh
./scripts/build_lambda_package.sh
```

This creates `lambda_package/` directory with all dependencies.

⚠️ **Note**: The package will be large (~500MB+) due to:
- sentence-transformers
- ChromaDB
- LangChain dependencies

## Step 5: Initialize Terraform

```bash
cd terraform
terraform init
```

This downloads the AWS provider and initializes Terraform.

## Step 6: Review Terraform Plan

```bash
terraform plan
```

Review the resources that will be created:
- S3 bucket for Lambda packages
- Lambda function
- API Gateway
- IAM roles and policies
- CloudWatch log groups

## Step 7: Deploy to AWS

```bash
terraform apply
```

Type `yes` when prompted to confirm.

Deployment typically takes 2-5 minutes.

## Step 8: Get API Endpoint

After deployment, get your API endpoint:

```bash
terraform output api_endpoint
```

Example output:
```
https://abc123xyz.execute-api.us-east-1.amazonaws.com/v1
```

## Step 9: Update Frontend API URL

Update your frontend to use the AWS API endpoint:

```typescript
// frontend/src/app/services/api.service.ts
private apiUrl = 'https://your-api-id.execute-api.us-east-1.amazonaws.com/v1/api';
```

## Required AWS Details Summary

| Detail | Description | How to Get |
|--------|-------------|------------|
| **AWS Account ID** | 12-digit account identifier | `aws sts get-caller-identity` |
| **AWS Region** | Deployment region | Choose (e.g., us-east-1) |
| **Access Key ID** | IAM user access key | AWS Console → IAM → Users |
| **Secret Access Key** | IAM user secret key | Created with access key |
| **S3 Bucket Name** | Unique bucket name | Format: `cortexone-agent-lambda-{account-id}` |

## IAM Permissions Required

Your AWS user/role needs these permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "lambda:*",
        "apigateway:*",
        "s3:*",
        "logs:*",
        "iam:CreateRole",
        "iam:AttachRolePolicy",
        "iam:PutRolePolicy",
        "iam:GetRole",
        "iam:PassRole"
      ],
      "Resource": "*"
    }
  ]
}
```

Or use these AWS managed policies:
- `AWSLambda_FullAccess`
- `AmazonAPIGatewayAdministrator`
- `AmazonS3FullAccess`
- `CloudWatchLogsFullAccess`
- `IAMFullAccess` (or create custom policy with minimal permissions)

## Architecture Considerations

### Current Limitations

1. **Large Package Size**: ~500MB+ (Lambda limit is 50MB zipped, 250MB unzipped)
   - **Solution**: Use Lambda Layers or external services

2. **Cold Starts**: Slow first request due to model loading
   - **Solution**: Use provisioned concurrency or external services

3. **Memory**: Requires 2GB+ for embeddings
   - **Solution**: Use external embedding service

### Recommended Production Architecture

For production, consider:

1. **AWS Bedrock** for LLM and embeddings (instead of Ollama and sentence-transformers)
2. **Amazon OpenSearch** or **Pinecone** for vector storage (instead of ChromaDB)
3. **ECS/EKS** for document processing (instead of Lambda)
4. **S3** for document storage
5. **Lambda** only for API orchestration

## Alternative: Deploy with Lambda Layers

To reduce package size, use Lambda Layers:

1. Create Layer with sentence-transformers
2. Create Layer with ChromaDB
3. Reference layers in Lambda function

## Cost Estimation

Approximate monthly costs (us-east-1):

- **Lambda**: ~$0.20 per 1M requests (free tier: 1M requests/month)
- **API Gateway**: ~$3.50 per 1M requests (free tier: 1M requests/month)
- **S3**: ~$0.023 per GB storage
- **CloudWatch Logs**: ~$0.50 per GB ingested
- **Data Transfer**: Varies

Estimated cost for moderate usage: **$10-50/month**

## Troubleshooting

### Package Too Large

```
Error: Lambda function package exceeds maximum allowed size
```

**Solution**: 
- Use Lambda Layers
- Or deploy to ECS/EKS instead

### Timeout Errors

```
Task timed out after 300 seconds
```

**Solution**:
- Increase `lambda_timeout` in terraform.tfvars
- Use external services for heavy operations

### Memory Errors

```
Runtime.ExitError
```

**Solution**:
- Increase `lambda_memory` (max 10GB)
- Use external services for embeddings

### Cold Start Issues

**Solution**:
- Use provisioned concurrency
- Or move to ECS/EKS for persistent services

## Monitoring

### CloudWatch Logs

```bash
# View Lambda logs
aws logs tail /aws/lambda/cortexone-agent --follow

# View API Gateway logs
aws logs tail /aws/apigateway/cortexone-agent --follow
```

### CloudWatch Metrics

Monitor in AWS Console:
- Lambda invocations, errors, duration
- API Gateway requests, latency, errors
- S3 storage and requests

## Cleanup

To remove all resources:

```bash
cd terraform
terraform destroy
```

Type `yes` to confirm.

## Next Steps

1. Set up custom domain for API Gateway (optional)
2. Configure CloudFront for frontend hosting
3. Set up CI/CD pipeline
4. Add monitoring and alerting
5. Optimize with Lambda Layers or external services

## Support

For issues:
- Check CloudWatch Logs
- Review Terraform state: `terraform show`
- Verify IAM permissions: `aws sts get-caller-identity`
- Test API endpoint: `curl https://your-api-endpoint/api/health`

