#!/bin/bash
# Cleanup script to remove old Lambda module resources from Terraform state

set -e

echo "🧹 Removing old Lambda module resources from Terraform state..."
echo ""

RESOURCES=(
  "module.cortexone_agent.aws_s3_bucket_server_side_encryption_configuration.vector_db"
  "module.cortexone_agent.aws_apigatewayv2_api.api"
  "module.cortexone_agent.aws_apigatewayv2_route.health"
  "module.cortexone_agent.aws_iam_role_policy_attachment.lambda_basic"
  "module.cortexone_agent.aws_s3_bucket_public_access_block.vector_db"
  "module.cortexone_agent.aws_lambda_permission.api_gateway"
  "module.cortexone_agent.aws_apigatewayv2_route.document_types"
  "module.cortexone_agent.aws_apigatewayv2_stage.default"
  "module.cortexone_agent.aws_cloudwatch_log_group.api_gateway_logs"
  "module.cortexone_agent.aws_lambda_function.chatbot"
  "module.cortexone_agent.aws_iam_role.lambda_role"
  "module.cortexone_agent.aws_iam_role_policy.lambda_additional"
  "module.cortexone_agent.aws_apigatewayv2_route.chat"
  "module.cortexone_agent.aws_s3_bucket.vector_db"
  "module.cortexone_agent.aws_apigatewayv2_integration.lambda_integration"
  "module.cortexone_agent.aws_s3_bucket_versioning.vector_db"
  "module.cortexone_agent.aws_cloudwatch_log_group.lambda_logs"
  "module.cortexone_agent.aws_apigatewayv2_route.upload"
)

SUCCESS=0
FAILED=0

for resource in "${RESOURCES[@]}"; do
  if terraform state rm "$resource" 2>/dev/null; then
    echo "✅ Removed: $resource"
    ((SUCCESS++))
  else
    echo "⏭️  Skipped: $resource (not in state)"
    ((FAILED++))
  fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Cleanup complete!"
echo "   Removed: $SUCCESS resources"
echo "   Skipped: $FAILED resources"
echo ""
echo "You can now run: terraform plan"
