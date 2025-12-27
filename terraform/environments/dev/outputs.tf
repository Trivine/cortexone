output "api_url" {
  description = "API endpoint URL (ALB)"
  value       = module.cortexone_agent.api_url
  depends_on  = [module.cortexone_agent]
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = module.cortexone_agent.alb_dns_name
  depends_on  = [module.cortexone_agent]
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.cortexone_agent.ecs_cluster_name
  depends_on  = [module.cortexone_agent]
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = module.cortexone_agent.ecs_service_name
  depends_on  = [module.cortexone_agent]
}

output "api_docs_url" {
  description = "API documentation URL"
  value       = "${module.cortexone_agent.api_url}/docs"
}

output "vector_db_s3_bucket" {
  description = "S3 bucket name for vector database storage"
  value       = aws_s3_bucket.vector_db.id
}

output "frontend_url" {
  description = "Frontend CloudFront URL"
  value       = module.frontend.cloudfront_url
  depends_on  = [module.frontend]
}

output "frontend_cloudfront_domain" {
  description = "CloudFront distribution domain name"
  value       = module.frontend.cloudfront_domain_name
  depends_on  = [module.frontend]
}

output "frontend_cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = module.frontend.cloudfront_distribution_id
  depends_on  = [module.frontend]
}

output "frontend_s3_bucket" {
  description = "S3 bucket name for frontend hosting"
  value       = module.frontend.s3_bucket_name
  depends_on  = [module.frontend]
}


output "api_gateway_url" {
  description = "API Gateway endpoint URL"
  value       = module.api_gateway.api_gateway_stage_invoke_url
  depends_on  = [module.api_gateway]
}

output "api_gateway_endpoint" {
  description = "API Gateway base endpoint URL"
  value       = module.api_gateway.api_gateway_url
  depends_on  = [module.api_gateway]
}

