# Development Environment Deployment

This directory contains Terraform configurations for the **development** environment.

## Quick Start

1. **Build and push container image:**
   ```bash
   cd ../../..
   ./scripts/build_and_push_container.sh
   ```
   This will output the container image URI.

2. **Copy the example variables file:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

3. **Edit `terraform.tfvars` with your values:**
   ```bash
   # Update container_image_uri with the image URI from step 1
   # Update Ollama configuration if needed
   ```

4. **Initialize Terraform:**
   ```bash
   terraform init
   ```

5. **Plan deployment:**
   ```bash
   terraform plan
   ```

6. **Deploy:**
   ```bash
   terraform apply
   ```

## Configuration

- **Lambda Memory**: 1GB (1024 MB)
- **Lambda Timeout**: 5 minutes
- **Log Retention**: 1 day
- **CORS**: Allow all origins (*)
- **X-Ray Tracing**: Disabled
- **Concurrent Executions**: No limit

## Outputs

After deployment, view outputs:
```bash
terraform output
```

Key outputs:
- `api_gateway_url` - API endpoint URL
- `lambda_function_name` - Lambda function name

