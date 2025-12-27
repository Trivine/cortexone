#!/bin/bash
# Script to fix Ollama to listen on all interfaces (0.0.0.0) on existing EC2 instance
# Requires SSH access to EC2 instance

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

echo "🔧 Fixing Ollama to listen on all interfaces..."

# Get EC2 instance ID and IP
cd "$TERRAFORM_DIR"
INSTANCE_ID=$(terraform output -raw ollama_instance_id 2>/dev/null || echo "")
INSTANCE_IP=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --region us-east-1 \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text 2>/dev/null || echo "")

if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" == "null" ]; then
    echo "❌ Error: Could not get Ollama EC2 instance ID"
    echo "   Make sure Ollama EC2 is deployed: terraform apply"
    exit 1
fi

if [ -z "$INSTANCE_IP" ] || [ "$INSTANCE_IP" == "None" ]; then
    echo "❌ Error: Could not get EC2 instance public IP"
    echo "   Instance may not have a public IP or may not be running"
    exit 1
fi

echo "✅ Instance ID: $INSTANCE_ID"
echo "✅ Public IP: $INSTANCE_IP"
echo ""
echo "⚠️  This script requires SSH access to the EC2 instance."
echo "   Make sure you have:"
echo "   1. EC2 key pair configured (ec2_key_pair_name in terraform.tfvars)"
echo "   2. SSH access to the instance"
echo ""

read -p "Do you want to continue? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 0
fi

# Check if key pair is configured
KEY_PAIR=$(terraform output -raw ec2_key_pair_name 2>/dev/null || echo "")
if [ -z "$KEY_PAIR" ] || [ "$KEY_PAIR" == "" ]; then
    echo "⚠️  Warning: No EC2 key pair configured. You'll need to provide SSH credentials manually."
    echo ""
    read -p "Enter SSH user (default: ec2-user): " SSH_USER
    SSH_USER=${SSH_USER:-ec2-user}
    read -p "Enter path to SSH key file: " SSH_KEY
else
    SSH_USER="ec2-user"
    SSH_KEY="$HOME/.ssh/${KEY_PAIR}.pem"
    echo "Using key pair: $KEY_PAIR"
    echo "Using SSH key: $SSH_KEY"
    
    if [ ! -f "$SSH_KEY" ]; then
        echo "⚠️  Warning: SSH key file not found at $SSH_KEY"
        read -p "Enter path to SSH key file: " SSH_KEY
    fi
fi

echo ""
echo "🔧 Connecting to EC2 instance and fixing Ollama configuration..."

# Create systemd override to make Ollama listen on all interfaces
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no "$SSH_USER@$INSTANCE_IP" << 'REMOTE_SCRIPT'
set -e

echo "Creating systemd override directory..."
sudo mkdir -p /etc/systemd/system/ollama.service.d

echo "Creating override configuration..."
sudo bash -c 'cat > /etc/systemd/system/ollama.service.d/override.conf <<EOF
[Service]
Environment="OLLAMA_HOST=0.0.0.0:11434"
EOF'

echo "Reloading systemd daemon..."
sudo systemctl daemon-reload

echo "Restarting Ollama service..."
sudo systemctl restart ollama

echo "Waiting for Ollama to start..."
sleep 5

echo "Checking Ollama status..."
sudo systemctl status ollama --no-pager -l || true

echo "Testing Ollama API..."
curl -s http://localhost:11434/api/tags || echo "Ollama not ready yet, wait a bit longer"

echo ""
echo "✅ Ollama should now be listening on 0.0.0.0:11434"
REMOTE_SCRIPT

echo ""
echo "✅ Ollama configuration updated!"
echo ""
echo "📋 Verification:"
echo "   Test from ECS task or locally:"
echo "   curl http://$INSTANCE_IP:11434/api/tags"
echo ""
echo "   (Note: This will only work if security group allows your IP)"

