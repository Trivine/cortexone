# Development Environment Configuration
# This directory contains dev-specific Terraform configurations

# Include the parent directory's main.tf resources
# Variables are set via terraform.tfvars
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# S3 bucket for ChromaDB vector database storage (shared resource)
resource "aws_s3_bucket" "vector_db" {
  bucket = var.vector_db_s3_bucket_name

  tags = {
    Name        = "CortexOne Agent Vector DB Storage"
    Environment = "dev"
    Purpose     = "ChromaDB vector database persistence"
  }
}

resource "aws_s3_bucket_versioning" "vector_db" {
  bucket = aws_s3_bucket.vector_db.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "vector_db" {
  bucket = aws_s3_bucket.vector_db.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "vector_db" {
  bucket = aws_s3_bucket.vector_db.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Use the ECS Fargate module
module "cortexone_agent" {
  source = "../../modules/ecs_fargate"

  # Environment
  environment = "dev"

  # Service Configuration
  function_name  = "cortexone-agent-dev"
  task_cpu       = 1024    # 1 vCPU
  task_memory    = 2048    # 2GB
  desired_count  = 1

  # VPC Configuration
  vpc_cidr            = "10.0.0.0/16"
  availability_zones  = ["us-east-1a", "us-east-1b"]

  # Logging
  log_retention_days        = 1
  enable_container_insights = false


  # Container image deployment (required)
  container_image_uri = var.container_image_uri
  
  # Vector DB S3 bucket
  vector_db_s3_bucket_name = aws_s3_bucket.vector_db.id
  vector_db_s3_bucket_arn  = aws_s3_bucket.vector_db.arn

  # CORS - specify CloudFront origin explicitly (required when allow_credentials=True)
  cors_origins = ["https://d16zi1qeze4rll.cloudfront.net", "http://localhost:4200"]  # CloudFront + local dev
}


# API Gateway (optional - proxies to ALB)
module "api_gateway" {
  source = "../../modules/api_gateway"

  function_name       = "cortexone-agent-dev"
  environment         = "dev"
  alb_dns_name        = module.cortexone_agent.alb_dns_name
  stage_name          = "dev"
  cors_origins        = ["*"]  # Allow all origins in dev
  log_retention_days  = 1
}

# Frontend deployment (S3 + CloudFront)
module "frontend" {
  source = "../../modules/frontend"

  environment     = "dev"
  s3_bucket_name  = var.frontend_s3_bucket_name
  custom_domain   = var.frontend_custom_domain
  acm_certificate_arn = var.frontend_acm_certificate_arn
}

