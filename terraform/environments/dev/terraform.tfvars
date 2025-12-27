# Development Environment Variables

aws_region = "us-east-1"

# Container Image Configuration (REQUIRED)
# Build and push container image first: ./scripts/build_and_push_container_ecs.sh
container_image_uri = "340752807059.dkr.ecr.us-east-1.amazonaws.com/cortexone-agent:latest"

# Frontend Configuration
frontend_s3_bucket_name = "cortexone-agent-frontend-dev-340752807059"
# Vector DB S3 Bucket Configuration
vector_db_s3_bucket_name = "cortexone-agent-vector-db-dev-340752807059"
