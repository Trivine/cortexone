#!/bin/bash
cd "$(dirname "$0")"

echo "📊 Deployment Status Check"
echo "=========================="
echo ""

# Lambda package
if [ -d "lambda_package" ] && [ "$(ls -A lambda_package 2>/dev/null)" ]; then
    SIZE=$(du -sh lambda_package 2>/dev/null | cut -f1)
    FILE_COUNT=$(find lambda_package -type f 2>/dev/null | wc -l | tr -d ' ')
    echo "✅ Lambda Package: Built"
    echo "   Size: $SIZE"
    echo "   Files: $FILE_COUNT"
else
    echo "⏳ Lambda Package: Building or not started..."
fi

echo ""

# Terraform init
if [ -d "terraform/environments/dev/.terraform" ]; then
    echo "✅ Terraform: Initialized"
else
    echo "⏳ Terraform: Not initialized yet"
fi

# Terraform state
if [ -f "terraform/environments/dev/terraform.tfstate" ] || [ -f "terraform/environments/dev/.terraform/terraform.tfstate" ]; then
    echo "✅ Deployment: Complete"
    echo ""
    echo "📋 Getting outputs..."
    cd terraform/environments/dev/ 2>/dev/null
    terraform output 2>/dev/null || echo "  (Run 'terraform output' manually)"
else
    echo "⏳ Deployment: Not deployed yet"
fi

echo ""
echo "💡 Tip: Check the terminal where you ran './scripts/deploy_to_aws_env.sh dev' for detailed progress"
