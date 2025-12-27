"""
Vector Database Manager for storing and retrieving document embeddings
"""
import chromadb
from chromadb.config import Settings
import os
import logging
from typing import List, Optional
from functools import lru_cache
from .config import (
    VECTOR_DB_PATH, DOCUMENT_TYPES, EMBEDDING_MODEL, 
    QUERY_EMBEDDING_CACHE_SIZE, EMBEDDING_BATCH_SIZE,
    VECTOR_DB_S3_BUCKET, VECTOR_DB_S3_PREFIX
)
try:
    from langchain_openai import OpenAIEmbeddings
except ImportError:
    from langchain_community.embeddings import OpenAIEmbeddings

from langchain_community.embeddings import HuggingFaceEmbeddings
from .s3_sync import S3ChromaDBSync

logger = logging.getLogger(__name__)

class VectorDBManager:
    def __init__(self):
        """Initialize the vector database manager"""
        os.makedirs(VECTOR_DB_PATH, exist_ok=True)
        
        # Initialize S3 sync for AWS Lambda (download existing data if available)
        self.s3_sync = S3ChromaDBSync(
            local_db_path=VECTOR_DB_PATH,
            s3_bucket=VECTOR_DB_S3_BUCKET if VECTOR_DB_S3_BUCKET else None,
            s3_key_prefix=VECTOR_DB_S3_PREFIX
        )
        
        # Download existing ChromaDB data from S3 if available (for Lambda warm starts)
        if self.s3_sync.is_enabled():
            logger.info("S3 sync enabled, downloading existing ChromaDB data...")
            self.s3_sync.download_from_s3()
        
        # Initialize embedding model
        if os.getenv("OPENAI_API_KEY"):
            self.embeddings = OpenAIEmbeddings()
        else:
            self.embeddings = HuggingFaceEmbeddings(model_name=EMBEDDING_MODEL)
        
        # Initialize ChromaDB client
        self.client = chromadb.PersistentClient(
            path=VECTOR_DB_PATH,
            settings=Settings(anonymized_telemetry=False)
        )
        
        # Create collections for each document type
        # ChromaDB requires collection names to be at least 3 characters
        self.collections = {}
        for doc_type in DOCUMENT_TYPES:
            try:
                # Use a longer name for short document types
                collection_name = f"doc_{doc_type.lower()}" if len(doc_type) < 3 else doc_type.lower()
                # Create collection with optimized settings
                collection = self.client.get_or_create_collection(
                    name=collection_name,
                    metadata={"doc_type": doc_type}
                )
                self.collections[doc_type] = collection
            except Exception as e:
                logger.error(f"Error creating collection for {doc_type}: {e}")
    
    def get_collection(self, document_type: str):
        """Get or create a collection for a document type"""
        doc_type_upper = document_type
        doc_type_lower = document_type.lower()
        
        # Check if we already have this collection
        if doc_type_upper in self.collections:
            return self.collections[doc_type_upper]
        
        # Use a longer name for short document types (ChromaDB requires min 3 chars)
        collection_name = f"doc_{doc_type_lower}" if len(doc_type_lower) < 3 else doc_type_lower
        
        # Create new collection if it doesn't exist
        collection = self.client.get_or_create_collection(
            name=collection_name,
            metadata={"doc_type": document_type}
        )
        self.collections[doc_type_upper] = collection
        return collection
    
    def add_documents(self, document_type: str, texts: List[str], metadatas: List[dict], ids: List[str]):
        """Add documents to the vector database"""
        collection = self.get_collection(document_type)
        
        if not texts:
            return 0
        
        logger.info(f"Generating embeddings for {len(texts)} chunks...")
        
        # Generate embeddings in batches to handle large documents
        all_embeddings = []
        total_batches = (len(texts) + EMBEDDING_BATCH_SIZE - 1) // EMBEDDING_BATCH_SIZE
        
        for i in range(0, len(texts), EMBEDDING_BATCH_SIZE):
            batch = texts[i:i + EMBEDDING_BATCH_SIZE]
            batch_num = i // EMBEDDING_BATCH_SIZE + 1
            if batch_num % 10 == 0 or batch_num == total_batches:  # Log every 10 batches
                logger.info(f"  Processing batch {batch_num}/{total_batches} ({len(batch)} chunks)...")
            batch_embeddings = self.embeddings.embed_documents(batch)
            all_embeddings.extend(batch_embeddings)
        
        logger.info(f"Adding {len(texts)} chunks to vector database...")
        
        # Add to ChromaDB
        collection.add(
            embeddings=all_embeddings,
            documents=texts,
            metadatas=metadatas,
            ids=ids
        )
        
        logger.info(f"Successfully embedded and stored {len(texts)} chunks in {document_type} collection")
        
        # Sync to S3 if enabled (for persistence in Lambda)
        if self.s3_sync.is_enabled():
            logger.info("Syncing ChromaDB data to S3...")
            self.s3_sync.upload_to_s3()
        
        return len(texts)
    
    def sync_to_s3(self):
        """Manually sync ChromaDB data to S3 (useful for periodic syncs)"""
        if self.s3_sync.is_enabled():
            return self.s3_sync.upload_to_s3()
        return False
    
    def _get_cached_embedding(self, query: str) -> List[float]:
        """Get cached query embedding or compute and cache it"""
        # Use query as cache key
        cache_key = query.lower().strip()  # Normalize for better cache hits
        return self._embed_query_cached(cache_key)
    
    @lru_cache(maxsize=QUERY_EMBEDDING_CACHE_SIZE)
    def _embed_query_cached(self, query: str) -> tuple:
        """Cache query embeddings to avoid recomputing for identical queries
        Returns tuple to make it hashable for lru_cache"""
        embedding = self.embeddings.embed_query(query)
        # Return as tuple since lru_cache requires hashable types
        return tuple(embedding)
    
    def search(self, document_type: str, query: str, n_results: int = 5):
        """
        Search for similar documents in the vector database (optimized)
        
        Optimizations:
        - Cached query embeddings for repeated queries (LRU cache with 256 entries)
        - Only retrieves necessary data (documents and metadatas, not distances)
        - Uses optimized ChromaDB query parameters
        - Normalized query for better cache hit rate
        - Limits results to reduce processing time
        """
        collection = self.get_collection(document_type)
        
        # Generate query embedding (cached for repeated queries)
        cached_embedding = self._get_cached_embedding(query)
        # Convert tuple back to list
        query_embedding = list(cached_embedding)
        
        # Limit n_results to prevent excessive data retrieval
        n_results = min(n_results, 10)  # Cap at 10 for performance
        
        # Search in ChromaDB with optimized parameters
        # Only include documents and metadatas (not distances unless needed)
        # This reduces data transfer and improves query speed
        results = collection.query(
            query_embeddings=[query_embedding],
            n_results=n_results,
            include=["documents", "metadatas"]  # Only get what we need for faster retrieval
        )
        
        return results
    
    def clear_embedding_cache(self):
        """Clear the query embedding cache (useful for testing or memory management)"""
        self._embed_query_cached.cache_clear()
    
    def get_all_documents(self, document_type: str):
        """Get all documents from a collection"""
        collection = self.get_collection(document_type)
        return collection.get()

