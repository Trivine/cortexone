#!/bin/bash
# Build script for AWS Lambda deployment package

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LAMBDA_PACKAGE_DIR="$PROJECT_ROOT/lambda_package"

echo "📦 Building Lambda deployment package..."

# Clean previous build
rm -rf "$LAMBDA_PACKAGE_DIR"
mkdir -p "$LAMBDA_PACKAGE_DIR"

# Create virtual environment for Lambda
echo "🔧 Creating Lambda virtual environment..."
cd "$PROJECT_ROOT"
python3 -m venv lambda_venv
source lambda_venv/bin/activate

# Install dependencies
echo "📥 Installing dependencies..."
pip install --upgrade pip
pip install -r requirements.txt -t "$LAMBDA_PACKAGE_DIR"

# Copy application code
echo "📋 Copying application code..."
# Copy src directory as a package
cp -r src "$LAMBDA_PACKAGE_DIR/"
# Copy api directory (for FastAPI app if needed)
cp -r api "$LAMBDA_PACKAGE_DIR/" 2>/dev/null || true
# Copy lambda_handler to root of package (Lambda entry point)
cp src/lambda_handler.py "$LAMBDA_PACKAGE_DIR/"
# Lambda handler already uses absolute imports (from src.*)
# No need to modify imports since handler is already configured correctly

# Note: For production, you may want to use Lambda Layers for ChromaDB and embeddings
# or use external services for vector storage and embeddings

echo "✅ Lambda package built successfully at: $LAMBDA_PACKAGE_DIR"
echo ""
echo "⚠️  Note: Lambda package size is large due to dependencies."
echo "   Consider using Lambda Layers for large packages like sentence-transformers."

deactivate

