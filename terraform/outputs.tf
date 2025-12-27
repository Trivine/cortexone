output "api_endpoint" {
  description = "API Gateway endpoint URL"
  value       = "${aws_apigatewayv2_stage.default.invoke_url}"
  depends_on  = [aws_apigatewayv2_stage.default]
}

output "api_endpoint_chat" {
  description = "Chat endpoint URL"
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/api/chat"
}

output "api_endpoint_health" {
  description = "Health check endpoint URL"
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/api/health"
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = aws_lambda_function.chatbot.function_name
}

output "lambda_function_arn" {
  description = "Lambda function ARN"
  value       = aws_lambda_function.chatbot.arn
}

output "s3_bucket_name" {
  description = "S3 bucket name for Lambda packages"
  value       = aws_s3_bucket.lambda_bucket.id
}

