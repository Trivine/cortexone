# Cost Management Scripts

This directory contains scripts to help manage AWS costs by stopping and starting services when not in use.

## Scripts

### `stopapp.sh` - Stop Services
Stops all compute services to save costs:
- **ECS Service**: Scales to 0 tasks
- **Ollama EC2 Instance**: Stops (instance remains, can be restarted)

**Usage:**
```bash
./scripts/stopapp.sh [environment]
# Default: dev

# Example:
./scripts/stopapp.sh dev
```

**What Stays Running:**
- ALB (Application Load Balancer) - minimal charges when idle
- API Gateway - minimal charges when idle
- CloudFront - only charges for data transfer
- S3 buckets - storage charges only

**Cost Savings:**
- ~$0.12/hour (~$87/month) when services are stopped

### `startapp.sh` - Start Services
Starts all compute services:
- **Ollama EC2 Instance**: Starts and waits for it to be running
- **ECS Task Definition**: Updates with Ollama endpoint (if IP changed)
- **ECS Service**: Scales to 1 task

**Usage:**
```bash
./scripts/startapp.sh [environment]
# Default: dev

# Example:
./scripts/startapp.sh dev
```

**Startup Time:**
- EC2 instance: ~30-60 seconds
- Ollama service: ~2-3 minutes (if model is cached)
- Model download: 5-10 minutes (first time or if cache cleared)
- ECS task: ~2-3 minutes to be healthy

**Verification:**
```bash
# Check if services are ready
./scripts/check_services_status.sh dev

# Test API
curl https://drvs1annqb.execute-api.us-east-1.amazonaws.com/dev/api/health
```

## Cost Breakdown

### Running Costs (per hour)
- **ECS Fargate** (1 task, 1 vCPU, 2GB): ~$0.04/hour
- **EC2 t3.large** (2 vCPU, 8GB): ~$0.08/hour
- **ALB**: ~$0.0225/hour + $0.008/GB data transfer
- **API Gateway**: $0.000001/request + data transfer
- **CloudFront**: $0.085/GB data transfer (first 10TB)
- **S3**: ~$0.023/GB/month storage
- **Total Running**: ~$0.14/hour (~$100/month if running 24/7)

### Stopped Costs (per hour)
- **ECS**: $0 (scaled to 0)
- **EC2**: $0 (stopped, no compute charges)
- **ALB**: ~$0.0225/hour (still exists, minimal charges)
- **API Gateway**: Minimal (only if requests come in)
- **CloudFront**: Data transfer only
- **S3**: ~$0.023/GB/month storage (continues)
- **Total Stopped**: ~$0.02/hour (~$15/month)

### Monthly Estimates

**Running 24/7:**
- Compute: ~$87/month
- Other services: ~$13/month
- **Total: ~$100/month**

**Stopped (only storage):**
- Storage and idle resources: ~$15/month
- **Total: ~$15/month**

**Running 8 hours/day (business hours):**
- Compute: ~$29/month
- Other services: ~$13/month
- **Total: ~$42/month**

## Best Practices

1. **Stop services at end of day**:
   ```bash
   ./scripts/stopapp.sh dev
   ```

2. **Start services in the morning**:
   ```bash
   ./scripts/startapp.sh dev
   ```

3. **Use for development environments**:
   - Stop when not actively developing
   - Start when needed
   - Save ~$70/month by stopping overnight/weekends

4. **Production considerations**:
   - Consider using scheduled scaling (AWS Auto Scaling)
   - Use smaller instance types for dev/staging
   - Consider Spot Instances for non-critical workloads

## Automation

### Scheduled Stop/Start (Optional)

You can use AWS EventBridge (formerly CloudWatch Events) to schedule stop/start:

```bash
# Create EventBridge rule to stop at 6 PM daily
aws events put-rule \
  --name stop-cortexone-dev-daily \
  --schedule-expression "cron(0 18 * * ? *)" \
  --state ENABLED

# Create EventBridge rule to start at 8 AM daily
aws events put-rule \
  --name start-cortexone-dev-daily \
  --schedule-expression "cron(0 8 * * ? *)" \
  --state ENABLED

# Create Lambda functions to invoke stopapp.sh/startapp.sh
# (Would need to wrap scripts in Lambda or use Systems Manager Run Command)
```

Or use a simple cron job on your local machine:

```bash
# Add to crontab (crontab -e)
0 18 * * * cd /path/to/CortexOne && ./scripts/stopapp.sh dev    # Stop at 6 PM
0 8 * * * cd /path/to/CortexOne && ./scripts/startapp.sh dev    # Start at 8 AM
```

## Troubleshooting

### Services won't start
- Check AWS credentials: `aws sts get-caller-identity`
- Verify instance exists: `aws ec2 describe-instances --filters "Name=tag:Name,Values=cortexone-agent-dev-ollama"`
- Check IAM permissions

### EC2 instance not found
- Instance may have been terminated
- Recreate: `cd terraform/environments/dev && terraform apply -target=module.ollama_ec2`

### ECS service won't scale
- Check service status: `aws ecs describe-services --cluster cortexone-agent-dev-cluster --services cortexone-agent-dev-service`
- Check task definition: `aws ecs describe-task-definition --task-definition cortexone-agent-dev`

