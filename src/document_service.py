"""
Document Service - Main business logic for document processing
"""
import os
import uuid
from pathlib import Path
from typing import Dict, List
from .pdf_processor import PDFProcessor
from .vector_db import VectorDBManager
from .config import UPLOAD_DIR, DOCUMENT_TYPES, CHUNK_SIZE, CHUNK_OVERLAP

class DocumentService:
    def __init__(self):
        """Initialize document service"""
        self.pdf_processor = PDFProcessor(chunk_size=CHUNK_SIZE, chunk_overlap=CHUNK_OVERLAP)
        self.vector_db = VectorDBManager()
        os.makedirs(UPLOAD_DIR, exist_ok=True)
    
    def validate_document_type(self, document_type: str) -> bool:
        """Validate if document type is allowed"""
        return document_type in DOCUMENT_TYPES
    
    def upload_and_process(self, file_path: str, document_type: str, original_filename: str) -> Dict:
        """
        Upload and process a PDF document
        
        Args:
            file_path: Path to uploaded file
            document_type: Type of document (HR, Legal, Architecture)
            original_filename: Original filename
        
        Returns:
            Dictionary with processing results
        """
        if not self.validate_document_type(document_type):
            raise ValueError(f"Invalid document type. Must be one of: {', '.join(DOCUMENT_TYPES)}")
        
        # Generate unique document ID
        document_id = str(uuid.uuid4())
        document_name = f"{document_type}_{document_id}"
        
        try:
            # Process PDF
            processed_data = self.pdf_processor.process_pdf(
                pdf_path=file_path,
                document_type=document_type,
                document_name=document_name
            )
            
            # Store in vector database
            self.vector_db.add_documents(
                document_type=document_type,
                texts=processed_data["chunks"],
                metadatas=processed_data["metadatas"],
                ids=processed_data["ids"]
            )
            
            return {
                "success": True,
                "document_id": document_id,
                "document_name": document_name,
                "document_type": document_type,
                "chunks_created": processed_data["total_chunks"],
                "original_filename": original_filename
            }
        except Exception as e:
            return {
                "success": False,
                "error": str(e)
            }
    
    def get_document_types(self) -> List[str]:
        """Get list of available document types"""
        return DOCUMENT_TYPES
    
    def get_documents_summary(self, document_type: str = None) -> Dict:
        """Get summary of documents in the database"""
        if document_type:
            if not self.validate_document_type(document_type):
                return {"error": "Invalid document type"}
            collections = {document_type: self.vector_db.get_collection(document_type)}
        else:
            collections = self.vector_db.collections
        
        summary = {}
        for doc_type, collection in collections.items():
            all_docs = collection.get()
            unique_sources = set()
            if all_docs.get('metadatas'):
                for metadata in all_docs['metadatas']:
                    source = metadata.get('source', 'Unknown')
                    unique_sources.add(source)
            
            summary[doc_type] = {
                "total_chunks": len(all_docs.get('ids', [])),
                "unique_documents": len(unique_sources),
                "sources": list(unique_sources)
            }
        
        return summary

