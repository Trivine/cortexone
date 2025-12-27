#!/bin/bash

# Start Frontend Server

echo "🚀 Starting Angular Frontend..."
echo ""

cd frontend

# Check if node_modules exists
if [ ! -d "node_modules" ]; then
    echo "📥 Installing dependencies..."
    npm install
fi

echo ""
echo "🌟 Frontend starting at http://localhost:4200"
echo ""
npm start

