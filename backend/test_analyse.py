#!/usr/bin/env python3
"""
Quick test to debug the analyze-line endpoint
Run this to see the actual error
"""

import asyncio
import sys
sys.path.insert(0, '/Users/nagavaramashrithkumar/fitcheck-ai/Gemini Nexus/backend')

from gemini_services import gemini_service

async def test_analyze():
    print("Testing analyze_code_line...")
    
    try:
        result = await gemini_service.analyze_code_line(
            selected_code="mid = (low + high) // 2",
            line_number=5,
            full_code="""def binary_search(arr, x):
    low = 0
    high = len(arr) - 1
    mid = (low + high) // 2"""
        )
        
        print("✅ Success!")
        print(result)
        
    except Exception as e:
        print(f"❌ Error: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    asyncio.run(test_analyze())