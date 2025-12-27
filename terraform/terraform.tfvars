# AWS Configuration
aws_region = "us-east-1"
environment = "dev"

# Lambda Configuration
function_name = "cortexone-agent"
lambda_timeout = 300
lambda_memory  = 2048

# S3 Configuration
s3_bucket_name = "cortexone-agent-lambda-340752807059"

# API Gateway Configuration
api_stage = "v1"
cors_origins = ["https://your-frontend-domain.com"]

# Ollama Configuration
ollama_base_url = "https://your-ollama-endpoint.com"  # Or use AWS Lambda Layer with Ollama
ollama_model    = "llama3.2"

# CloudWatch Logs
log_retention_days = 7

