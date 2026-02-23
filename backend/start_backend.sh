#!/bin/bash
# Start backend server for testing

cd "$(dirname "$0")"
echo "Starting Gemini Nexus Backend..."
python3 main.py
