"""
Gemini Nexus Backend v2.0
========================
Dual-Brain AI IDE Backend (FastAPI)
"""

import os
import tempfile
import subprocess
from typing import Optional

from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from config import config
from gemini_services import gemini_service

# ================== APP ==================

app = FastAPI(
    title="Gemini Nexus API",
    description="Context-aware AI IDE backend",
    version="2.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # tighten later
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ================== MODELS ==================

class PageRequest(BaseModel):
    page_number: int

class ChatRequest(BaseModel):
    message: str
    code_context: Optional[str] = ""
    page_number: Optional[int] = None

class CodeAnalysisRequest(BaseModel):
    selected_code: str
    line_number: int
    full_code: str

class ImpactRequest(BaseModel):
    line_number: int
    full_code: str

class CodeExecutionRequest(BaseModel):
    code: str

class AutocompleteRequest(BaseModel):
    code_before: str
    code_after: str

class ConceptRequest(BaseModel):
    concept: str
    page_number: int

class FixErrorRequest(BaseModel):
    code: str
    error_message: str

# ================== ROOT ==================

@app.get("/")
async def root():
    return {
        "app": "Gemini Nexus",
        "version": "2.0.0",
        "status": "online"
    }

@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "fast_model": config.FAST_MODEL,
        "smart_model": config.SMART_MODEL,
        "pdf_loaded": gemini_service.pdf_file is not None,
        "current_page": gemini_service.current_page,
        "total_pages": gemini_service.total_pages
    }

# ================== PDF ==================

@app.post("/upload-pdf")
async def upload_pdf(file: UploadFile = File(...)):
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix=".pdf") as tmp:
            tmp.write(await file.read())
            tmp_path = tmp.name

        result = await gemini_service.upload_pdf(tmp_path, file.filename)
        os.unlink(tmp_path)

        return {
            "message": result,
            "filename": file.filename,
            "total_pages": gemini_service.total_pages
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/set-page")
async def set_page(request: PageRequest):
    gemini_service.set_current_page(request.page_number)
    return {
        "current_page": request.page_number,
        "total_pages": gemini_service.total_pages
    }

@app.post("/summarize-page")
async def summarize_page(request: PageRequest):
    summary = await gemini_service.summarize_page(request.page_number)
    return {
        "summary": summary,
        "page": request.page_number,
        "model_used": config.FAST_MODEL
    }

# ================== STUDENT ==================

@app.post("/tutor-chat")
async def tutor_chat(request: ChatRequest):
    if request.page_number:
        gemini_service.set_current_page(request.page_number)

    response = await gemini_service.notebook_tutor_chat(
        request.message,
        request.code_context
    )

    return {
        "response": response,
        "model_used": config.FAST_MODEL
    }

@app.post("/explain-with-code")
async def explain_with_code(request: ConceptRequest):
    result = await gemini_service.explain_with_code(
        request.concept,
        request.page_number
    )

    if result.get("code"):
        execution = await execute_code_internal(result["code"])
        result["execution"] = execution

    return result

# ================== ENGINEER ==================

@app.post("/analyze-line")
async def analyze_line(request: CodeAnalysisRequest):
    return await gemini_service.analyze_code_line(
        request.selected_code,
        request.line_number,
        request.full_code
    )

class CodeFlowRequest(BaseModel):
    full_code: str

@app.post("/analyze-code-flow")
async def analyze_code_flow(request: CodeFlowRequest):
    return await gemini_service.analyze_code_flow(request.full_code)

@app.post("/impact-analysis")
async def impact_analysis(request: ImpactRequest):
    return await gemini_service.impact_analysis(
        request.line_number,
        request.full_code
    )

@app.post("/autocomplete")
async def autocomplete(request: AutocompleteRequest):
    completion = await gemini_service.get_autocomplete(
        request.code_before,
        request.code_after
    )
    return {
        "completion": completion,
        "model_used": config.FAST_MODEL
    }

# ================== CODE EXECUTION ==================

async def execute_code_internal(code: str):
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            suffix=".py",
            delete=False
        ) as f:
            f.write(code)
            path = f.name

        result = subprocess.run(
            ["python3", path],
            capture_output=True,
            text=True,
            timeout=10
        )

        os.remove(path)

        return {
            "success": result.returncode == 0,
            "output": result.stdout.strip(),
            "error": result.stderr.strip() if result.stderr else None
        }

    except Exception as e:
        return {
            "success": False,
            "output": "",
            "error": str(e)
        }

@app.post("/execute-code")
async def execute_code(request: CodeExecutionRequest):
    return await execute_code_internal(request.code)

# ================== FIX ERROR ==================

@app.post("/fix-error")
async def fix_error(request: FixErrorRequest):
    """Use Gemini to suggest a fix for a code error"""
    try:
        from google.genai import types

        system_instruction = """
        You are a Python debugging expert. Analyze the code and error message,
        then provide the corrected code. Return ONLY the fixed code without
        any explanation or markdown formatting.
        """

        prompt = f"""
        Code with error:
        ```python
        {request.code}
        ```

        Error message:
        {request.error_message}

        Provide the fixed code.
        """

        response = await gemini_service.client.aio.models.generate_content(
            model=config.FAST_MODEL,
            contents=[prompt],
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.2
            )
        )

        # Clean markdown formatting from response
        import re
        fix = response.text.strip()
        fix = re.sub(r'^```python\n?', '', fix)
        fix = re.sub(r'\n?```$', '', fix)

        return {"fix": fix}

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ================== MULTIMODAL ==================

@app.post("/scan-whiteboard")
async def scan_whiteboard(file: UploadFile = File(...)):
    image_bytes = await file.read()
    code = await gemini_service.scan_whiteboard(image_bytes)

    return {
        "generated_code": code,
        "filename": file.filename,
        "model_used": config.VISION_MODEL
    }

# ================== DEMO ==================

@app.get("/demo-stats")
async def demo_stats():
    return {
        "architecture": "Dual-Brain (Flash + Pro)",
        "context_window": f"{config.CONTEXT_WINDOW:,} tokens",
        "models": {
            "fast": config.FAST_MODEL,
            "smart": config.SMART_MODEL,
            "vision": config.VISION_MODEL
        },
        "session": {
            "pdf_loaded": gemini_service.pdf_file is not None,
            "pdf_name": gemini_service.pdf_name,
            "total_pages": gemini_service.total_pages,
            "current_page": gemini_service.current_page
        }
    }

# ================== START ==================

if __name__ == "__main__":
    import uvicorn

    print("🚀 Gemini Nexus Backend v2.0")
    uvicorn.run(
        "main:app",
        host=config.HOST,
        port=config.PORT,
        reload=config.DEBUG
    )
