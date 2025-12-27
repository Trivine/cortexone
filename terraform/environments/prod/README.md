# Production Environment Deployment

This directory contains Terraform configurations for the **production** environment.

⚠️ **WARNING**: This is for PRODUCTION deployment. Double-check all configurations before applying.

## Pre-Deployment Checklist

- [ ] Updated `terraform.tfvars` with production values
- [ ] Set restrictive CORS origins (no wildcards)
- [ ] Configured production Ollama endpoint
- [ ] Set up Terraform state backend (S3 + DynamoDB recommended)
- [ ] Verified AWS credentials have appropriate permissions
- [ ] Reviewed and updated S3 bucket name with account ID

## Quick Start

1. **Copy the example variables file:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **Build and push container image:**
   ```bash
   cd ../../..
   ./scripts/build_and_push_container.sh
   ```
   This will output the container image URI.

3. **Edit `terraform.tfvars` with PRODUCTION values:**
   ```bash
   # Update container_image_uri with the image URI from step 2
   # Set production Ollama endpoint
   # Set restrictive CORS origins (your production domain)
   ```

4. **Configure Terraform backend (recommended for production):**
   Edit `main.tf` and uncomment the backend configuration:
   ```hcl
   backend "s3" {
     bucket         = "cortexone-terraform-state-prod"
     key            = "terraform.tfstate"
     region         = "us-east-1"
     encrypt        = true
     dynamodb_table = "terraform-state-lock-prod"
   }
   ```

5. **Initialize Terraform:**
   ```bash
   terraform init
   ```

6. **Plan deployment (review carefully):**
   ```bash
   terraform plan
   ```

7. **Deploy:**
   ```bash
   terraform apply
   ```

## Configuration

- **Lambda Memory**: 2GB (2048 MB) - increased for production
- **Lambda Timeout**: 5 minutes
- **Log Retention**: 1 day
- **CORS**: Restricted to production domains only
- **X-Ray Tracing**: Enabled
- **Concurrent Executions**: Limited to 50

## Security Considerations

1. **CORS**: Never use wildcards (*) in production
2. **State Management**: Use remote state backend with encryption
3. **IAM**: Follow principle of least privilege
4. **Secrets**: Use AWS Secrets Manager or Parameter Store for sensitive data
5. **Monitoring**: Enable CloudWatch alarms and X-Ray tracing

## Outputs

After deployment, view outputs:
```bash
terraform output
```

Key outputs:
- `api_gateway_url` - Production API endpoint URL
- `lambda_function_name` - Lambda function name
- `cloudwatch_log_group` - Log group name for monitoring

