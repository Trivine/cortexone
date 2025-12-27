# API Gateway module for ECS Fargate backend
# Creates HTTP API Gateway that proxies to ALB

resource "aws_apigatewayv2_api" "api" {
  name          = "${var.function_name}-api-gateway"
  protocol_type = "HTTP"
  description   = "API Gateway for CortexOne Agent (proxies to ALB)"

  cors_configuration {
    allow_origins      = var.cors_origins
    allow_methods      = ["GET", "POST", "OPTIONS"]
    allow_headers      = ["content-type", "x-amz-date", "authorization", "x-api-key"]
    allow_credentials  = false  # API Gateway CORS doesn't support credentials with wildcard origins
    max_age            = 300
  }

  tags = {
    Name        = "${var.function_name}-api-gateway"
    Environment = var.environment
  }
}

# Integration for proxy routes (/{proxy+})
# For HTTP_PROXY with {proxy+}, we need to include the proxy variable in the URI
resource "aws_apigatewayv2_integration" "alb_integration" {
  api_id           = aws_apigatewayv2_api.api.id
  integration_type = "HTTP_PROXY"
  integration_method = "ANY"
  integration_uri  = "http://${var.alb_dns_name}/{proxy}"
  connection_type  = "INTERNET"
}

resource "aws_apigatewayv2_route" "proxy" {
  api_id    = aws_apigatewayv2_api.api.id
  route_key = "ANY /{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.alb_integration.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.api.id
  name        = var.stage_name
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway_logs.arn
    format = jsonencode({
      httpMethod     = "$context.httpMethod"
      ip             = "$context.identity.sourceIp"
      protocol       = "$context.protocol"
      requestId      = "$context.requestId"
      requestTime    = "$context.requestTime"
      responseLength = "$context.responseLength"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
    })
  }

  depends_on = [
    aws_cloudwatch_log_group.api_gateway_logs
  ]

  tags = {
    Name        = "${var.function_name}-api-gateway-stage"
    Environment = var.environment
  }
}

resource "aws_cloudwatch_log_group" "api_gateway_logs" {
  name              = "/aws/apigateway/${var.function_name}"
  retention_in_days = var.log_retention_days

  tags = {
    Name        = "${var.function_name}-api-gateway-logs"
    Environment = var.environment
  }
}

