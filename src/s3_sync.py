"""
S3 Sync utility for ChromaDB persistence in AWS Lambda
"""
import os
import boto3
import tarfile
import tempfile
import shutil
from pathlib import Path
from typing import Optional
import logging

logger = logging.getLogger(__name__)

class S3ChromaDBSync:
    """Sync ChromaDB data to/from S3 for persistent storage in Lambda"""
    
    def __init__(self, local_db_path: str, s3_bucket: Optional[str] = None, s3_key_prefix: str = "chroma_db"):
        """
        Initialize S3 sync for ChromaDB
        
        Args:
            local_db_path: Local path to ChromaDB directory
            s3_bucket: S3 bucket name (if None, will try to get from env or disable sync)
            s3_key_prefix: S3 key prefix for storing ChromaDB data
        """
        self.local_db_path = Path(local_db_path)
        self.s3_bucket = s3_bucket or os.getenv("VECTOR_DB_S3_BUCKET")
        self.s3_key_prefix = s3_key_prefix
        self.s3_client = None
        
        if self.s3_bucket:
            try:
                self.s3_client = boto3.client('s3')
                logger.info(f"S3 sync enabled: s3://{self.s3_bucket}/{self.s3_key_prefix}/")
            except Exception as e:
                logger.warning(f"Could not initialize S3 client: {e}. S3 sync disabled.")
                self.s3_bucket = None
    
    def download_from_s3(self) -> bool:
        """
        Download ChromaDB data from S3 to local path
        
        Returns:
            True if download was successful, False otherwise
        """
        if not self.s3_bucket or not self.s3_client:
            logger.debug("S3 sync not enabled, skipping download")
            return False
        
        try:
            s3_key = f"{self.s3_key_prefix}/chroma_db.tar.gz"
            
            # Check if the file exists in S3
            try:
                self.s3_client.head_object(Bucket=self.s3_bucket, Key=s3_key)
            except self.s3_client.exceptions.ClientError as e:
                if e.response['Error']['Code'] == '404':
                    logger.info("No existing ChromaDB data in S3, starting fresh")
                    return False
                raise
            
            # Download to temporary file
            with tempfile.NamedTemporaryFile(delete=False, suffix='.tar.gz') as tmp_file:
                tmp_path = tmp_file.name
            
            try:
                logger.info(f"Downloading ChromaDB data from s3://{self.s3_bucket}/{s3_key}")
                self.s3_client.download_file(self.s3_bucket, s3_key, tmp_path)
                
                # Extract to local path
                self.local_db_path.parent.mkdir(parents=True, exist_ok=True)
                
                # Remove existing directory if it exists
                if self.local_db_path.exists():
                    shutil.rmtree(self.local_db_path)
                
                # Extract tar.gz
                with tarfile.open(tmp_path, 'r:gz') as tar:
                    tar.extractall(path=self.local_db_path.parent)
                
                logger.info(f"Successfully downloaded ChromaDB data to {self.local_db_path}")
                return True
                
            finally:
                # Clean up temp file
                if os.path.exists(tmp_path):
                    os.unlink(tmp_path)
                    
        except Exception as e:
            logger.error(f"Error downloading ChromaDB data from S3: {e}", exc_info=True)
            return False
    
    def upload_to_s3(self) -> bool:
        """
        Upload ChromaDB data from local path to S3
        
        Returns:
            True if upload was successful, False otherwise
        """
        if not self.s3_bucket or not self.s3_client:
            logger.debug("S3 sync not enabled, skipping upload")
            return False
        
        if not self.local_db_path.exists():
            logger.warning(f"Local ChromaDB path does not exist: {self.local_db_path}")
            return False
        
        try:
            s3_key = f"{self.s3_key_prefix}/chroma_db.tar.gz"
            
            # Create tar.gz archive
            with tempfile.NamedTemporaryFile(delete=False, suffix='.tar.gz') as tmp_file:
                tmp_path = tmp_file.name
            
            try:
                logger.info(f"Archiving ChromaDB data from {self.local_db_path}")
                
                # Create tar.gz archive
                with tarfile.open(tmp_path, 'w:gz') as tar:
                    tar.add(self.local_db_path, arcname=self.local_db_path.name)
                
                # Upload to S3
                logger.info(f"Uploading ChromaDB data to s3://{self.s3_bucket}/{s3_key}")
                self.s3_client.upload_file(tmp_path, self.s3_bucket, s3_key)
                
                logger.info(f"Successfully uploaded ChromaDB data to S3")
                return True
                
            finally:
                # Clean up temp file
                if os.path.exists(tmp_path):
                    os.unlink(tmp_path)
                    
        except Exception as e:
            logger.error(f"Error uploading ChromaDB data to S3: {e}", exc_info=True)
            return False
    
    def is_enabled(self) -> bool:
        """Check if S3 sync is enabled"""
        return self.s3_bucket is not None and self.s3_client is not None

