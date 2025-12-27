output "ollama_private_ip" {
  description = "Private IP address of Ollama instance"
  value       = aws_instance.ollama.private_ip
}

output "ollama_public_ip" {
  description = "Public IP address of Ollama instance (if using EIP)"
  value       = aws_eip.ollama.public_ip
}

output "ollama_endpoint" {
  description = "Ollama endpoint URL (using private IP for VPC communication)"
  value       = "http://${aws_instance.ollama.private_ip}:11434"
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.ollama.id
}

output "security_group_id" {
  description = "Security group ID for Ollama instance"
  value       = aws_security_group.ollama.id
}

