"""
Example test file to verify test setup
"""
import pytest


def test_example():
    """Simple example test"""
    assert 1 + 1 == 2


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

