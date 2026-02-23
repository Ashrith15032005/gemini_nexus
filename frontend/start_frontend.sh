#!/bin/bash
# Start frontend for testing

cd "$(dirname "$0")"
echo "Starting Gemini Nexus Frontend..."
flutter run -d chrome --web-port 3000
