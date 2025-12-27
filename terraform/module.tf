# Terraform Module Configuration
# This file reorganizes main.tf into a reusable module

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Include the main configuration as a module
# The environments/dev and environments/prod will call this
# For backwards compatibility, we'll also keep main.tf for direct use

