import 'package:flutter/material.dart';
import '../widgets/pdf_viewer_pane.dart';
import '../widgets/code_editor_pane.dart';
import '../widgets/ai_sidebar_pane.dart';
import '../widgets/terminal_pane.dart';
import '../services/api_service.dart';
import 'package:provider/provider.dart';

class WorkspaceState extends ChangeNotifier {
  String _currentCode = '# Write your code here\n';
  String _terminalOutput = 'Terminal ready. Click "Run Code" to execute.\n';
  bool _isNotebookMode = false;
  String _selectedCode = '';
  int _selectedLine = 0;
  String _analysisMessage = '';
  bool _isAnalyzing = false;
  bool _shouldTriggerAnalysis = false;
  final ApiService _apiService = ApiService();

  String get currentCode => _currentCode;
  String get terminalOutput => _terminalOutput;
  bool get isNotebookMode => _isNotebookMode;
  String get selectedCode => _selectedCode;
  int get selectedLine => _selectedLine;
  String get analysisMessage => _analysisMessage;
  bool get isAnalyzing => _isAnalyzing;
  bool get shouldTriggerAnalysis => _shouldTriggerAnalysis;
  ApiService get apiService => _apiService;

  void updateCode(String code) {
    _currentCode = code;
    notifyListeners();
  }

  void updateSelection(String code, int line) {
    _selectedCode = code;
    _selectedLine = line;
    notifyListeners();
  }

  // Called by CodeEditorPane to tell AI sidebar to start analysis
  void triggerAnalysis() {
    _shouldTriggerAnalysis = true;
    _isAnalyzing = true;
    notifyListeners();
  }

  // Called by AI sidebar when analysis completes
  void analysisDone() {
    _shouldTriggerAnalysis = false;
    _isAnalyzing = false;
    notifyListeners();
  }

  void addAnalysisMessage(String message) {
    _analysisMessage = message;
    notifyListeners();
  }

  void clearAnalysisMessage() {
    _analysisMessage = '';
    notifyListeners();
  }

  void addTerminalOutput(String output) {
    _terminalOutput += '\n$output';
    notifyListeners();
  }
  
  void setTerminalOutput(String output) {
    _terminalOutput = output;
    notifyListeners();
  }
  
  void clearTerminal() {
    _terminalOutput = 'Terminal cleared.\n';
    notifyListeners();
  }
  
  void toggleNotebookMode() {
    _isNotebookMode = !_isNotebookMode;
    notifyListeners();
  }
}

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WorkspaceState(),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.purpleAccent),
              SizedBox(width: 8),
              Text('Gemini Nexus Notebook'),
            ],
          ),
          backgroundColor: Color(0xFF2D2D2D),
          actions: [
            Consumer<WorkspaceState>(
              builder: (context, state, _) => Row(
                children: [
                  Text(
                    state.isNotebookMode ? '📚 Notebook Mode' : '💻 Code Mode',
                    style: TextStyle(fontSize: 14),
                  ),
                  Switch(
                    value: state.isNotebookMode,
                    onChanged: (_) => state.toggleNotebookMode(),
                    activeColor: Colors.purpleAccent,
                  ),
                ],
              ),
            ),
            SizedBox(width: 16),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  // PDF Viewer (Left - 2 flex)
                  Expanded(
                    flex: 2,
                    child: PdfViewerPane(),
                  ),
                  
                  VerticalDivider(width: 1, color: Colors.grey[800]),
                  
                  // Code Editor (Center - 3 flex)
                  Expanded(
                    flex: 3,
                    child: CodeEditorPane(),
                  ),
                  
                  VerticalDivider(width: 1, color: Colors.grey[800]),
                  
                  // AI Sidebar (Right - 2 flex)
                  Expanded(
                    flex: 2,
                    child: AiSidebarPane(),
                  ),
                ],
              ),
            ),
            
            Divider(height: 1, color: Colors.grey[800]),
            
            // Terminal (Bottom - 1 flex)
            Expanded(
              flex: 1,
              child: TerminalPane(),
            ),
          ],
        ),
      ),
    );
  }
}