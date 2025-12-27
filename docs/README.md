# CortexOne Agent

A sophisticated AI-powered chatbot that processes company PDF documents and provides intelligent Q&A capabilities with context-aware retrieval.

## Features

1. **Dynamic Document Processing**
   - Upload PDF documents and automatically categorize them (HR, Legal, Architecture)
   - Automatic text extraction and chunking
   - Vector database storage with embeddings
   - Dynamic document type management

2. **Context-Aware Chat Interface**
   - Modern Angular-based UI with real-time chat
   - Query documents by document type (HR, Legal, Architecture)
   - RAG (Retrieval Augmented Generation) for accurate answers
   - Source citation for transparency
   - Adjustable retrieval parameters

3. **Document Management**
   - View documents by type with filtering
   - Track document statistics (chunks, unique documents)
   - Easy document upload and processing
   - Visual document summaries

## Tech Stack

- **Frontend**: Angular 17
- **Backend**: FastAPI (Python)
- **Vector Database**: ChromaDB
- **LLM Framework**: LangChain
- **LLM Provider**: Ollama (local, open-source models)
- **Embeddings**: Sentence Transformers (local, no API key needed)
- **PDF Processing**: PyPDF2

## Installation

### Prerequisites

- Python 3.8+
- Node.js 18+ and npm
- 4GB+ RAM (for embedding models)
- Internet connection (for downloading models on first run)

### Backend Setup

1. Navigate to the project directory:
```bash
cd CortexOne
```

2. Create a virtual environment (recommended):
```bash
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

3. Install Python dependencies:
```bash
pip install -r requirements.txt
```

4. Install and start Ollama:
```bash
# Install Ollama from https://ollama.ai
# Then pull a model (e.g., llama3.2):
ollama pull llama3.2
```

5. (Optional) Configure Ollama settings:
```bash
# Create .env file if needed
# OLLAMA_BASE_URL=http://localhost:11434 (default)
# OLLAMA_MODEL=llama3.2 (default, or use: mistral, qwen2.5, gemma2, etc.)
```

Note: The application uses Ollama for chat responses and sentence-transformers for embeddings. Both run locally, no API keys needed!

### Frontend Setup

1. Navigate to the frontend directory:
```bash
cd frontend
```

2. Install Node.js dependencies:
```bash
npm install
```

## Usage

### Starting the Application

You need to run both the backend and frontend servers.

#### Terminal 1 - Backend Server

From the project root directory:
```bash
# Activate virtual environment if not already active
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Start FastAPI server
cd api
python main.py
# Or use uvicorn directly:
# uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The backend API will be available at `http://localhost:8000`

#### Terminal 2 - Frontend Server

From the frontend directory:
```bash
cd frontend
npm start
# Or: ng serve
```

The Angular application will open in your browser at `http://localhost:4200`

### Using the Application

1. **Upload Documents**:
   - Navigate to the "Upload Documents" tab
   - Select a document type (HR, Legal, or Architecture)
   - Choose a PDF file
   - Click "Process Document" to add it to the vector database
   - Wait for processing to complete

2. **Chat with Documents**:
   - Go to the "Chat" tab
   - Select the document context (HR, Legal, or Architecture)
   - Optionally adjust the "Retrieval Count" (number of document chunks to retrieve)
   - Type your question and press Enter or click "Send"
   - View the AI's response with source citations
   - Use "Clear Chat" to start a new conversation

3. **View Documents**:
   - Check the "Document Management" tab
   - Filter by document type or view all types
   - See statistics: total chunks, unique documents
   - View list of uploaded document sources

## Project Structure

```
CortexOne/
├── api/
│   ├── main.py              # FastAPI backend application
│   └── __init__.py
├── frontend/                # Angular frontend application
│   ├── src/
│   │   ├── app/
│   │   │   ├── components/
│   │   │   │   ├── chat/              # Chat interface component
│   │   │   │   ├── document-upload/   # Document upload component
│   │   │   │   └── document-management/ # Document management component
│   │   │   ├── models/                # TypeScript interfaces
│   │   │   ├── services/              # API service
│   │   │   └── app.component.*        # Main app component
│   │   ├── index.html
│   │   ├── main.ts
│   │   └── styles.css
│   ├── angular.json
│   ├── package.json
│   └── tsconfig.json
├── config.py                # Configuration settings
├── document_service.py      # Document processing business logic
├── pdf_processor.py         # PDF text extraction and chunking
├── vector_db.py             # Vector database manager (ChromaDB)
├── chat_engine.py           # RAG-based chat engine
├── requirements.txt         # Python dependencies
├── .env.example            # Environment variables template
└── README.md               # This file
```

## Configuration

### Backend Configuration

Edit `config.py` to customize:
- Document types (add new categories)
- Vector database path
- Embedding model
- File upload limits
- LLM settings

### Frontend Configuration

Edit `frontend/src/app/services/api.service.ts` to change the API URL if needed:
```typescript
private apiUrl = 'http://localhost:8000/api';
```

## API Endpoints

The FastAPI backend provides the following endpoints:

- `GET /` - Root endpoint
- `GET /api/health` - Health check
- `GET /api/document-types` - Get available document types
- `POST /api/upload` - Upload and process a PDF document
- `POST /api/chat` - Chat with documents (RAG)
- `GET /api/documents` - Get document summary (optionally filtered by type)

## How It Works

1. **Document Processing**:
   - PDF is uploaded via the Angular frontend
   - Backend extracts text from the PDF
   - Text is chunked into smaller pieces for efficient retrieval
   - Each chunk is embedded using sentence-transformers or OpenAI embeddings
   - Embedded chunks are stored in ChromaDB, organized by document type

2. **Query Processing**:
   - User submits a question via the chat interface
   - Frontend sends request to FastAPI backend
   - User question is embedded using the same model
   - Similar chunks are retrieved from the relevant document type collection
   - Retrieved context is passed to the LLM along with the question
   - LLM generates an answer based on the context
   - Response is sent back to frontend and displayed

3. **Context Awareness**:
   - Documents are organized by type (HR, Legal, Architecture) in separate ChromaDB collections
   - User selects which document type to query from the UI
   - Only the relevant document collection is searched
   - This ensures answers are contextually relevant to the selected document category

## Development

### Backend Development

```bash
# Run with auto-reload
cd api
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Frontend Development

```bash
cd frontend
npm start
# Or: ng serve
```

The frontend will automatically reload when you make changes.

## Requirements

- **Backend**: Python 3.8+, 4GB+ RAM
- **Frontend**: Node.js 18+, npm
- **Browser**: Modern browser (Chrome, Firefox, Safari, Edge)

## Troubleshooting

### Backend Issues

- **Import errors**: Make sure you're in the correct directory and virtual environment is activated
- **Port already in use**: Change the port in `api/main.py` or stop the conflicting process
- **ChromaDB errors**: Delete the `chroma_db` folder and restart

### Frontend Issues

- **API connection errors**: Ensure the backend is running on `http://localhost:8000`
- **Build errors**: Delete `node_modules` and run `npm install` again
- **CORS errors**: Check that CORS is properly configured in `api/main.py`

## Future Enhancements

- Support for more document types
- Multi-document type queries
- Advanced document categorization using AI
- Export chat conversations
- Document deletion functionality
- User authentication
- WebSocket support for real-time updates
- File drag-and-drop interface
- Document preview functionality
- Advanced search filters

## License

This project is open source and available for use and modification.

## Support

For issues or questions, please check the code comments or open an issue in the repository.
