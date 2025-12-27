variable "function_name" {
  description = "Base name for Ollama resources"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where Ollama instance will be deployed"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for Ollama instance (preferably private subnet)"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for Ollama"
  type        = string
  default     = "t3.large" # Recommended: 8 GB RAM for llama3.2 (t3.medium/4GB may cause OOM errors)
}

variable "key_pair_name" {
  description = "EC2 Key Pair name for SSH access (optional)"
  type        = string
  default     = ""
}

variable "ollama_model" {
  description = "Ollama model to pull on startup"
  type        = string
  default     = "llama3.2"
}

variable "allowed_security_group_ids" {
  description = "List of security group IDs that should be allowed to access Ollama (e.g., ECS task security group)"
  type        = list(string)
}

