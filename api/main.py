"""
FastAPI Backend for CortexOne Agent
"""
from fastapi import FastAPI, UploadFile, File, HTTPException, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from typing import List, Optional, Dict
import os
import sys
import tempfile
import shutil
from pathlib import Path

# Add parent directory to path to import modules
parent_dir = Path(__file__).parent.parent
sys.path.insert(0, str(parent_dir))
sys.path.insert(0, str(parent_dir / "src"))

from src.document_service import DocumentService
from src.chat_engine import ChatEngine
from src.multi_agent_coordinator import MultiAgentCoordinator
from src.config import DOCUMENT_TYPES, MAX_FILE_SIZE, MAX_SEARCH_RESULTS

app = FastAPI(title="CortexOne Agent API", version="1.0.0")

# CORS middleware for Angular frontend
# Allow origins from environment variable or default to localhost
# Note: When allow_credentials=True, cannot use ["*"], must specify exact origins
cors_origins_str = os.getenv("CORS_ORIGINS", "http://localhost:4200")
cors_origins = [origin.strip() for origin in cors_origins_str.split(",") if origin.strip()]
# If "*" is specified, remove credentials requirement (can't use both)
allow_creds = "*" not in cors_origins_str
app.add_middleware(
    CORSMiddleware,
    allow_origins=cors_origins if not allow_creds else ["*"],
    allow_credentials=allow_creds,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize services
document_service = DocumentService()
chat_engine = ChatEngine()
multi_agent_coordinator = MultiAgentCoordinator()

# Pydantic models for request/response
class ChatRequest(BaseModel):
    question: str
    document_type: str
    n_results: int = 5  # Default can be overridden by config.MAX_SEARCH_RESULTS
    include_reasoning: bool = False  # Default False for faster responses (can enable if needed)

class ChatResponse(BaseModel):
    answer: str
    sources: List[str]
    context_used: str
    reasoning: Optional[Dict] = None  # Reasoning agent analysis
    confidence: Optional[str] = None  # Confidence level from reasoning agent

class UploadResponse(BaseModel):
    success: bool
    document_id: Optional[str] = None
    document_name: Optional[str] = None
    document_type: Optional[str] = None
    chunks_created: Optional[int] = None
    original_filename: Optional[str] = None
    error: Optional[str] = None

class DocumentSummary(BaseModel):
    total_chunks: int
    unique_documents: int
    sources: List[str]

@app.get("/")
async def root():
    """Root endpoint"""
    return {"message": "CortexOne Agent API", "status": "running"}

@app.get("/api/health")
async def health_check():
    """Health check endpoint"""
    return {"status": "healthy"}

@app.get("/api/document-types")
async def get_document_types():
    """Get available document types"""
    return {"document_types": DOCUMENT_TYPES}

@app.post("/api/upload", response_model=UploadResponse)
async def upload_document(
    file: UploadFile = File(...),
    document_type: str = Form(...)
):
    """Upload and process a PDF document"""
    tmp_path = None
    try:
        # Validate file type
        if not file.filename or not file.filename.endswith('.pdf'):
            raise HTTPException(status_code=400, detail="Only PDF files are allowed")
        
        # Validate document type
        if document_type not in DOCUMENT_TYPES:
            raise HTTPException(
                status_code=400, 
                detail=f"Invalid document type. Must be one of: {', '.join(DOCUMENT_TYPES)}"
            )
        
        # Read file content to check size and save
        file_content = await file.read()
        file_size = len(file_content)
        
        # Validate file size
        if file_size > MAX_FILE_SIZE:
            raise HTTPException(
                status_code=413,
                detail=f"File size ({file_size / 1024 / 1024:.2f} MB) exceeds maximum allowed size ({MAX_FILE_SIZE / 1024 / 1024} MB)"
            )
        
        if file_size == 0:
            raise HTTPException(status_code=400, detail="File is empty")
        
        # Create temporary file
        with tempfile.NamedTemporaryFile(delete=False, suffix=".pdf") as tmp_file:
            tmp_file.write(file_content)
            tmp_path = tmp_file.name
        
        # Process document
        result = document_service.upload_and_process(
            file_path=tmp_path,
            document_type=document_type,
            original_filename=file.filename
        )
        
        return UploadResponse(**result)
    except HTTPException:
        raise
    except Exception as e:
        return UploadResponse(
            success=False,
            error=str(e)
        )
    finally:
        # Clean up temporary file
        if tmp_path and os.path.exists(tmp_path):
            try:
                os.unlink(tmp_path)
            except Exception:
                pass

@app.post("/api/chat", response_model=ChatResponse)
async def chat(request: ChatRequest):
    """Chat endpoint with RAG and optional multi-agent reasoning"""
    try:
        # Validate document type
        if request.document_type not in DOCUMENT_TYPES:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid document type. Must be one of: {', '.join(DOCUMENT_TYPES)}"
            )
        
        # Use optimized n_results if not specified
        n_results = request.n_results if request.n_results else MAX_SEARCH_RESULTS
        
        # Use multi-agent coordinator if reasoning is requested, otherwise use chat agent directly
        if request.include_reasoning:
            result = multi_agent_coordinator.process_query(
                question=request.question,
                document_type=request.document_type,
                n_results=n_results,
                include_reasoning=True
            )
            chat_response = result["chat_response"]
            reasoning = result.get("reasoning", {})
            
            return ChatResponse(
                answer=chat_response["answer"],
                sources=chat_response["sources"],
                context_used=chat_response.get("context_used", ""),
                reasoning=reasoning,
                confidence=reasoning.get("confidence") if reasoning else None
            )
        else:
            # Direct chat agent response (faster, no reasoning)
            response = chat_engine.chat(
                question=request.question,
                document_type=request.document_type,
                n_results=n_results
            )
            return ChatResponse(**response)
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/documents")
async def get_documents_summary(document_type: Optional[str] = None):
    """Get summary of documents in the database"""
    try:
        summary = document_service.get_documents_summary(document_type)
        return summary
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    # Increase timeout and limit for large file uploads
    uvicorn.run(
        app, 
        host="0.0.0.0", 
        port=8000,
        timeout_keep_alive=120,
        limit_concurrency=1000,
        limit_max_requests=10000
    )

