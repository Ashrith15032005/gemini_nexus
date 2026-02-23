import os
from pathlib import Path
from dotenv import load_dotenv

# 1. Locate and load the .env file
env_path = Path('.') / '.env'
load_dotenv(dotenv_path=env_path)

class Config:
    """Central configuration for Gemini Nexus Backend
    
    Dual-Brain Architecture:
    - FAST_MODEL (Flash): Real-time autocomplete, student chat, quick tasks
    - SMART_MODEL (Pro): Deep reasoning, impact analysis, code review
    """
    
    # API Keys
    GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
    
    # Model Mapping (Gemini 2.5 - Latest Stable)
    FAST_MODEL = os.getenv("FAST_MODEL", "gemini-2.5-flash")      # Speed
    SMART_MODEL = os.getenv("SMART_MODEL", "gemini-2.5-flash")    # Use Flash for free tier
    
    # Additional Models for Advanced Features
    VISION_MODEL = "gemini-2.5-flash"  # Multimodal (diagrams, whiteboards)
    AUDIO_MODEL = "gemini-2.5-flash-native-audio-latest"  # Voice features
    
    # NOTE: For production/paid tier, use gemini-2.5-pro for SMART_MODEL
    
    # Server Settings
    DEBUG = os.getenv("DEBUG", "True").lower() in ("true", "1", "t")
    HOST = os.getenv("HOST", "0.0.0.0")
    PORT = int(os.getenv("PORT", 8000))
    
    # Feature Flags (Hackathon Demo Control)
    ENABLE_CODE_EXECUTION = True
    ENABLE_WHITEBOARD_SCAN = True
    ENABLE_AUTOCOMPLETE = True
    ENABLE_VOICE_TUTOR = False  # Set to True if you add voice features
    
    # Context Management
    MAX_PDF_PAGES = 500        # Safety limit for long context
    MAX_CODE_LENGTH = 10000    # Max characters in code editor
    CONTEXT_WINDOW = 1000000   # 1M tokens for Gemini 2.5
    
    # Performance Tuning
    AUTOCOMPLETE_TIMEOUT = 2   # seconds (must be fast)
    ANALYSIS_TIMEOUT = 30      # seconds (can be slower)
    
    # UI Configuration
    DEFAULT_THEME = "dark"
    ENABLE_PDF_OCR = True      # Extract text from scanned PDFs

# Instantiate for easy import
config = Config()

# Validation check
if not config.GEMINI_API_KEY:
    print("⚠️  WARNING: GEMINI_API_KEY not found in environment variables!")
    print("    Create a .env file with: GEMINI_API_KEY=your_key_here")
else:
    print(f"✓ Gemini API Key loaded: {config.GEMINI_API_KEY[:20]}...")
    print(f"✓ Fast Model: {config.FAST_MODEL}")
    print(f"✓ Smart Model: {config.SMART_MODEL}")