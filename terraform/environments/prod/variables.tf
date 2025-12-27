variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "ollama_base_url" {
  description = "Base URL for Ollama service (use production endpoint)"
  type        = string
}

variable "ollama_model" {
  description = "Ollama model name to use"
  type        = string
  default     = "llama3.2"
}

variable "container_image_uri" {
  description = "ECR container image URI (e.g., 123456789012.dkr.ecr.us-east-1.amazonaws.com/cortexone-agent:latest). Required for container deployment"
  type        = string
}

variable "cors_origins" {
  description = "Allowed CORS origins for production (restrictive)"
  type        = list(string)
  default     = []
  
  validation {
    condition     = length(var.cors_origins) > 0
    error_message = "CORS origins must be specified for production environment."
  }
}

