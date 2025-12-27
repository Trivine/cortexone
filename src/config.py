import os
from dotenv import load_dotenv

load_dotenv()

# Vector Database Configuration
# In AWS Lambda/ECS, use /tmp for local storage (only writable location)
# Local development uses ./chroma_db
if os.getenv("AWS_LAMBDA_FUNCTION_NAME") or os.getenv("ECS_CONTAINER_METADATA_URI_V4"):
    VECTOR_DB_PATH = "/tmp/chroma_db"
else:
    VECTOR_DB_PATH = "./chroma_db"

# S3 Configuration for ChromaDB persistence in AWS
VECTOR_DB_S3_BUCKET = os.getenv("VECTOR_DB_S3_BUCKET", "")  # Set via environment variable in Lambda
VECTOR_DB_S3_PREFIX = os.getenv("VECTOR_DB_S3_PREFIX", "chroma_db")  # S3 key prefix

DOCUMENT_TYPES = ["HR", "Legal", "Architecture"]

# Embedding Configuration
EMBEDDING_MODEL = "sentence-transformers/all-MiniLM-L6-v2"

# Chunking Configuration
CHUNK_SIZE = 1000  # Character count per chunk
CHUNK_OVERLAP = 200  # Character overlap between chunks

# Vector Search Configuration
QUERY_EMBEDDING_CACHE_SIZE = 256  # Number of query embeddings to cache (increased)
MAX_SEARCH_RESULTS = 5  # Maximum number of chunks to retrieve (reduced for faster processing)
CONTEXT_MAX_LENGTH = 5000  # Maximum context length in characters (increased since no LLM processing)
EMBEDDING_BATCH_SIZE = 100  # Batch size for embedding generation

# Embedding Configuration (using sentence-transformers, not OpenAI)
USE_OPENAI_EMBEDDINGS = False

# File Upload Configuration
# In AWS Lambda/ECS, use /tmp for uploads (only writable location)
# Local development uses ./uploads
if os.getenv("AWS_LAMBDA_FUNCTION_NAME") or os.getenv("ECS_CONTAINER_METADATA_URI_V4"):
    UPLOAD_DIR = "/tmp/uploads"
else:
    UPLOAD_DIR = "./uploads"
MAX_FILE_SIZE = 50 * 1024 * 1024  # 50MB (increased for larger PDFs)
ALLOWED_EXTENSIONS = [".pdf"]

