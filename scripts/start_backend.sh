#!/bin/bash

# Start Backend Server

echo "🚀 Starting FastAPI Backend Server..."
echo ""

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Install dependencies if needed
if [ ! -f "venv/.installed" ]; then
    echo "📥 Installing dependencies..."
    pip install --upgrade pip
    pip install -r requirements.txt
    touch venv/.installed
fi

# Create necessary directories
mkdir -p uploads
mkdir -p chroma_db

# Start FastAPI server
echo ""
echo "🌟 Backend API starting at http://localhost:8000"
echo "📚 API docs available at http://localhost:8000/docs"
echo ""
cd ../api
python main.py

