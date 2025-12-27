output "api_gateway_url" {
  description = "API Gateway endpoint URL"
  value       = module.cortexone_agent.api_gateway_url
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = module.cortexone_agent.lambda_function_name
}

output "lambda_function_arn" {
  description = "Lambda function ARN"
  value       = module.cortexone_agent.lambda_function_arn
}

# S3 bucket removed - using container images only

output "api_docs_url" {
  description = "API documentation URL"
  value       = "${module.cortexone_agent.api_gateway_url}/docs"
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group name"
  value       = module.cortexone_agent.cloudwatch_log_group
}

