# Deployment Monitoring Guide

This guide explains how to monitor and check the progress of your Terraform deployment.

## Where to Check Deployment Status

### 1. Terminal Output (Primary Source)

The deployment script (`scripts/deploy_to_aws_env.sh`) outputs progress in real-time. Watch the terminal where you ran:

```bash
./scripts/deploy_to_aws_env.sh dev
```

**What to look for:**
- ✅ Build progress messages
- ⚠️  Warnings or prompts
- ❌ Error messages
- 📊 Terraform plan output
- 🔄 "Applying..." messages

### 2. Lambda Package Build Status

**Location:** `lambda_package/` (project root)

**Check build progress:**
```bash
# Check if package directory exists
ls -la lambda_package/

# Check package size (builds can be 500MB+)
du -sh lambda_package/

# Count files
find lambda_package -type f | wc -l

# Monitor build in real-time
watch -n 2 'du -sh lambda_package/'
```

**Expected timeline:**
- Dependency installation: 5-10 minutes
- Package creation: 1-2 minutes
- Total: ~10-15 minutes

### 3. Terraform Working Directory

**Location:** `terraform/environments/dev/` or `terraform/environments/prod/`

**Check Terraform status:**
```bash
cd terraform/environments/dev/

# Check if initialized
ls -la .terraform/

# View current state (if deployed)
terraform show

# Plan changes
terraform plan

# View outputs (if deployed)
terraform output
```

**Key files to check:**
- `.terraform.lock.hcl` - Provider lock file (created after `terraform init`)
- `terraform.tfstate` - Current state (created after `terraform apply`)
- `.terraform/` - Provider plugins directory

### 4. Build Script Logs

**Location:** Terminal output from `build_lambda_package.sh`

**What to monitor:**
- Dependency installation progress
- Package copying messages
- Error messages (if any)

**Common issues:**
- Missing dependencies → Check `requirements.txt`
- Permission errors → Check file permissions
- Disk space → Lambda package can be large (500MB+)

## Deployment Stages

### Stage 1: Lambda Package Build
**Status indicators:**
- `lambda_venv/` directory created
- `lambda_package/` directory exists
- Files being copied to `lambda_package/`

**Completion:** Package directory contains all dependencies

### Stage 2: Terraform Initialization
**Status indicators:**
- `terraform/environments/{env}/.terraform/` directory created
- Provider plugins downloaded

**Check:**
```bash
cd terraform/environments/dev/
terraform init
```

### Stage 3: Terraform Plan
**Status indicators:**
- Terraform shows plan output
- Lists resources to be created

**Review carefully before applying!**

### Stage 4: Terraform Apply
**Status indicators:**
- Resources being created
- Progress messages for each resource
- "Apply complete!" message

### Stage 5: Output Display
**Status indicators:**
- API Gateway URL displayed
- Lambda function name shown
- S3 bucket name shown

## Monitoring Commands

### Real-time Monitoring

```bash
# Watch Lambda package size
watch -n 2 'du -sh lambda_package/ 2>/dev/null || echo "Building..."'

# Monitor Terraform state changes
watch -n 5 'cd terraform/environments/dev/ && terraform show 2>/dev/null || echo "Not deployed"'

# Check process status
ps aux | grep -E "terraform|python|pip" | grep -v grep
```

### Check Build Completion

```bash
# Check if Lambda package is complete
if [ -d "lambda_package" ] && [ "$(ls -A lambda_package)" ]; then
    echo "✅ Lambda package built"
    du -sh lambda_package/
else
    echo "⏳ Lambda package still building..."
fi

# Check if Terraform is initialized
if [ -d "terraform/environments/dev/.terraform" ]; then
    echo "✅ Terraform initialized"
else
    echo "⏳ Terraform not initialized"
fi

# Check if deployment is complete
if [ -f "terraform/environments/dev/terraform.tfstate" ]; then
    echo "✅ Deployment complete (state file exists)"
    cd terraform/environments/dev/
    terraform output
else
    echo "⏳ Not yet deployed"
fi
```

## Troubleshooting

### Build Stuck or Slow

1. **Check disk space:**
   ```bash
   df -h .
   ```

2. **Check memory usage:**
   ```bash
   top -l 1 | head -10
   ```

3. **Kill stuck processes:**
   ```bash
   pkill -f "pip install"
   pkill -f "terraform"
   ```

### Terraform Errors

1. **Check Terraform logs:**
   ```bash
   cd terraform/environments/dev/
   terraform plan -detailed-exitcode
   ```

2. **Verify AWS credentials:**
   ```bash
   aws sts get-caller-identity
   ```

3. **Check Terraform version:**
   ```bash
   terraform version
   ```

### Package Build Errors

1. **Check Python version:**
   ```bash
   python3 --version
   ```

2. **Check virtual environment:**
   ```bash
   source lambda_venv/bin/activate
   pip list
   ```

3. **Rebuild from scratch:**
   ```bash
   rm -rf lambda_package lambda_venv
   ./scripts/build_lambda_package.sh
   ```

## Quick Status Check Script

Save this as `check_deployment_status.sh`:

```bash
#!/bin/bash
cd "$(dirname "$0")"

echo "📊 Deployment Status Check"
echo "=========================="
echo ""

# Lambda package
if [ -d "lambda_package" ] && [ "$(ls -A lambda_package)" ]; then
    SIZE=$(du -sh lambda_package | cut -f1)
    echo "✅ Lambda Package: Built ($SIZE)"
else
    echo "⏳ Lambda Package: Building..."
fi

# Terraform init
if [ -d "terraform/environments/dev/.terraform" ]; then
    echo "✅ Terraform: Initialized"
else
    echo "⏳ Terraform: Not initialized"
fi

# Terraform state
if [ -f "terraform/environments/dev/terraform.tfstate" ]; then
    echo "✅ Deployment: Complete"
    echo ""
    echo "📋 Outputs:"
    cd terraform/environments/dev/
    terraform output 2>/dev/null || echo "  (No outputs available)"
else
    echo "⏳ Deployment: Not deployed"
fi
```

Run it:
```bash
chmod +x check_deployment_status.sh
./check_deployment_status.sh
```

