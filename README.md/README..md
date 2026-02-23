# Gemini Nexus Notebook - Setup Guide

## 🎯 Project Overview
A VS Code-like IDE for students powered by Gemini AI, featuring:
- Split-screen PDF viewer + Code editor + AI sidebar
- Real-time code impact analysis linked to PDF documentation
- AI tutor mode for learning
- Code execution with Gemini's sandbox
- Whiteboard scanning to generate code

---

## 📁 Project Structure

```
gemini-nexus/
├── backend/
│   ├── main.py              # FastAPI server with all endpoints
│   ├── requirements.txt      # Python dependencies
│   └── .env                 # Your Gemini API key
│
└── frontend/
    ├── lib/
    │   ├── main.dart                    # Entry point
    │   ├── services/
    │   │   └── api_service.dart         # Backend API calls
    │   ├── screens/
    │   │   └── workspace_screen.dart    # Main workspace with state
    │   └── widgets/
    │       ├── pdf_viewer_pane.dart     # Left: PDF viewer
    │       ├── code_editor_pane.dart    # Center: Code editor
    │       ├── ai_sidebar_pane.dart     # Right: AI analysis/chat
    │       └── terminal_widget.dart     # Bottom: Terminal output
    └── pubspec.yaml             # Flutter dependencies
```

---

## 🚀 Setup Instructions

### Step 1: Backend Setup (Python)

```bash
# Navigate to backend folder
cd backend

# Install dependencies
pip install -r requirements.txt

# Configure API key
# Edit .env file and replace with your actual Gemini API key
# Get it from: https://aistudio.google.com/app/apikey

# Run the server
python main.py
```

The backend should start at `http://localhost:8000`

Test it:
```bash
curl http://localhost:8000/health
# Should return: {"status":"healthy","model":"gemini-2.0-flash-exp"}
```

---

### Step 2: Frontend Setup (Flutter)

```bash
# Navigate to frontend folder (new terminal)
cd frontend

# Create the folder structure
mkdir -p lib/services lib/screens lib/widgets

# Place the files in correct locations:
# - main.dart → lib/
# - api_service.dart → lib/services/
# - workspace_screen.dart → lib/screens/
# - pdf_viewer_pane.dart → lib/widgets/
# - code_editor_pane.dart → lib/widgets/
# - ai_sidebar_pane.dart → lib/widgets/
# - terminal_widget.dart → lib/widgets/

# Install Flutter dependencies
flutter pub get

# Run the app (Chrome for web)
flutter run -d chrome --web-port 3000
```

The frontend should open at `http://localhost:3000`

---

## 🎮 How to Use

### 1. Upload PDF Manual
- Click **"Upload"** button in the PDF pane (left side)
- Select a technical manual or textbook (PDF format)
- Wait for "PDF uploaded successfully" message
- The PDF is now in Gemini's context for 48 hours!

### 2. Write Code
- Type your code in the **Code Editor** (center pane)
- Example: Write a binary search algorithm

### 3. Analyze Code Lines
- **Select** any line of code in the editor
- Click **"Analyze Selection"** in the AI sidebar
- See: What the line does, PDF references, impact if deleted

### 4. Run Code
- Click **"Run Code"** button in the editor header
- See output in the **Terminal** (bottom)
- If there's an error, ask AI to fix it!

### 5. Ask the AI Tutor (Notebook Mode)
- Toggle **"Notebook Mode"** switch in the top bar
- Ask questions like: "Explain binary search from the PDF"
- The AI references the uploaded manual in its explanations

### 6. Scan Whiteboard (Bonus)
- Take a photo of a handwritten algorithm/diagram
- Use the `/scan-whiteboard` endpoint
- Get auto-generated code with comments!

---

## 🎯 Hackathon Demo Flow

Perfect 5-minute demo sequence:

1. **Upload PDF** (30 sec)
   - Upload "Data Structures Manual"
   - Show status: "PDF uploaded to Gemini"

2. **Write Code** (1 min)
   - Type a binary search function
   - Show syntax highlighting

3. **Line Impact Analysis** (1.5 min)
   - Select: `mid = (low + high) // 2`
   - Click "Analyze Selection"
   - Show result: "References Page 47, Section 3.2"
   - Show: "If deleted, algorithm becomes infinite loop"

4. **Run Code** (30 sec)
   - Click "Run Code"
   - Show output in terminal

5. **Tutor Mode** (1.5 min)
   - Toggle "Notebook Mode"
   - Ask: "Why do we use floor division here?"
   - Show AI explanation with page references

6. **Error Fix** (30 sec)
   - Introduce an error
   - Show error in terminal
   - AI suggests fix instantly

---

## 🔧 Troubleshooting

### Backend Issues

**"ImportError: No module named 'google'"**
```bash
pip install google-genai==1.0.0
```

**"API key not found"**
- Check `.env` file has: `GEMINI_API_KEY=your_actual_key`
- No spaces around the `=` sign
- No quotes around the key

**"Port 8000 already in use"**
```bash
# Kill existing process
lsof -ti:8000 | xargs kill -9

# Or change port in main.py:
uvicorn.run(app, host="0.0.0.0", port=8001)
```

### Frontend Issues

**"Package not found"**
```bash
flutter clean
flutter pub get
```

**"CORS error"**
- Backend has CORS enabled for all origins
- Make sure backend is running on port 8000
- Check `api_service.dart` has correct URL

**"PDF not displaying"**
- Ensure file is valid PDF
- Check browser console for errors
- Try re-uploading

---

## 📊 API Endpoints Reference

### POST `/upload-pdf`
Upload PDF manual to Gemini context
- **Input**: Multipart file
- **Output**: Success message

### POST `/analyze-line`
Analyze code line impact
- **Input**: `selected_code`, `line_number`, `full_code`, `thinking_level`
- **Output**: Analysis with PDF references

### POST `/tutor-chat`
Chat with AI tutor
- **Input**: `message`, `code_context`
- **Output**: Tutor response

### POST `/execute-code`
Run code with Gemini
- **Input**: `code`, `language`
- **Output**: `success`, `output`, `error`

### POST `/fix-error`
Get code fix suggestions
- **Input**: `code`, `error_message`
- **Output**: Fixed code with explanation

### POST `/scan-whiteboard`
Generate code from image
- **Input**: Image file
- **Output**: Generated code

---

## 🎨 Customization Ideas

### Change Theme Colors
Edit `workspace_screen.dart`:
```dart
Color(0xFF1E1E1E)  // Background color
Colors.deepPurple   // Accent color
```

### Add More Languages
Edit `code_editor_pane.dart`:
- Add language selector dropdown
- Change `language` parameter in API calls

### Adjust Thinking Budget
In `main.py`, change thinking levels:
```python
thinking_budget_tokens=8192  # High (slower, better)
thinking_budget_tokens=2048  # Low (faster)
```

---

## 🏆 Key Features for Judges

1. **PDF-Code Linking** - First IDE that connects documentation to code
2. **Line Impact Analysis** - See what breaks if you delete a line
3. **Gemini Code Execution** - No external APIs, pure Gemini
4. **Dual Modes** - Switch between code analysis and tutor modes
5. **Thinking Levels** - Use Gemini's reasoning for complex analysis

---

## 📝 Tech Stack Highlights

- **Frontend**: Flutter Web (single-codebase, responsive)
- **Backend**: FastAPI (async, fast, Python)
- **AI**: Gemini 2.0 Flash (latest model with thinking)
- **Key Libraries**:
  - `google-genai` 1.0.0 - Official Gemini SDK
  - `re_editor` - Professional code editor
  - `syncfusion_flutter_pdfviewer` - Smooth PDF rendering

---

## 🎓 Learning Resources

- Gemini API Docs: https://ai.google.dev/gemini-api/docs
- Flutter Web: https://flutter.dev/web
- FastAPI: https://fastapi.tiangolo.com/

---

## 🐛 Known Limitations

1. Code execution limited to Python (Gemini's sandbox)
2. PDF context expires after 48 hours
3. Large PDFs (>100MB) may take time to upload
4. Web version doesn't support mobile layouts (use desktop/laptop)

---

## 🎬 Quick Start (TL;DR)

```bash
# Terminal 1 - Backend
cd backend
pip install -r requirements.txt
# Edit .env with your API key
python main.py

# Terminal 2 - Frontend
cd frontend
flutter pub get
flutter run -d chrome --web-port 3000

# Open http://localhost:3000
# Upload PDF → Write code → Analyze → Run!
```

---

## 💡 Future Ideas

- Multi-language support (Java, C++, JavaScript)
- Collaborative editing with real-time sync
- Export code + analysis as PDF report
- Integration with GitHub for version control
- Voice input for asking questions

---

Good luck with your hackathon! 🚀