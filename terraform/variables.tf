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

variable "s3_bucket_name" {
  description = "S3 bucket name for Lambda deployment package"
  type        = string
  default     = "cortexone-agent-lambda"
}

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

