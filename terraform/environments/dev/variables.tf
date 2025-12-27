variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}


variable "container_image_uri" {
  description = "ECR container image URI (e.g., 123456789012.dkr.ecr.us-east-1.amazonaws.com/cortexone-agent:latest). Required for container deployment"
  type        = string
}

variable "vector_db_s3_bucket_name" {
  description = "S3 bucket name for ChromaDB vector database storage (e.g., cortexone-agent-vector-db-dev-123456789012)"
  type        = string
  default     = ""
}

variable "frontend_s3_bucket_name" {
  description = "S3 bucket name for frontend hosting (e.g., cortexone-agent-frontend-dev-123456789012)"
  type        = string
  default     = ""
}

variable "frontend_custom_domain" {
  description = "Custom domain for frontend CloudFront distribution (optional)"
  type        = string
  default     = ""
}

variable "frontend_acm_certificate_arn" {
  description = "ACM certificate ARN for custom domain (required if frontend_custom_domain is set)"
  type        = string
  default     = ""
}

