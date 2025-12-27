variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "cortexone-agent"
}

# S3 bucket removed - using container images only

variable "lambda_timeout" {
  description = "Lambda function timeout in seconds"
  type        = number
  default     = 300  # 5 minutes (increased for embedding generation)
}

variable "lambda_memory" {
  description = "Lambda function memory in MB"
  type        = number
  default     = 2048  # 2GB (required for sentence-transformers)
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 7
}

variable "api_stage" {
  description = "API Gateway stage name"
  type        = string
  default     = "v1"
}

variable "cors_origins" {
  description = "CORS allowed origins"
  type        = list(string)
  default     = ["*"]  # Configure appropriately for production
}

variable "ollama_base_url" {
  description = "Ollama base URL (if using external Ollama service)"
  type        = string
  default     = "http://localhost:11434"
}

variable "ollama_model" {
  description = "Ollama model to use"
  type        = string
  default     = "llama3.2"
}

# lambda_runtime removed - not needed for container images

variable "enable_xray_tracing" {
  description = "Enable X-Ray tracing"
  type        = bool
  default     = false
}

variable "lambda_reserved_concurrent_executions" {
  description = "Reserved concurrent executions for Lambda (null = no limit)"
  type        = number
  default     = null
}

variable "container_image_uri" {
  description = "ECR container image URI (required for container deployment)"
  type        = string
}

variable "vector_db_s3_bucket_name" {
  description = "S3 bucket name for ChromaDB vector database storage"
  type        = string
}

