# CortexOne Agent - Project Structure

## Directory Organization

```
CortexOne/
├── api/                          # FastAPI backend application
│   ├── main.py                  # FastAPI app entry point
│   ├── __init__.py
│   ├── chroma_db/               # Vector database storage
│   └── uploads/                 # Temporary file uploads
│
├── src/                         # Python source code
│   ├── __init__.py
│   ├── config.py                # Configuration settings
│   ├── chat_engine.py           # Chat agent implementation
│   ├── reasoning_agent.py       # Reasoning agent implementation
│   ├── multi_agent_coordinator.py  # Multi-agent coordinator
│   ├── vector_db.py             # Vector database manager
│   ├── pdf_processor.py         # PDF processing and chunking
│   ├── document_service.py      # Document service layer
│   ├── lambda_handler.py        # AWS Lambda handler
│   └── legacy/                  # Legacy/alternative implementations
│       └── app.py               # Streamlit app (alternative UI)
│
├── frontend/                    # Angular frontend application
│   ├── src/
│   │   ├── app/
│   │   │   ├── components/      # Angular components
│   │   │   ├── models/          # TypeScript models
│   │   │   └── services/        # API services
│   │   └── ...
│   ├── package.json
│   └── angular.json
│
├── terraform/                   # Infrastructure as Code
│   ├── main.tf                  # Main Terraform configuration
│   ├── variables.tf             # Terraform variables
│   ├── outputs.tf               # Terraform outputs
│   ├── terraform.tfvars.example # Example configuration
│   └── README.md                # Terraform deployment guide
│
├── scripts/                     # Deployment and utility scripts
│   ├── build_lambda_package.sh  # Build Lambda deployment package
│   ├── deploy_to_aws.sh         # Deploy to AWS
│   ├── get_aws_details.sh       # Get AWS account details
│   ├── start_backend.sh         # Start backend server
│   ├── start_frontend.sh        # Start frontend server
│   └── run.sh                   # Quick start script
│
├── docs/                        # Documentation
│   ├── README.md                # Main project documentation
│   ├── DEPLOYMENT.md            # Deployment guide
│   ├── AWS_DEPLOYMENT_GUIDE.md  # AWS deployment guide
│   ├── architecture-diagram.md  # Architecture diagrams
│   └── README.md                # Docs README
│
├── requirements.txt             # Python dependencies
├── .gitignore                   # Git ignore rules
├── .env.example                 # Environment variables template
└── PROJECT_STRUCTURE.md         # This file
```

## Module Organization

### Source Code (`src/`)

All Python source code is organized in the `src/` package:

- **Core Modules**:
  - `config.py` - Configuration and settings
  - `vector_db.py` - Vector database operations
  - `pdf_processor.py` - PDF text extraction and chunking
  - `document_service.py` - Document management service

- **Agent Modules**:
  - `chat_engine.py` - Chat agent (generates answers)
  - `reasoning_agent.py` - Reasoning agent (analyzes responses)
  - `multi_agent_coordinator.py` - Coordinates multi-agent workflow

- **Infrastructure**:
  - `lambda_handler.py` - AWS Lambda handler

### API (`api/`)

FastAPI application:
- `main.py` - API routes and endpoints
- Imports from `src/` package

### Frontend (`frontend/`)

Angular application:
- Components, services, models
- Communicates with API backend

### Infrastructure (`terraform/`)

Terraform configurations for AWS deployment:
- Lambda function
- API Gateway
- S3 buckets
- IAM roles

### Scripts (`scripts/`)

Utility and deployment scripts:
- Build and deployment scripts
- Server startup scripts

### Documentation (`docs/`)

All project documentation:
- README files
- Deployment guides
- Architecture diagrams

## Import Paths

### From API (`api/main.py`)

```python
from src.document_service import DocumentService
from src.chat_engine import ChatEngine
from src.multi_agent_coordinator import MultiAgentCoordinator
from src.config import DOCUMENT_TYPES, MAX_FILE_SIZE
```

### Within src Package

All imports use relative imports:

```python
from .config import CONFIG_VAR
from .vector_db import VectorDBManager
from .pdf_processor import PDFProcessor
```

## Key Files

- **Backend Entry Point**: `api/main.py`
- **Lambda Entry Point**: `src/lambda_handler.py`
- **Configuration**: `src/config.py`
- **Frontend Entry Point**: `frontend/src/main.ts`
- **Deployment**: `terraform/main.tf`
- **Documentation**: `docs/README.md`

