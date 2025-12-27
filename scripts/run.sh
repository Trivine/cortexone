#!/bin/bash

# CortexOne Agent - Startup Script

echo "🤖 Starting CortexOne Agent..."
echo ""

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Install/upgrade dependencies
echo "📥 Installing dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Check for .env file
if [ ! -f ".env" ]; then
    echo "⚠️  .env file not found. Creating from template..."
    if [ -f ".env.example" ]; then
        cp .env.example .env
        echo "✅ Created .env file. Please add your OPENAI_API_KEY if you want to use OpenAI models."
    fi
fi

# Create necessary directories
mkdir -p uploads
mkdir -p chroma_db

# Start Streamlit app
echo ""
echo "🚀 Starting Streamlit application..."
echo "📍 The app will open in your browser at http://localhost:8501"
echo ""
streamlit run app.py

