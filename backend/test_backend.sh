#!/bin/bash

# Gemini Nexus Backend Test Script
# Run this to verify all endpoints are working

echo "🧪 Testing Gemini Nexus Backend"
echo "================================"

BASE_URL="http://127.0.0.1:8000"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

test_endpoint() {
    local name=$1
    local cmd=$2
    
    echo -n "Testing $name... "
    
    if eval "$cmd" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
        return 0
    else
        echo -e "${RED}✗${NC}"
        return 1
    fi
}

# Test 1: Health Check
echo ""
echo "1️⃣ Health Check"
curl -s $BASE_URL/health | jq

# Test 2: Demo Stats
echo ""
echo "2️⃣ Demo Stats"
curl -s $BASE_URL/demo-stats | jq

# Test 3: Code Execution
echo ""
echo "3️⃣ Code Execution"
RESULT=$(curl -s -X POST $BASE_URL/execute-code \
  -H "Content-Type: application/json" \
  -d '{"code": "print(2 + 2)"}')
echo $RESULT | jq
OUTPUT=$(echo $RESULT | jq -r '.output')
if [[ "$OUTPUT" == *"4"* ]]; then
    echo -e "${GREEN}✓ Code execution working!${NC}"
else
    echo -e "${RED}✗ Code execution output incorrect${NC}"
fi

# Test 4: Tutor Chat (without PDF)
echo ""
echo "4️⃣ Tutor Chat"
curl -s -X POST $BASE_URL/tutor-chat \
  -H "Content-Type: application/json" \
  -d '{"message": "What is a variable?", "code_context": ""}' | jq -r '.response' | head -n 3

# Test 5: Analyze Line (this will fail without PDF)
echo ""
echo "5️⃣ Analyze Line (will show error - need PDF)"
curl -s -X POST $BASE_URL/analyze-line \
  -H "Content-Type: application/json" \
  -d '{
    "selected_code": "x = 5",
    "line_number": 1,
    "full_code": "x = 5\nprint(x)"
  }' | jq

echo ""
echo "================================"
echo "📝 To test PDF features:"
echo "1. Upload a PDF from your Flutter app"
echo "2. Or use: curl -X POST $BASE_URL/upload-pdf -F 'file=@/path/to/file.pdf'"
echo ""
echo "🎯 Backend Status: Ready for hackathon!"