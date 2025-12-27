# Production Environment Configuration
# This file uses the main terraform module with prod-specific settings

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure backend for production state management
  # backend "s3" {
  #   bucket         = "cortexone-terraform-state-prod"
  #   key            = "terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock-prod"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = "production"
      ManagedBy   = "terraform"
      Project     = "CortexOne Agent"
    }
  }
}

# Use the CortexOne Agent module
module "cortexone_agent" {
  source = "../../modules/cortexone_agent"

  # Environment
  environment = "prod"

  # Lambda Configuration (Production - Higher resources)
  function_name       = "cortexone-agent-prod"
  lambda_timeout      = 300  # 5 minutes
  lambda_memory       = 2048  # 2GB (increased for production)

  # API Gateway
  api_stage    = "prod"
  cors_origins = var.cors_origins  # Restrictive CORS for production

  # Logging
  log_retention_days = 1

  # Ollama Configuration
  ollama_base_url = var.ollama_base_url
  ollama_model    = var.ollama_model

  # Production-specific settings
  enable_xray_tracing                 = true  # Enable X-Ray tracing in prod
  lambda_reserved_concurrent_executions = 50  # Limit concurrent executions

  # Container image deployment (required)
  container_image_uri = var.container_image_uri
}

