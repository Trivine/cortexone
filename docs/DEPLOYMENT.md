# AWS Lambda Deployment Guide

This guide explains how to deploy the CortexOne Agent to AWS Lambda using Terraform.

## Architecture Overview

The deployment uses a **multi-agent architecture**:

1. **Chat Agent**: Generates responses from document context
2. **Reasoning Agent**: Analyzes chat responses and provides recommendations
3. **Multi-Agent Coordinator**: Orchestrates both agents

## Prerequisites

1. AWS Account with appropriate permissions
2. AWS CLI configured (`aws configure`)
3. Terraform >= 1.0 installed
4. Python 3.11+ for building package

## Quick Start

### 1. Build Lambda Package

```bash
chmod +x scripts/build_lambda_package.sh
./scripts/build_lambda_package.sh
```

This creates a `lambda_package/` directory with all dependencies.

### 2. Configure Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your AWS account details
```

Important variables to set:
- `s3_bucket_name`: Must be globally unique (add your account ID)
- `aws_region`: Your preferred AWS region
- `ollama_base_url`: URL to your Ollama service (or use AWS Bedrock)

### 3. Deploy

```bash
terraform init
terraform plan
terraform apply
```

### 4. Get API Endpoint

```bash
terraform output api_endpoint
```

Use this URL as your API base URL.

## Architecture Considerations

### Lambda Constraints

The Lambda package will be **large** (~500MB+) due to:
- sentence-transformers (embeddings model)
- ChromaDB (vector database)
- LangChain dependencies

**Recommendations for Production:**

1. **Use AWS Services Instead:**
   - **AWS Bedrock** for embeddings and LLM (instead of sentence-transformers and Ollama)
   - **Amazon OpenSearch** or **Pinecone** for vector storage (instead of ChromaDB)
   
2. **Use Lambda Layers:**
   - Package large dependencies as Lambda Layers
   - Reduces deployment package size

3. **Split Services:**
   - Keep Lambda for API orchestration only
   - Use ECS/EKS for embedding and vector operations
   - Use external services for heavy computation

### Recommended Production Architecture

```
API Gateway → Lambda (Orchestration) → AWS Bedrock (LLM + Embeddings)
                                  → Amazon OpenSearch (Vector DB)
                                  → S3 (Document Storage)
```

## Multi-Agent System Usage

### API Request

```json
POST /api/chat
{
  "question": "What are the HR policies?",
  "document_type": "HR",
  "n_results": 5,
  "include_reasoning": true
}
```

### API Response

```json
{
  "answer": "The HR policies state...",
  "sources": ["policy.pdf"],
  "context_used": "...",
  "reasoning": {
    "reasoning": "The response is comprehensive...",
    "confidence": "high",
    "recommendations": [
      "Consider checking section 3.2 for more details",
      "Refer to the employee handbook for examples"
    ],
    "analysis": "The answer covers the main points..."
  },
  "confidence": "high"
}
```

### Disable Reasoning (Faster)

Set `include_reasoning: false` for faster responses without analysis.

## Environment Variables

Configure in `terraform/main.tf`:

- `OLLAMA_BASE_URL`: Ollama service endpoint
- `OLLAMA_MODEL`: Model to use (e.g., "llama3.2")

## Monitoring

- **CloudWatch Logs**: `/aws/lambda/<function-name>`
- **API Gateway Logs**: `/aws/apigateway/<function-name>`
- **Lambda Metrics**: Available in CloudWatch Metrics

## Troubleshooting

1. **Package Size Error**: 
   - Use Lambda Layers for large dependencies
   - Or switch to AWS managed services

2. **Timeout Errors**: 
   - Increase `lambda_timeout` in variables.tf
   - Consider using provisioned concurrency

3. **Memory Errors**: 
   - Increase `lambda_memory` (default: 2048 MB)
   - Consider external services for heavy operations

4. **Cold Starts**: 
   - Use provisioned concurrency
   - Or move heavy operations to external services

## Cleanup

```bash
terraform destroy
```

This removes all created resources.

## Cost Optimization

1. Use AWS Bedrock (pay-per-use) instead of self-hosted Ollama
2. Use Amazon OpenSearch Serverless for vector storage
3. Use Lambda Layers to reduce package size
4. Consider Reserved Capacity for predictable workloads

