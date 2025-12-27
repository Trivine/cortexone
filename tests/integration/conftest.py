"""
Pytest configuration for integration tests
"""
import pytest
import subprocess
import os
from pathlib import Path


def pytest_configure(config):
    """Configure pytest markers"""
    config.addinivalue_line(
        "markers", "alb: mark test as ALB-specific"
    )
    config.addinivalue_line(
        "markers", "api_gateway: mark test as API Gateway-specific"
    )
    config.addinivalue_line(
        "markers", "slow: mark test as slow running"
    )

