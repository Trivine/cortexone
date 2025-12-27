output "api_gateway_url" {
  description = "API Gateway endpoint URL"
  value       = aws_apigatewayv2_stage.default.invoke_url
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = aws_lambda_function.chatbot.function_name
}

output "lambda_function_arn" {
  description = "Lambda function ARN"
  value       = aws_lambda_function.chatbot.arn
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "vector_db_s3_bucket" {
  description = "S3 bucket name for vector database storage"
  value       = aws_s3_bucket.vector_db.id
}

output "vector_db_s3_bucket_arn" {
  description = "S3 bucket ARN for vector database storage"
  value       = aws_s3_bucket.vector_db.arn
}
