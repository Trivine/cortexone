"""
PDF Processing and Text Extraction
"""
import PyPDF2
from typing import List, Dict
import os
from pathlib import Path
try:
    from langchain_text_splitters import RecursiveCharacterTextSplitter
    USE_LANGCHAIN_SPLITTER = True
except ImportError:
    USE_LANGCHAIN_SPLITTER = False
    print("Warning: langchain_text_splitters not available, using basic chunking")

class PDFProcessor:
    def __init__(self, chunk_size: int = 1000, chunk_overlap: int = 200):
        """
        Initialize PDF processor
        
        Args:
            chunk_size: Size of text chunks for embedding (in characters)
            chunk_overlap: Overlap between chunks for context preservation
        """
        self.chunk_size = chunk_size
        self.chunk_overlap = chunk_overlap
        
        # Initialize LangChain text splitter if available
        if USE_LANGCHAIN_SPLITTER:
            self.text_splitter = RecursiveCharacterTextSplitter(
                chunk_size=chunk_size,
                chunk_overlap=chunk_overlap,
                length_function=len,
                separators=["\n\n", "\n", ". ", " ", ""]
            )
    
    def extract_text_from_pdf(self, pdf_path: str) -> str:
        """Extract all text from a PDF file"""
        try:
            with open(pdf_path, 'rb') as file:
                pdf_reader = PyPDF2.PdfReader(file)
                text = ""
                for page_num, page in enumerate(pdf_reader.pages):
                    text += f"\n--- Page {page_num + 1} ---\n"
                    text += page.extract_text()
                return text
        except Exception as e:
            raise Exception(f"Error extracting text from PDF: {str(e)}")
    
    def chunk_text(self, text: str) -> List[str]:
        """Split text into chunks for embedding"""
        if USE_LANGCHAIN_SPLITTER:
            # Use LangChain's RecursiveCharacterTextSplitter for better chunking
            # This splits on paragraphs, sentences, and words intelligently
            chunks = self.text_splitter.split_text(text)
            # Filter out empty chunks
            return [chunk.strip() for chunk in chunks if chunk.strip()]
        else:
            # Fallback to basic chunking by character count with sentence boundary detection
            chunks = []
            start = 0
            text_length = len(text)
            
            while start < text_length:
                end = min(start + self.chunk_size, text_length)
                chunk = text[start:end]
                
                # Try to break at sentence boundary if not at the end
                if end < text_length:
                    # Look for sentence endings near the chunk boundary
                    for i in range(max(0, end - 100), end):
                        if text[i] in '.!?\n':
                            chunk = text[start:i+1]
                            end = i + 1
                            break
                
                chunks.append(chunk.strip())
                start = end - self.chunk_overlap
                
                # Prevent infinite loop
                if start >= text_length:
                    break
            
            return [chunk for chunk in chunks if chunk]  # Remove empty chunks
    
    def process_pdf(self, pdf_path: str, document_type: str, document_name: str) -> Dict:
        """
        Process a PDF file and return chunks with metadata
        
        Returns:
            Dictionary with 'chunks', 'metadatas', and 'ids'
        """
        print(f"Processing PDF: {os.path.basename(pdf_path)}")
        
        # Extract text
        print("Extracting text from PDF...")
        text = self.extract_text_from_pdf(pdf_path)
        
        if not text.strip():
            raise Exception("No text could be extracted from the PDF")
        
        print(f"Extracted {len(text)} characters from PDF")
        
        # Chunk the text
        print(f"Chunking text (chunk_size={self.chunk_size}, overlap={self.chunk_overlap})...")
        chunks = self.chunk_text(text)
        
        if not chunks:
            raise Exception("No chunks could be created from the extracted text")
        
        print(f"Created {len(chunks)} chunks from PDF")
        
        # Create metadata for each chunk
        metadatas = []
        ids = []
        
        for i, chunk in enumerate(chunks):
            metadatas.append({
                "document_type": document_type,
                "document_name": document_name,
                "chunk_index": i,
                "chunk_size": len(chunk),
                "source": os.path.basename(pdf_path)
            })
            ids.append(f"{document_name}_{i}")
        
        print(f"Prepared {len(chunks)} chunks with metadata for embedding")
        
        return {
            "chunks": chunks,
            "metadatas": metadatas,
            "ids": ids,
            "total_chunks": len(chunks)
        }

