#!/bin/bash
# Script to destroy Ollama EC2 instance and related resources

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗑️  DESTROYING OLLAMA EC2 INSTANCE - $ENVIRONMENT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

cd "$TERRAFORM_DIR"

# Check if Ollama EC2 module exists in state
if terraform state list 2>/dev/null | grep -q "module.ollama_ec2"; then
    echo "⚠️  Ollama EC2 resources found in Terraform state"
    echo ""
    echo "The following resources will be destroyed:"
    terraform state list | grep "module.ollama_ec2" || true
    echo ""
    read -p "Are you sure you want to destroy Ollama EC2 instance? (yes/no): " confirm
    
    if [ "$confirm" != "yes" ]; then
        echo "Cancelled."
        exit 0
    fi
    
    echo ""
    echo "🗑️  Destroying Ollama EC2 resources..."
    terraform destroy -target=module.ollama_ec2
    
    echo ""
    echo "✅ Ollama EC2 resources destroyed"
else
    echo "✅ No Ollama EC2 resources found in Terraform state"
    echo ""
    echo "Checking for existing EC2 instances by tag..."
    
    # Check for EC2 instances with the Ollama tag
    INSTANCE_IDS=$(aws ec2 describe-instances \
        --region us-east-1 \
        --filters "Name=tag:Name,Values=cortexone-agent-${ENVIRONMENT}-ollama" \
        --query 'Reservations[*].Instances[*].InstanceId' \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$INSTANCE_IDS" ] && [ "$INSTANCE_IDS" != "None" ]; then
        echo "⚠️  Found EC2 instances with Ollama tag (not in Terraform state):"
        echo "$INSTANCE_IDS"
        echo ""
        read -p "Do you want to terminate these instances? (yes/no): " confirm
        
        if [ "$confirm" == "yes" ]; then
            for INSTANCE_ID in $INSTANCE_IDS; do
                echo "Terminating instance: $INSTANCE_ID"
                aws ec2 terminate-instances --instance-ids "$INSTANCE_ID" --region us-east-1 > /dev/null
            done
            echo "✅ Instances termination initiated"
        else
            echo "Cancelled."
        fi
    else
        echo "✅ No Ollama EC2 instances found"
    fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ DESTRUCTION COMPLETE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Next steps:"
echo "  1. Update ECS task definition to remove OLLAMA_BASE_URL (if still present)"
echo "  2. Redeploy ECS service to apply changes"
echo "  3. Test the application (should work with document search only)"
echo ""

cd "$PROJECT_ROOT"

