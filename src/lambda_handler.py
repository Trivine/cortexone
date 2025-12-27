"""
AWS Lambda Handler for CortexOne Agent
"""
import json
import os
import sys
import base64
import tempfile
from typing import Dict, Any

# Lambda handler will be copied to package root
# Add package root to path for imports
package_root = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(package_root))

from src.multi_agent_coordinator import MultiAgentCoordinator
from src.document_service import DocumentService
from src.config import DOCUMENT_TYPES, MAX_FILE_SIZE

# Initialize services (these will be reused across Lambda invocations)
multi_agent_coordinator = None
document_service = None

def init_services():
    """Initialize services (called once per Lambda container)"""
    global multi_agent_coordinator, document_service
    if multi_agent_coordinator is None:
        multi_agent_coordinator = MultiAgentCoordinator()
    if document_service is None:
        document_service = DocumentService()

def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    AWS Lambda handler function
    
    Event structure:
    {
        "path": "/api/chat",
        "httpMethod": "POST",
        "body": "{...}",
        "queryStringParameters": {...}
    }
    """
    try:
        init_services()
        
        # Parse request
        path = event.get("path", "")
        http_method = event.get("httpMethod", "")
        body = event.get("body", "{}")
        
        # Parse body (could be string or dict)
        if isinstance(body, str):
            try:
                body = json.loads(body)
            except json.JSONDecodeError:
                body = {}
        
        query_params = event.get("queryStringParameters") or {}
        
        # Route to appropriate handler
        if path == "/api/chat" and http_method == "POST":
            return handle_chat(body)
        elif path == "/api/upload" and http_method == "POST":
            return handle_upload(event, body)
        elif path == "/api/document-types" and http_method == "GET":
            return handle_document_types()
        elif path == "/api/health" and http_method == "GET":
            return handle_health()
        else:
            return create_response(404, {"error": "Not Found"})
    
    except Exception as e:
        return create_response(500, {"error": str(e)})

def handle_chat(body: Dict) -> Dict[str, Any]:
    """Handle chat request"""
    try:
        question = body.get("question", "")
        document_type = body.get("document_type", "HR")
        n_results = body.get("n_results", 5)
        include_reasoning = body.get("include_reasoning", True)
        
        if not question:
            return create_response(400, {"error": "question is required"})
        
        if document_type not in DOCUMENT_TYPES:
            return create_response(400, {
                "error": f"Invalid document_type. Must be one of: {', '.join(DOCUMENT_TYPES)}"
            })
        
        # Process query through multi-agent system
        result = multi_agent_coordinator.process_query(
            question=question,
            document_type=document_type,
            n_results=n_results,
            include_reasoning=include_reasoning
        )
        
        chat_response = result["chat_response"]
        response_data = {
            "answer": chat_response["answer"],
            "sources": chat_response["sources"],
            "context_used": chat_response.get("context_used", "")
        }
        
        if result.get("reasoning"):
            response_data["reasoning"] = result["reasoning"]
            response_data["confidence"] = result["reasoning"].get("confidence")
        
        return create_response(200, response_data)
    
    except Exception as e:
        return create_response(500, {"error": str(e)})

def handle_upload(event: Dict, body: Dict) -> Dict[str, Any]:
    """Handle document upload request"""
    try:
        # API Gateway with multipart/form-data sends body as base64 encoded string
        # Check if body is base64 encoded
        body_str = event.get("body", "")
        is_base64 = event.get("isBase64Encoded", False)
        
        if is_base64:
            try:
                body_bytes = base64.b64decode(body_str)
                body_str = body_bytes.decode('utf-8')
            except Exception as e:
                return create_response(400, {"error": f"Failed to decode base64 body: {str(e)}"})
        
        # Parse multipart form data
        # For Lambda + API Gateway, we need to parse the multipart/form-data manually
        # or use a library. For simplicity, we'll expect JSON with base64 file content
        # In a production scenario, you might want to use a library like python-multipart
        
        # Alternative: Check if body contains file data as JSON
        if isinstance(body, dict):
            # If body is already parsed as JSON (for API Gateway proxy integration)
            file_content_b64 = body.get("file")
            document_type = body.get("document_type")
            filename = body.get("filename", "document.pdf")
            
            if not file_content_b64 or not document_type:
                return create_response(400, {
                    "error": "Missing required fields: file (base64) and document_type"
                })
            
            try:
                file_content = base64.b64decode(file_content_b64)
            except Exception as e:
                return create_response(400, {"error": f"Invalid base64 file content: {str(e)}"})
        else:
            # Try to parse as multipart/form-data from body string
            # This is a simplified parser - for production, use a proper library
            return create_response(400, {
                "error": "File upload in Lambda requires base64-encoded file in JSON body",
                "format": {
                    "file": "base64_encoded_pdf_content",
                    "document_type": "HR|Legal|Architecture",
                    "filename": "document.pdf"
                }
            })
        
        # Validate file size
        file_size = len(file_content)
        if file_size > MAX_FILE_SIZE:
            return create_response(413, {
                "error": f"File size ({file_size / 1024 / 1024:.2f} MB) exceeds maximum allowed size ({MAX_FILE_SIZE / 1024 / 1024} MB)"
            })
        
        if file_size == 0:
            return create_response(400, {"error": "File is empty"})
        
        # Validate document type
        if document_type not in DOCUMENT_TYPES:
            return create_response(400, {
                "error": f"Invalid document type. Must be one of: {', '.join(DOCUMENT_TYPES)}"
            })
        
        # Validate filename
        if not filename.lower().endswith('.pdf'):
            return create_response(400, {"error": "Only PDF files are allowed"})
        
        # Save to temporary file
        tmp_path = None
        try:
            with tempfile.NamedTemporaryFile(delete=False, suffix=".pdf") as tmp_file:
                tmp_file.write(file_content)
                tmp_path = tmp_file.name
            
            # Process document
            result = document_service.upload_and_process(
                file_path=tmp_path,
                document_type=document_type,
                original_filename=filename
            )
            
            return create_response(200 if result.get("success") else 500, result)
            
        finally:
            # Clean up temporary file
            if tmp_path and os.path.exists(tmp_path):
                try:
                    os.unlink(tmp_path)
                except Exception:
                    pass
    
    except Exception as e:
        import traceback
        error_details = str(e)
        traceback_str = traceback.format_exc()
        return create_response(500, {
            "error": error_details,
            "traceback": traceback_str if os.getenv("ENVIRONMENT") == "dev" else None
        })

def handle_document_types() -> Dict[str, Any]:
    """Handle document types request"""
    return create_response(200, {"document_types": DOCUMENT_TYPES})

def handle_health() -> Dict[str, Any]:
    """Handle health check"""
    return create_response(200, {"status": "healthy"})

def create_response(status_code: int, body: Dict) -> Dict[str, Any]:
    """Create API Gateway compatible response"""
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "GET,POST,OPTIONS"
        },
        "body": json.dumps(body)
    }

