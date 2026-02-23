import asyncio
from gemini_services import gemini_service

async def test_analyze():
    try:
        result = await gemini_service.analyze_code_flow("print('hello')")
        print("Success!")
        print(result)
    except Exception as e:
        print(f"Error: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    asyncio.run(test_analyze())
