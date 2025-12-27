"""
AWS Configuration Settings
Separate configuration file for AWS deployment settings
"""
import os
from typing import Dict, Any
from dotenv import load_dotenv

load_dotenv()

class AWSConfig:
    """AWS Configuration class for managing environment-specific settings"""
    
    # AWS Region Configuration
    DEFAULT_REGION = os.getenv("AWS_REGION", "us-east-1")
    
    # Environment Configuration
    ENVIRONMENT = os.getenv("AWS_ENVIRONMENT", "dev")  # dev, staging, prod
    
    # S3 Configuration
    S3_BUCKET_PREFIX = "cortexone-agent"
    S3_VERSIONING_ENABLED = True
    
    # Lambda Configuration
    LAMBDA_RUNTIME = "python3.11"
    LAMBDA_HANDLER = "lambda_handler.lambda_handler"
    
    # Environment-specific configurations
    ENV_CONFIGS: Dict[str, Dict[str, Any]] = {
        "dev": {
            "lambda_timeout": 300,  # 5 minutes
            "lambda_memory": 1024,  # 1GB
            "log_retention_days": 1,
            "cors_origins": ["*"],  # Allow all origins in dev
            "lambda_reserved_concurrent_executions": None,  # No limit
            "enable_xray_tracing": False,
            "function_name": "cortexone-agent-dev",
            "api_stage": "dev",
            "s3_bucket_name": f"{S3_BUCKET_PREFIX}-dev-{os.getenv('AWS_ACCOUNT_ID', '000000000000')}",
        },
        "staging": {
            "lambda_timeout": 300,  # 5 minutes
            "lambda_memory": 1536,  # 1.5GB
            "log_retention_days": 1,
            "cors_origins": ["https://staging.example.com"],  # Replace with actual staging domain
            "lambda_reserved_concurrent_executions": 10,
            "enable_xray_tracing": True,
            "function_name": "cortexone-agent-staging",
            "api_stage": "staging",
            "s3_bucket_name": f"{S3_BUCKET_PREFIX}-staging-{os.getenv('AWS_ACCOUNT_ID', '000000000000')}",
        },
        "prod": {
            "lambda_timeout": 300,  # 5 minutes
            "lambda_memory": 2048,  # 2GB
            "log_retention_days": 1,
            "cors_origins": ["https://app.example.com"],  # Replace with actual production domain
            "lambda_reserved_concurrent_executions": 50,
            "enable_xray_tracing": True,
            "function_name": "cortexone-agent-prod",
            "api_stage": "prod",
            "s3_bucket_name": f"{S3_BUCKET_PREFIX}-prod-{os.getenv('AWS_ACCOUNT_ID', '000000000000')}",
        }
    }
    
    @classmethod
    def get_config(cls, environment: str = None) -> Dict[str, Any]:
        """
        Get configuration for a specific environment
        
        Args:
            environment: Environment name (dev, staging, prod). Defaults to ENVIRONMENT env var.
        
        Returns:
            Dictionary with environment-specific configuration
        """
        env = environment or cls.ENVIRONMENT
        
        if env not in cls.ENV_CONFIGS:
            raise ValueError(f"Invalid environment: {env}. Must be one of: {list(cls.ENV_CONFIGS.keys())}")
        
        config = cls.ENV_CONFIGS[env].copy()
        
        # Add common settings
        config.update({
            "aws_region": cls.DEFAULT_REGION,
            "environment": env,
            "lambda_runtime": cls.LAMBDA_RUNTIME,
            "lambda_handler": cls.LAMBDA_HANDLER,
            "s3_versioning_enabled": cls.S3_VERSIONING_ENABLED,
        })
        
        return config
    
    @classmethod
    def get_current_config(cls) -> Dict[str, Any]:
        """Get configuration for the current environment"""
        return cls.get_config(cls.ENVIRONMENT)
    
    @classmethod
    def get_ollama_config(cls, environment: str = None) -> Dict[str, str]:
        """
        Get Ollama configuration for AWS Lambda environment variables
        
        Args:
            environment: Environment name
        
        Returns:
            Dictionary with Ollama configuration
        """
        env = environment or cls.ENVIRONMENT
        
        # You can override these via environment variables
        ollama_base_url = os.getenv("OLLAMA_BASE_URL", "http://localhost:11434")
        ollama_model = os.getenv("OLLAMA_MODEL", "llama3.2")
        
        # For production, you might want to use a different Ollama endpoint
        if env == "prod":
            ollama_base_url = os.getenv("PROD_OLLAMA_BASE_URL", ollama_base_url)
            ollama_model = os.getenv("PROD_OLLAMA_MODEL", ollama_model)
        
        return {
            "OLLAMA_BASE_URL": ollama_base_url,
            "OLLAMA_MODEL": ollama_model,
        }

# Convenience functions
def get_aws_config(environment: str = None) -> Dict[str, Any]:
    """Get AWS configuration for specified environment"""
    return AWSConfig.get_config(environment)

def get_dev_config() -> Dict[str, Any]:
    """Get development environment configuration"""
    return AWSConfig.get_config("dev")

def get_prod_config() -> Dict[str, Any]:
    """Get production environment configuration"""
    return AWSConfig.get_config("prod")

