# Ollama EC2 Setup Guide

This guide explains how to deploy Ollama on a separate EC2 instance and connect it to the ECS Fargate application.

## Architecture

```
┌─────────────────┐         ┌─────────────────┐
│   ECS Fargate   │────────▶│   Ollama EC2    │
│   (FastAPI)     │  VPC    │   (Port 11434)  │
└─────────────────┘         └─────────────────┘
```

- **ECS Fargate**: Runs the FastAPI application
- **EC2 Instance**: Runs Ollama service with LLM models
- **VPC Communication**: Both services communicate via private IP addresses
- **Security Groups**: Only ECS tasks can access Ollama on port 11434

## Deployment Steps

### 1. Initialize Terraform

```bash
cd terraform/environments/dev
terraform init
```

This downloads the new `ollama_ec2` module.

### 2. Review Changes

```bash
terraform plan
```

This shows what will be created:
- EC2 instance (t3.medium by default)
- Security groups
- Elastic IP (for stable connection)
- User data script to install and start Ollama

### 3. Deploy Infrastructure

```bash
terraform apply
```

This creates:
1. ECS Fargate infrastructure (if not already created)
2. Ollama EC2 instance in private subnet
3. Security group allowing ECS tasks to access Ollama

**Note**: The ECS task definition will initially have a placeholder Ollama URL. We'll update it in step 6.

### 4. Rebuild Docker Image (without Ollama)

```bash
cd ../../
./scripts/build_and_push_container_ecs.sh
```

This builds a new image without Ollama (it's now on EC2).

### 5. Wait for Ollama Installation

The EC2 instance user data script installs Ollama and starts the service. 
The model download happens in the background.

To check if Ollama is ready:

```bash
# Get EC2 instance public IP
OLLAMA_IP=$(terraform output -raw ollama_public_ip)

# SSH to instance (if key pair is configured)
ssh ec2-user@$OLLAMA_IP

# Check Ollama status
curl http://localhost:11434/api/tags

# Check if model is downloading/pulled
tail -f /var/log/ollama-pull.log
```

### 6. Update ECS Task Definition with Ollama Endpoint

```bash
./scripts/update_ecs_ollama_endpoint.sh dev
```

This script:
- Gets Ollama endpoint from Terraform output
- Updates ECS task definition with the correct `OLLAMA_BASE_URL`
- Forces a new deployment

### 7. Verify Deployment

```bash
# Check ECS service status
aws ecs describe-services \
  --cluster cortexone-agent-dev-cluster \
  --services cortexone-agent-dev-service \
  --region us-east-1

# Test chat endpoint
curl -X POST https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api/chat \
  -H "Content-Type: application/json" \
  -d '{"question":"test","document_type":"HR"}'
```

## Configuration

### EC2 Instance Type

Default: `t3.medium`

Minimum recommended for Ollama:
- **t3.medium**: 2 vCPU, 4 GB RAM (good for llama3.2)
- **t3.large**: 2 vCPU, 8 GB RAM (better for larger models)
- **t3.xlarge**: 4 vCPU, 16 GB RAM (for production with multiple models)

To change, update `terraform/environments/dev/terraform.tfvars`:

```hcl
ollama_instance_type = "t3.large"
```

### EC2 Key Pair (Optional)

For SSH access to the Ollama EC2 instance:

```hcl
ec2_key_pair_name = "my-key-pair"
```

If left empty, you won't be able to SSH into the instance (recommended for production).

### Ollama Model

Default: `llama3.2`

To change, update `terraform/environments/dev/terraform.tfvars`:

```hcl
ollama_model = "mistral"  # or any other model
```

## Monitoring

### Check Ollama EC2 Status

```bash
# Get instance ID
INSTANCE_ID=$(terraform output -raw ollama_instance_id)

# Check instance status
aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --region us-east-1 \
  --query 'Reservations[0].Instances[0].State.Name'

# View CloudWatch logs (if configured)
```

### Check Ollama Service

```bash
# Get Ollama endpoint
OLLAMA_ENDPOINT=$(terraform output -raw ollama_endpoint)

# Test Ollama API (from within VPC or via EC2 instance)
curl $OLLAMA_ENDPOINT/api/tags
```

### View EC2 Instance Logs

```bash
# Get instance ID
INSTANCE_ID=$(terraform output -raw ollama_instance_id)

# View system logs
aws ec2 get-console-output \
  --instance-id $INSTANCE_ID \
  --region us-east-1 \
  --latest \
  --output text
```

## Troubleshooting

### Connection Refused Error

If chat endpoint still returns "Connection refused":

1. **Check Ollama is running on EC2**:
   ```bash
   # SSH to EC2 instance
   ssh ec2-user@<EC2_PUBLIC_IP>
   sudo systemctl status ollama
   curl http://localhost:11434/api/tags
   ```

2. **Check Security Group**:
   - ECS task security group should be in Ollama's allowed list
   - Verify with: `terraform output`

3. **Check ECS Task Environment Variable**:
   ```bash
   aws ecs describe-task-definition \
     --task-definition cortexone-agent-dev \
     --region us-east-1 \
     --query 'taskDefinition.containerDefinitions[0].environment'
   ```
   Should show `OLLAMA_BASE_URL` with Ollama EC2 private IP.

4. **Check ECS Task Logs**:
   ```bash
   aws logs tail /ecs/cortexone-agent-dev --since 10m --region us-east-1
   ```

### Model Not Downloading

The model download happens in the background. Check:

```bash
# SSH to EC2
ssh ec2-user@<EC2_PUBLIC_IP>

# Check download log
tail -f /var/log/ollama-pull.log

# Manually pull if needed
sudo ollama pull llama3.2
```

### High EC2 Costs

- Use smaller instance types for development
- Stop EC2 instance when not in use: `aws ec2 stop-instances --instance-ids <ID>`
- Use Spot Instances for cost savings (not configured by default)

## Cleanup

To remove Ollama EC2 instance:

```bash
cd terraform/environments/dev
terraform destroy -target=module.ollama_ec2
```

Or to destroy everything:

```bash
terraform destroy
```

