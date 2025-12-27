#!/bin/bash
# Script to initialize git repository and prepare for GitHub push

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$PROJECT_ROOT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔧 SETTING UP GIT REPOSITORY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check if already a git repo
if [ -d .git ]; then
    echo "⚠️  Already a git repository"
    exit 0
fi

# Create .gitignore if it doesn't exist
if [ ! -f .gitignore ]; then
    echo "Creating .gitignore..."
    cat > .gitignore << 'GITIGNORE'
# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
env/
venv/
ENV/
*.egg-info/
dist/
build/

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# Environment variables
.env
.env.local

# OS
.DS_Store
Thumbs.db

# ChromaDB
chroma_db/
*.db
*.sqlite

# Uploads
uploads/
/tmp/

# Logs
*.log
logs/

# Terraform
.terraform/
*.tfstate
*.tfstate.*
.terraform.lock.hcl
terraform.tfvars.backup

# Node
node_modules/
npm-debug.log
yarn-error.log
frontend/dist/

# AWS
*.pem
.aws/

# Lambda package (if exists separately)
lambda_package/

# Testing
.pytest_cache/
.coverage
htmlcov/

# Jupyter
.ipynb_checkpoints/
GITIGNORE
    echo "✅ Created .gitignore"
else
    echo "✅ .gitignore already exists"
fi

# Initialize git repository
echo ""
echo "Initializing git repository..."
git init

echo ""
echo "✅ Git repository initialized!"
echo ""
echo "Next steps:"
echo "1. Add files: git add ."
echo "2. Commit: git commit -m 'Initial commit - CortexOne Agent'"
echo "3. Create repository on GitHub: https://github.com/new"
echo "4. Add remote: git remote add origin https://github.com/Trivine/CortexOne.git"
echo "5. Push: git push -u origin main"
echo ""

