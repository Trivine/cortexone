# EC2 instance for Ollama service
resource "aws_instance" "ollama" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  key_name      = var.key_pair_name != "" ? var.key_pair_name : null # Optional: for SSH access

  vpc_security_group_ids = [aws_security_group.ollama.id]
  subnet_id              = var.subnet_id

  user_data = <<-EOF
              #!/bin/bash
              set -e
              
              # Install Ollama
              curl -fsSL https://ollama.com/install.sh | sh
              
              # Configure Ollama to listen on all interfaces (0.0.0.0)
              # Create systemd override directory
              mkdir -p /etc/systemd/system/ollama.service.d
              
              # Create override file to set OLLAMA_HOST environment variable
              cat > /etc/systemd/system/ollama.service.d/override.conf <<'OVERRIDE'
              [Service]
              Environment="OLLAMA_HOST=0.0.0.0:11434"
              OVERRIDE
              
              # Reload systemd and restart Ollama
              systemctl daemon-reload
              systemctl enable ollama
              systemctl restart ollama
              
              # Wait for Ollama to be ready
              echo "Waiting for Ollama to start..."
              for i in {1..30}; do
                if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
                  echo "Ollama is ready and listening on 0.0.0.0:11434"
                  break
                fi
                sleep 2
              done
              
              # Pull the default model in background (this can take a while)
              echo "Pulling model ${var.ollama_model}..."
              nohup /usr/local/bin/ollama pull ${var.ollama_model} > /var/log/ollama-pull.log 2>&1 &
              EOF

  tags = {
    Name        = "${var.function_name}-ollama"
    Environment = var.environment
    Purpose     = "Ollama LLM Service"
  }
}

# Security group for Ollama EC2 instance
resource "aws_security_group" "ollama" {
  name        = "${var.function_name}-ollama-sg"
  description = "Security group for Ollama EC2 instance"
  vpc_id      = var.vpc_id

  # Allow inbound from ECS tasks on Ollama port
  ingress {
    from_port       = 11434
    to_port         = 11434
    protocol        = "tcp"
    security_groups = var.allowed_security_group_ids # ECS task security group
    description     = "Allow Ollama API from ECS tasks"
  }

  # Allow SSH (optional, can be removed for production)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Restrict this in production
    description = "SSH access"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name        = "${var.function_name}-ollama-sg"
    Environment = var.environment
  }
}

# Latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Elastic IP for stable connection (optional but recommended)
resource "aws_eip" "ollama" {
  domain = "vpc"
  instance = aws_instance.ollama.id

  tags = {
    Name        = "${var.function_name}-ollama-eip"
    Environment = var.environment
  }
}

