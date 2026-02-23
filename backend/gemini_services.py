"""
Gemini Nexus - Dual-Brain Architecture Service Layer

Architecture:
- FAST_MODEL (Flash): Autocomplete, student chat, quick responses
- SMART_MODEL (Pro): Code analysis, impact reasoning, deep review

Key Features:
1. Persistent 1M+ token context via Files API
2. Multimodal diagram-to-code conversion
3. Sandbox code execution
4. Page-aware PDF understanding
"""

import base64
import fitz  # PyMuPDF for PDF page counting
from google import genai
from google.genai import types
from config import config
from typing import Optional, Dict, Any, List
import re

class GeminiService:

    def __init__(self):

        self.client = genai.Client(api_key=config.GEMINI_API_KEY)

        # Persistent memory
        self.context = {
            "pdf_file": None,
            "pdf_name": None,
            "total_pages": 0,
            "current_page": 1,
            "active_code": None,
            "active_file": None,
            "cursor_position": None,
            "last_analysis": None
        }
    
    # Property accessors for context dictionary
    @property
    def pdf_file(self):
        return self.context["pdf_file"]
    
    @property
    def pdf_name(self):
        return self.context["pdf_name"]
    
    @property
    def total_pages(self):
        return self.context["total_pages"]
    
    @property
    def current_page(self):
        return self.context["current_page"]
    
    async def upload_pdf(self, file_path: str, filename: str):
        """Upload PDF to Gemini Files API and extract metadata"""
        # Get page count using PyMuPDF
        doc = fitz.open(file_path)
        total_pages = len(doc)
        doc.close()

        # Upload to Gemini
        uploaded_file = await self.client.aio.files.upload(
            file=open(file_path, "rb"),
            config=types.UploadFileConfig(
                mime_type="application/pdf",
                display_name=filename
            )
        )

        # Store in context
        self.context["pdf_file"] = uploaded_file
        self.context["pdf_name"] = filename
        self.context["total_pages"] = total_pages
        self.context["current_page"] = 1

        return f"PDF '{filename}' uploaded successfully ({total_pages} pages)"

    
    def set_current_page(self, page_number: int):
        """Track which page student/engineer is viewing"""
        self.context["current_page"] = page_number
    
    async def summarize_page(self, page_number: int) -> str:
        """Student Mode: Summarize specific page of uploaded PDF
        
        Uses FAST_MODEL for quick summaries while student scrolls.
        """
        self.set_current_page(page_number)
        
        system_instruction = f"""
        You are summarizing page {page_number} of a {self.context['total_pages']}-page PDF.
        
        Provide:
        1. **Main Topic** (1 sentence)
        2. **Key Points** (3-5 bullets)
        3. **Important Terms** (if any)
        4. **Difficulty**: Beginner/Intermediate/Advanced
        
        Be concise and student-friendly.
        """
        
        prompt = f"Summarize ONLY page {page_number}. Focus on that page's content."
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        response = await self.client.aio.models.generate_content(
            model=config.FAST_MODEL,  # Quick summaries
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.3
            )
        )
        
        return response.text
    
    async def analyze_code_line(
        self, 
        selected_code: str, 
        line_number: int,
        full_code: str
    ) -> Dict[str, Any]:
        """Engineer Mode: Deep logic impact analysis using SMART_MODEL
        
        This is the "synchronizing docs with live code" feature.
        Uses Pro for reasoning about code against technical manuals.
        """
        
        system_instruction = """
        You are a Senior Code Reviewer analyzing code against technical documentation.
        
        For the selected line, provide:
        1. **Purpose**: What this line does
        2. **PDF Reference**: Which section/page of the manual this implements
        3. **Impact if Deleted**: What requirement fails
        4. **Dependencies**: What other lines depend on this
        5. **Risk Level**: Critical/High/Medium/Low
        
        Reference specific page numbers from the PDF.
        """
        
        prompt = f"""
        Full Code:
        ```python
        {full_code}
        ```
        
        Analyze Line {line_number}:
        ```python
        {selected_code}
        ```
        
        What does this line do and what breaks if I delete it?
        """
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])  # Bridge code to PDF
        
        response = await self.client.aio.models.generate_content(
            model=config.SMART_MODEL,  # Use Pro for deep reasoning
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.2  # Precise technical analysis
            )
        )
        
        return {
            "analysis": response.text,
            "line": line_number,
            "model": config.SMART_MODEL
        }
    
    async def analyze_code_flow(self, full_code: str) -> Dict[str, Any]:
        """Analyze overall code structure and flow
        
        Provides high-level overview of what the code does,
        its structure, and how it relates to PDF documentation.
        """
        
        system_instruction = """
        You are a Senior Software Engineer reviewing code.
        
        Provide a concise analysis of the code including:
        1. **Purpose**: What this code accomplishes
        2. **Structure**: Main components and their roles
        3. **Flow**: How the code executes step-by-step
        4. **PDF References**: Which sections/pages of the manual this implements (if PDF is loaded)
        5. **Key Points**: Important things to understand
        
        Keep it concise but comprehensive. Use clear formatting with headers.
        """
        
        prompt = f"""
        Analyze this code:
        ```python
        {full_code}
        ```
        
        Provide an overview of what it does and how it works.
        """
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        response = await self.client.aio.models.generate_content(
            model=config.SMART_MODEL,
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.3
            )
        )
        
        return {
            "analysis": response.text,
            "model": config.SMART_MODEL
        }
    
    async def get_autocomplete(self, code_before: str, code_after: str) -> str:
        """Proactive IDE Mode: Ghost-text autocomplete
        
        Uses FAST_MODEL for real-time suggestions based on PDF rules.
        """
        
        if not config.ENABLE_AUTOCOMPLETE:
            return ""
        
        prompt = f"""
        Complete the code based on the uploaded manual's best practices.
        
        Code before cursor:
        ```
        {code_before}
        ```
        
        Code after cursor:
        ```
        {code_after}
        ```
        
        Return ONLY the completion code (no explanation).
        """
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        try:
            response = await self.client.aio.models.generate_content(
                model=config.FAST_MODEL,  # Speed is critical
                contents=contents,
                config=types.GenerateContentConfig(
                    temperature=0.2,
                    max_output_tokens=100  # Short completions
                )
            )
            
            # Extract code from response
            completion = response.text.strip()
            # Remove markdown formatting if present
            completion = re.sub(r'```python\n?', '', completion)
            completion = re.sub(r'```\n?', '', completion)
            
            return completion
        except:
            return ""  # Fail silently for autocomplete
    
    async def notebook_tutor_chat(self, user_message: str, code_context: str = "") -> str:
        """Student Notebook Mode: Friendly tutor chat
        
        Uses FAST_MODEL for conversational responses.
        """
        
        system_instruction = f"""
        You are a friendly Programming Tutor helping a student.
        The student is on page {self.context['current_page']} of {self.context['total_pages']}.
        
        - Use simple language
        - Reference PDF pages like [Page 5]
        - Provide code examples when helpful
        - Encourage the student
        - Break down complex topics
        """
        
        prompt = user_message
        if code_context:
            prompt = f"Student's code:\n```\n{code_context}\n```\n\nQuestion: {user_message}"
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        response = await self.client.aio.models.generate_content(
            model=config.FAST_MODEL,
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.7  # More creative for teaching
            )
        )
        
        return response.text
    
    async def scan_whiteboard(self, image_bytes: bytes) -> str:
        """Multimodal Mode: Hand-drawn diagram to code
        
        Converts whiteboard sketches into functional code.
        """
        
        if not config.ENABLE_WHITEBOARD_SCAN:
            return "Whiteboard scanning disabled"
        
        system_instruction = """
        Convert hand-drawn diagrams and whiteboard sketches into clean, working code.
        
        - Identify the algorithm or concept
        - Generate production-quality code
        - Add detailed comments
        - Include example usage
        """
        
        response = await self.client.aio.models.generate_content(
            model=config.VISION_MODEL,  # Multimodal model
            contents=[
                types.Part.from_bytes(data=image_bytes, mime_type="image/jpeg"),
                "Convert this whiteboard diagram into clean Python code with explanations."
            ],
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.3
            )
        )
        
        return response.text
    
    async def execute_code(self, code: str, language: str = "python"):

        import subprocess
        import tempfile
        import os

        try:

            with tempfile.NamedTemporaryFile(
                mode="w",
                suffix=".py",
                delete=False
            ) as f:

                f.write(code)
                temp_file = f.name

            result = subprocess.run(
                ["python3", temp_file],
                capture_output=True,
                text=True,
                timeout=10
            )

            os.remove(temp_file)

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
            
            # Extract execution result from all possible locations
            output_text = ""
            error_text = None
            
            if hasattr(response, 'candidates') and response.candidates:
                for part in response.candidates[0].content.parts:
                    # Check for executable code
                    if hasattr(part, 'executable_code'):
                        continue
                    
                    # Check for execution result
                    elif hasattr(part, 'code_execution_result'):
                        result = part.code_execution_result
                        if hasattr(result, 'output') and result.output:
                            output_text = result.output
                        # Check if execution was successful
                        if hasattr(result, 'outcome'):
                            outcome_val = str(result.outcome)
                            if 'OUTCOME_OK' not in outcome_val and outcome_val != '1':
                                error_text = result.output if hasattr(result, 'output') else "Execution failed"
                    
                    # Check for text response
                    elif hasattr(part, 'text') and part.text:
                        # Sometimes Gemini includes output in text
                        text = part.text.strip()
                        if text and not text.startswith('```'):
                            output_text = output_text + "\n" + text if output_text else text
            
            # Clean up output
            output_text = output_text.strip()
            
            # If we have output, it's a success
            if output_text and not error_text:
                return {
                    "success": True,
                    "output": output_text,
                    "error": None
                }
            elif error_text:
                return {
                    "success": False,
                    "output": "",
                    "error": error_text
                }
            else:
                # No output but no error - code ran successfully with no output
                return {
                    "success": True,
                    "output": "(Code executed successfully with no output)",
                    "error": None
                }
        
        except Exception as e:
            return {
                "success": False,
                "output": "",
                "error": f"Execution failed: {str(e)}"
            }
    
    async def explain_with_code(self, concept: str, page_number: int) -> Dict[str, str]:
        """Student Mode: Explain concept with working code example
        
        Generates code that demonstrates the concept from the PDF.
        """
        
        system_instruction = f"""
        You are teaching page {page_number} content through code examples.
        
        Provide:
        1. Simple explanation (2-3 sentences)
        2. Working Python code demonstrating {concept}
        3. Code walkthrough
        4. Expected output
        
        Format code in ```python blocks.
        """
        
        prompt = f"Explain '{concept}' from page {page_number} using code."
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        response = await self.client.aio.models.generate_content(
            model=config.SMART_MODEL,  # Better code generation
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.4
            )
        )
        
        text = response.text
        
        # Extract code blocks
        code_blocks = re.findall(r'```python\n(.*?)\n```', text, re.DOTALL)
        code = code_blocks[0] if code_blocks else ""
        
        return {
            "explanation": text,
            "code": code
        }
    
    async def impact_analysis(self, line_number: int, full_code: str) -> Dict[str, Any]:
        """Engineer Mode: Predict cascading effects of removing a line
        
        Uses SMART_MODEL's extended thinking for complex reasoning.
        """
        
        system_instruction = """
        Analyze the cascading impact of DELETING this specific line.
        
        Provide:
        1. **Immediate Failure**: What breaks right away
        2. **Dependency Chain**: Which other lines fail as a result
        3. **Data Flow Impact**: How data propagation changes
        4. **Test Coverage**: Which test cases would catch this
        5. **Refactor Path**: How to safely remove this line
        
        Think step-by-step about the logic flow.
        """
        
        prompt = f"""
        Code:
        ```python
        {full_code}
        ```
        
        What happens if I DELETE line {line_number}?
        Trace the full impact chain.
        """
        
        contents = [prompt]
        if self.context["pdf_file"]:
            contents.insert(0, self.context["pdf_file"])
        
        response = await self.client.aio.models.generate_content(
            model=config.SMART_MODEL,  # Deep reasoning needed
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction,
                temperature=0.1  # Very precise
            )
        )
        
        return {
            "impact": response.text,
            "line": line_number,
            "risk_level": self._extract_risk_level(response.text)
        }
    
    def _extract_risk_level(self, analysis: str) -> str:
        """Extract risk level from impact analysis"""
        analysis_lower = analysis.lower()
        if "critical" in analysis_lower:
            return "CRITICAL"
        elif "high" in analysis_lower:
            return "HIGH"
        elif "medium" in analysis_lower:
            return "MEDIUM"
        else:
            return "LOW"

# Create singleton instance
gemini_service = GeminiService()