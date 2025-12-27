"""
Chat Engine with RAG (Retrieval Augmented Generation)
Returns document context from vector DB search (no LLM processing)
"""
from typing import List, Dict
from .vector_db import VectorDBManager
from .config import CONTEXT_MAX_LENGTH, MAX_SEARCH_RESULTS
import time

class ChatEngine:
    def __init__(self):
        """Initialize the chat engine (document search only, no LLM)"""
        self.vector_db = VectorDBManager()
        print("Initialized ChatEngine (document search mode - no LLM)")
    
    def format_context(self, search_results: Dict, max_length: int = None) -> str:
        """
        Format search results into context string (optimized)
        
        Args:
            search_results: Results from vector search
            max_length: Maximum context length (characters) - truncate if longer
        """
        if not search_results or 'documents' not in search_results:
            return "No relevant documents found."
        
        documents = search_results['documents'][0] if search_results['documents'] else []
        metadatas = search_results['metadatas'][0] if search_results.get('metadatas') else []
        
        if max_length is None:
            max_length = CONTEXT_MAX_LENGTH
        
        context_parts = []
        current_length = 0
        
        for i, doc in enumerate(documents):
            metadata = metadatas[i] if i < len(metadatas) else {}
            source = metadata.get('source', 'Unknown')
            doc_text = f"[Source: {source}]\n{doc}\n"
            
            # Truncate document if needed to fit within max_length
            if current_length + len(doc_text) > max_length:
                remaining = max_length - current_length - 50  # Leave room for separator
                if remaining > 100:  # Only include if meaningful content
                    doc_text = doc_text[:remaining] + "...\n"
                    context_parts.append(doc_text)
                break
            
            context_parts.append(doc_text)
            current_length += len(doc_text)
        
        return "\n---\n".join(context_parts)
    
    def chat(self, question: str, document_type: str, n_results: int = None) -> Dict:
        """
        Generate a response to a question based on document context (optimized)
        
        Args:
            question: User's question
            document_type: Type of documents to search (HR, Legal, Architecture)
            n_results: Number of relevant chunks to retrieve (defaults to MAX_SEARCH_RESULTS)
        
        Returns:
            Dictionary with 'answer' and 'sources'
        """
        start_time = time.time()
        
        # Use default n_results if not specified (optimized default)
        if n_results is None:
            n_results = MAX_SEARCH_RESULTS
        
        # Search for relevant documents
        search_time = time.time()
        search_results = self.vector_db.search(document_type, question, n_results=n_results)
        search_duration = time.time() - search_time
        
        # Format context (with truncation for faster LLM processing)
        format_time = time.time()
        context = self.format_context(search_results, max_length=CONTEXT_MAX_LENGTH)
        format_duration = time.time() - format_time
        
        # Get sources
        sources = []
        if search_results.get('metadatas') and search_results['metadatas'][0]:
            for metadata in search_results['metadatas'][0]:
                source = metadata.get('source', 'Unknown')
                if source not in sources:
                    sources.append(source)
        
        # Return document context directly (no LLM processing)
        total_duration = time.time() - start_time
        
        # Format answer from document context
        if context and context.strip() and context != "No relevant documents found.":
            answer = f"""Based on the {document_type} documents, here's what I found:

{context}

Document Sources: {', '.join(sources) if sources else 'Unknown'}"""
        else:
            answer = f"""No relevant information found in {document_type} documents for your question: "{question}"

Please try rephrasing your question or checking if documents of this type have been uploaded."""
        
        return {
            "answer": answer,
            "sources": sources,
            "context_used": context[:500] + "..." if len(context) > 500 else context
        }

