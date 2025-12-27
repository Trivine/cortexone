# Integration Tests

Integration tests for CortexOne Agent API against deployed AWS infrastructure.

## Prerequisites

1. Python 3.11+
2. Install test dependencies:
   ```bash
   pip install -r tests/integration/requirements.txt
   ```

## Configuration

Set the following environment variables:

```bash
export ALB_URL="http://cortexone-agent-dev-alb-1652941540.us-east-1.elb.amazonaws.com"
export API_GATEWAY_URL="https://xxxxx.execute-api.us-east-1.amazonaws.com/dev"  # Optional
```

Or create a `.env` file in the `tests/integration` directory:

```
ALB_URL=http://cortexone-agent-dev-alb-1652941540.us-east-1.elb.amazonaws.com
API_GATEWAY_URL=https://xxxxx.execute-api.us-east-1.amazonaws.com/dev
```

## Running Tests

### Run all tests:
```bash
pytest tests/integration/test_api_integration.py -v
```

### Run only ALB tests:
```bash
pytest tests/integration/test_api_integration.py -v -m alb
```

### Run only API Gateway tests:
```bash
pytest tests/integration/test_api_integration.py -v -m api_gateway
```

### Run with timeout:
```bash
pytest tests/integration/test_api_integration.py -v --timeout=300
```

### Run specific test:
```bash
pytest tests/integration/test_api_integration.py::TestAPIIntegration::test_health_check_alb -v
```

## Test Coverage

The integration tests cover:

1. **Health Check** (`/api/health`)
   - Verify service is running
   - Check response format

2. **Document Types** (`/api/document-types`)
   - List available document types
   - Verify correct types are returned

3. **Upload Document** (`/api/upload`)
   - Upload valid PDF file
   - Test invalid file types
   - Verify response includes document ID

4. **Chat** (`/api/chat`)
   - Basic chat query
   - Chat with reasoning enabled
   - Invalid document type handling

5. **Documents Summary** (`/api/documents`)
   - Get all documents summary
   - Filter by document type

6. **CORS** (`OPTIONS`)
   - Preflight requests
   - CORS headers

7. **Error Handling**
   - Invalid endpoints (404)
   - Invalid document types (400)
   - Invalid file types (400)

## Notes

- Tests require deployed AWS infrastructure
- Some tests may take longer (upload, chat with reasoning)
- API Gateway tests are optional and will be skipped if URL is not provided

