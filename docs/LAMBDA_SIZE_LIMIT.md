# AWS Lambda Size Limit Issue

## Problem

AWS Lambda has strict size limits:
- **Unzipped size**: 250MB (262144000 bytes) - **HARD LIMIT**
- **Zipped size**: 50MB for direct upload, 250MB via S3

The CortexOne Agent package is **~1.1GB unzipped**, which exceeds the Lambda limit.

## Solutions

### Option 1: Use Lambda Layers (Recommended for large dependencies)

Move large dependencies to Lambda Layers:

1. **Create separate layers for:**
   - ChromaDB and its dependencies
   - sentence-transformers and transformers
   - PyTorch/ONNX runtime (if using)

2. **Layer size limit**: 250MB unzipped per layer (5 layers max = 1.25GB total)

**Steps:**
```bash
# Create layer packages
mkdir -p layers/chromadb-layer
mkdir -p layers/transformers-layer

# Install dependencies to layers
pip install chromadb -t layers/chromadb-layer/python/
pip install sentence-transformers transformers -t layers/transformers-layer/python/

# Create layer zip files
cd layers/chromadb-layer && zip -r ../chromadb-layer.zip . && cd ../..
cd layers/transformers-layer && zip -r ../transformers-layer.zip . && cd ../..
```

### Option 2: Use Container Image (Easiest - Up to 10GB)

Deploy as a container image instead of zip package:

1. Create `Dockerfile`:
```dockerfile
FROM public.ecr.aws/lambda/python:3.11

# Copy requirements
COPY requirements.txt ${LAMBDA_TASK_ROOT}

# Install dependencies
RUN pip install -r requirements.txt --target "${LAMBDA_TASK_ROOT}"

# Copy application code
COPY src ${LAMBDA_TASK_ROOT}/src
COPY lambda_handler.py ${LAMBDA_TASK_ROOT}

# Set handler
CMD [ "lambda_handler.lambda_handler" ]
```

2. Build and push to ECR
3. Update Terraform to use container image

### Option 3: Optimize Package (Reduce size)

Remove unnecessary files:

1. **Exclude test files and documentation:**
```bash
# Remove test files
find lambda_package -type d -name "__pycache__" -exec rm -rf {} +
find lambda_package -type d -name "tests" -exec rm -rf {} +
find lambda_package -name "*.pyc" -delete
find lambda_package -name "*.pyo" -delete
find lambda_package -name "*.pyd" -delete
```

2. **Remove documentation:**
```bash
find lambda_package -name "*.md" -delete
find lambda_package -name "*.txt" -not -name "requirements.txt" -delete
```

3. **Use lighter models:**
   - Use smaller embedding models
   - Consider quantized models

### Option 4: Use External Services (Best for Production)

For production, consider using managed services:

1. **Embeddings**: AWS Bedrock, OpenAI API, Cohere API
2. **Vector Database**: Amazon OpenSearch, Pinecone, Weaviate
3. **LLM**: AWS Bedrock, OpenAI API, Anthropic API

This reduces Lambda package size significantly.

## Recommended Approach

For **development/testing**: Use Option 2 (Container Image) - easiest and quickest

For **production**: Use Option 4 (External Services) - most scalable and cost-effective

## Implementation

### Quick Fix: Container Image Deployment

I can help you:
1. Create a Dockerfile
2. Update Terraform to use container image
3. Set up ECR repository
4. Build and deploy script

Would you like me to implement the container image approach?

