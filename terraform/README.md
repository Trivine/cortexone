# Terraform AWS Lambda Deployment

This Terraform configuration deploys the CortexOne Agent as an AWS Lambda function with API Gateway.

## Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** >= 1.0 installed
3. **Python 3.11** (for Lambda runtime)
4. **S3 bucket** for storing Lambda deployment packages (will be created)

## Architecture

- **AWS Lambda**: Runs the chatbot application
- **API Gateway**: HTTP API endpoint
- **S3**: Stores Lambda deployment packages
- **CloudWatch**: Logging and monitoring
- **IAM**: Roles and permissions

## Deployment Steps

### 1. Configure Variables

Copy and customize the terraform variables:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 2. Build Lambda Package

Build the Lambda deployment package:

```bash
cd ..
chmod +x scripts/build_lambda_package.sh
./scripts/build_lambda_package.sh
```

### 3. Initialize Terraform

```bash
cd terraform
terraform init
```

### 4. Plan Deployment

```bash
terraform plan
```

### 5. Deploy

```bash
terraform apply
```

Type `yes` when prompted.

### 6. Get API Endpoint

After deployment, get your API endpoint:

```bash
terraform output api_endpoint
```

## Important Notes

### Lambda Constraints

1. **Package Size**: The Lambda package will be large (~500MB+) due to:
   - sentence-transformers
   - ChromaDB
   - LangChain dependencies
   
   **Recommendation**: Use Lambda Layers or external services:
   - Use AWS Bedrock for embeddings instead of sentence-transformers
   - Use Amazon OpenSearch or Pinecone for vector storage instead of ChromaDB
   - Use external Ollama service or AWS Bedrock for LLM

2. **Memory & Timeout**: 
   - Default: 2048 MB memory, 300 seconds timeout
   - Adjust in `variables.tf` if needed

3. **Cold Starts**: 
   - First request may be slow due to model loading
   - Consider using provisioned concurrency

### Alternative Architecture (Recommended)

For production, consider:

1. **Separate Services**:
   - Lambda for API orchestration
   - ECS/EKS for embedding and vector operations
   - External vector database (Pinecone, Weaviate, OpenSearch)
   - AWS Bedrock for LLM and embeddings

2. **Lambda Layers**:
   - Create Lambda Layer for sentence-transformers
   - Create Lambda Layer for ChromaDB
   - Reduces package size

### Environment Variables

Set in `terraform/main.tf` or via AWS Console:
- `OLLAMA_BASE_URL`: URL to Ollama service (or use AWS Bedrock)
- `OLLAMA_MODEL`: Model name to use

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

## Monitoring

- CloudWatch Logs: `/aws/lambda/<function-name>`
- API Gateway Logs: `/aws/apigateway/<function-name>`
- Lambda Metrics: Available in CloudWatch Metrics

## Troubleshooting

1. **Package too large**: Use Lambda Layers or reduce dependencies
2. **Timeout errors**: Increase `lambda_timeout` in variables
3. **Memory errors**: Increase `lambda_memory` in variables
4. **Cold start issues**: Use provisioned concurrency or external services

