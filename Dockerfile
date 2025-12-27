# Dockerfile for ECS Fargate deployment
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies for building Python packages and health checks
# Note: Ollama is running on a separate EC2 instance, not in this container
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    gfortran \
    build-essential \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first (for better caching)
COPY requirements.txt /app/

# Upgrade pip
RUN pip install --no-cache-dir --upgrade pip setuptools wheel

# Install dependencies
# Install numpy 1.x first to satisfy dependency constraints
RUN pip install --no-cache-dir "numpy<2.0,>=1.21.0"

# Install remaining dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code
COPY src /app/src/
COPY api /app/api/

# Expose FastAPI port
EXPOSE 8000

# Health check (ECS also has health checks configured)
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8000/api/health || exit 1

# Run FastAPI application with uvicorn
# Ollama is running on a separate EC2 instance, accessed via OLLAMA_BASE_URL env var
CMD ["uvicorn", "api.main:app", "--host", "0.0.0.0", "--port", "8000"]

