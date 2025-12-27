# Quick Start Guide

## Prerequisites

- Python 3.8+ installed
- Node.js 18+ and npm installed

## Quick Setup

### 1. Backend Setup (Terminal 1)

```bash
# Navigate to project root
cd CortexOne

# Create and activate virtual environment
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# (Optional) Set up OpenAI API key
cp .env.example .env
# Edit .env and add your OPENAI_API_KEY

# Start backend server
cd api
python main.py
```

Backend will run on: `http://localhost:8000`

### 2. Frontend Setup (Terminal 2)

```bash
# Navigate to frontend directory
cd frontend

# Install dependencies
npm install

# Start frontend server
npm start
```

Frontend will run on: `http://localhost:4200`

## Using the Application

1. Open your browser to `http://localhost:4200`
2. Go to "Upload Documents" tab
3. Select document type and upload a PDF
4. Wait for processing to complete
5. Go to "Chat" tab
6. Select document context and ask questions!
7. View "Document Management" to see statistics

## Troubleshooting

### Backend won't start
- Make sure virtual environment is activated
- Check if port 8000 is already in use
- Verify all dependencies are installed: `pip install -r requirements.txt`

### Frontend won't start
- Make sure Node.js 18+ is installed: `node --version`
- Delete `node_modules` and run `npm install` again
- Check if port 4200 is already in use

### Can't connect to API
- Ensure backend is running on port 8000
- Check browser console for CORS errors
- Verify API URL in `frontend/src/app/services/api.service.ts`

## Need Help?

Check the main README.md for detailed documentation.

