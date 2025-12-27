# AWS Environment Configuration Guide

This guide explains how to deploy CortexOne Agent to different AWS environments (dev and prod) using separate configurations.

## Overview

The project now supports separate AWS configurations for development and production environments:

- **Development (`terraform/environments/dev/`)**: Lower resources, permissive CORS, 1 day log retention
- **Production (`terraform/environments/prod/`)**: Higher resources, restrictive CORS, 1 day log retention, enhanced monitoring

## AWS Configuration File

All AWS settings are centralized in `src/aws_config.py`, which provides:

- Environment-specific configurations (dev, staging, prod)
- Lambda resource settings (memory, timeout)
- CORS configuration
- Log retention policies
- S3 bucket naming conventions

### Using AWS Config in Code

```python
from src.aws_config import get_dev_config, get_prod_config, get_aws_config

# Get development config
dev_config = get_dev_config()
print(dev_config['lambda_memory'])  # 1024

# Get production config
prod_config = get_prod_config()
print(prod_config['lambda_memory'])  # 2048

# Get config for specific environment
config = get_aws_config('dev')
```

## Environment Differences

### Development Environment

- **Lambda Memory**: 1GB (1024 MB)
- **Lambda Timeout**: 5 minutes
- **Log Retention**: 1 day
- **CORS**: Allow all origins (`*`)
- **X-Ray Tracing**: Disabled
- **Concurrent Executions**: No limit
- **Function Name**: `cortexone-agent-dev`

### Production Environment

- **Lambda Memory**: 2GB (2048 MB) - increased for better performance
- **Lambda Timeout**: 5 minutes
- **Log Retention**: 1 day
- **CORS**: Restricted to specific domains only
- **X-Ray Tracing**: Enabled
- **Concurrent Executions**: Limited to 50
- **Function Name**: `cortexone-agent-prod`

## Deployment

### Quick Deploy

Use the environment-specific deployment script:

```bash
# Deploy to development
./scripts/deploy_to_aws_env.sh dev

# Deploy to production
./scripts/deploy_to_aws_env.sh prod
```

### Manual Deployment

1. **Navigate to environment directory:**
   ```bash
   cd terraform/environments/dev  # or prod
   ```

2. **Copy and configure variables:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

3. **Build Lambda package:**
   ```bash
   cd ../../..
   ./scripts/build_lambda_package.sh
   ```

4. **Initialize and deploy:**
   ```bash
   cd terraform/environments/dev
   terraform init
   terraform plan
   terraform apply
   ```

## Configuration Files

### Development

- **Location**: `terraform/environments/dev/`
- **Variables**: `terraform.tfvars.example` → `terraform.tfvars`
- **Main Config**: `main.tf`

### Production

- **Location**: `terraform/environments/prod/`
- **Variables**: `terraform.tfvars.example` → `terraform.tfvars`
- **Main Config**: `main.tf` (includes Terraform state backend configuration)

## Environment Variables

Set these in your shell or `.env` file:

```bash
# AWS Configuration
export AWS_REGION=us-east-1
export AWS_ACCOUNT_ID=123456789012  # Your AWS account ID

# Environment Selection
export AWS_ENVIRONMENT=dev  # or prod

# Ollama Configuration (optional, can override in terraform.tfvars)
export OLLAMA_BASE_URL=http://localhost:11434
export OLLAMA_MODEL=llama3.2
```

## Terraform State Management

### Development

Development uses local state by default. For team collaboration, consider using remote state:

```hcl
terraform {
  backend "s3" {
    bucket = "cortexone-terraform-state-dev"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}
```

### Production

**Production MUST use remote state** for safety and collaboration:

```hcl
terraform {
  backend "s3" {
    bucket         = "cortexone-terraform-state-prod"
    key            = "terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock-prod"  # For state locking
  }
}
```

## Security Best Practices

### Development

- CORS allows all origins (`*`) - acceptable for dev
- No concurrent execution limits
- Short log retention (1 day)

### Production

1. **CORS Configuration**: Never use wildcards. Specify exact domains:
   ```hcl
   cors_origins = [
     "https://app.example.com",
     "https://www.example.com"
   ]
   ```

2. **Terraform State**: Use encrypted S3 backend with DynamoDB locking

3. **IAM Permissions**: Follow principle of least privilege

4. **Secrets Management**: Use AWS Secrets Manager or Parameter Store

5. **Monitoring**: Enable X-Ray tracing and CloudWatch alarms

6. **Resource Limits**: Set appropriate concurrent execution limits

## Switching Between Environments

To switch between environments:

1. **Set environment variable:**
   ```bash
   export AWS_ENVIRONMENT=dev  # or prod
   ```

2. **Update AWS profile (if using multiple AWS accounts):**
   ```bash
   export AWS_PROFILE=dev-profile  # or prod-profile
   ```

3. **Use environment-specific deployment script:**
   ```bash
   ./scripts/deploy_to_aws_env.sh dev
   ```

## Troubleshooting

### Common Issues

1. **"Environment not found" error**
   - Ensure you're using `dev` or `prod` (lowercase)
   - Check that `terraform/environments/{env}/` directory exists

2. **"S3 bucket name already exists"**
   - S3 bucket names are globally unique
   - Update bucket name in `terraform.tfvars` with your account ID

3. **"Invalid CORS origins" in production**
   - Production requires specific domains (no wildcards)
   - Update `cors_origins` in `terraform.tfvars`

4. **State locking errors**
   - Another process may be using Terraform
   - Check DynamoDB table for locks
   - Wait or force-unlock if needed (use with caution)

## Monitoring

### CloudWatch Logs

```bash
# Lambda logs
aws logs tail /aws/lambda/cortexone-agent-dev --follow

# API Gateway logs
aws logs tail /aws/apigateway/cortexone-agent-dev --follow
```

### CloudWatch Metrics

Monitor:
- Lambda invocations
- Lambda errors
- Lambda duration
- API Gateway 4xx/5xx errors
- API Gateway latency

### X-Ray Tracing (Production)

Enable X-Ray in production to trace requests:
- View service map
- Identify bottlenecks
- Debug performance issues

## Additional Resources

- [AWS Deployment Guide](./AWS_DEPLOYMENT_GUIDE.md) - General deployment guide
- [Terraform Documentation](https://www.terraform.io/docs) - Terraform reference
- [AWS Lambda Best Practices](https://docs.aws.amazon.com/lambda/latest/dg/best-practices.html)

