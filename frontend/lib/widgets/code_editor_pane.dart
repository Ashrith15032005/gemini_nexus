import 'package:flutter/material.dart';
import 'package:code_text_field/code_text_field.dart';
import 'package:flutter_highlight/themes/monokai-sublime.dart';
import 'package:highlight/languages/python.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class CodeEditorPane extends StatefulWidget {
  const CodeEditorPane({Key? key}) : super(key: key);

  @override
  State<CodeEditorPane> createState() => _CodeEditorPaneState();
}

class _CodeEditorPaneState extends State<CodeEditorPane> {
  late CodeController _controller;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    _controller = CodeController(
      text: '# Write your Python code here\nprint("Hello from Gemini Nexus!")\n',
      language: python,
    );
    // Auto-track selection changes
    _controller.addListener(_onSelectionChanged);
  }

  void _onSelectionChanged() {
    final selection = _controller.selection;
    if (selection.isCollapsed) return;
    final selectedText = selection.textInside(_controller.text).trim();
    if (selectedText.isEmpty) return;
    final textBefore = _controller.text.substring(0, selection.start);
    final lineNumber = '\n'.allMatches(textBefore).length + 1;
    final state = Provider.of<WorkspaceState>(context, listen: false);
    state.updateSelection(selectedText, lineNumber);
  }

  Future<void> _analyzeSelection() async {
    final state = Provider.of<WorkspaceState>(context, listen: false);
    final selection = _controller.selection;
    String codeToAnalyze = '';
    int lineNum = 0;

    // Try to get selected text first
    if (!selection.isCollapsed) {
      codeToAnalyze = selection.textInside(_controller.text).trim();
      final textBefore = _controller.text.substring(0, selection.start);
      lineNum = '\n'.allMatches(textBefore).length + 1;
    } else {
      // Fallback: use the line where cursor is
      final text = _controller.text;
      final cursor = selection.baseOffset.clamp(0, text.length);
      final lines = text.split('\n');
      int charCount = 0;
      for (int i = 0; i < lines.length; i++) {
        charCount += lines[i].length + 1;
        if (charCount > cursor) {
          codeToAnalyze = lines[i].trim();
          lineNum = i + 1;
          break;
        }
      }
    }

    if (codeToAnalyze.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Select some code first, then click Analyze'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Update selection in state and trigger analysis in AI sidebar
    state.updateSelection(codeToAnalyze, lineNum);
    state.triggerAnalysis();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🔍 Analyzing line $lineNum...'),
        backgroundColor: Colors.purple,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _runCode() async {
    setState(() => _isRunning = true);
    final state = Provider.of<WorkspaceState>(context, listen: false);
    state.setTerminalOutput('🔄 Executing code...\n');

    try {
      final result = await state.apiService.executeCode(_controller.text);
      if (result['success'] == true) {
        state.setTerminalOutput('✅ Execution successful!\n\n${result['output']}');
      } else {
        state.setTerminalOutput('❌ Execution failed!\n\n${result['error'] ?? 'Unknown error'}');
      }
    } catch (e) {
      state.setTerminalOutput('❌ Error: $e');
    }

    setState(() => _isRunning = false);
  }

  @override
  void dispose() {
    _controller.removeListener(_onSelectionChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Color(0xFF1E1E1E),
      child: Column(
        children: [
          // Toolbar
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFF2D2D2D),
              border: Border(bottom: BorderSide(color: Colors.grey[800]!)),
            ),
            child: Row(
              children: [
                Icon(Icons.code, color: Colors.blueAccent, size: 20),
                SizedBox(width: 8),
                Text('Code Editor',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                Spacer(),
                Consumer<WorkspaceState>(
                  builder: (context, state, _) => ElevatedButton.icon(
                    onPressed: state.isAnalyzing ? null : _analyzeSelection,
                    icon: state.isAnalyzing
                        ? SizedBox(
                            width: 14, height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Icon(Icons.auto_awesome, size: 16, color: Colors.white),
                    label: Text(
                      state.isAnalyzing ? 'Analyzing...' : 'Analyze Selection',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _isRunning ? null : _runCode,
                  icon: _isRunning
                      ? SizedBox(width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Icon(Icons.play_arrow, size: 18),
                  label: Text(_isRunning ? 'Running...' : 'Run Code'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ),
          ),

          // Code Field
          Expanded(
            child: SingleChildScrollView(
              child: CodeTheme(
                data: CodeThemeData(styles: monokaiSublimeTheme),
                child: CodeField(
                  controller: _controller,
                  textStyle: TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.5),
                  onChanged: (value) {
                    Provider.of<WorkspaceState>(context, listen: false).updateCode(value);
                  },
                ),
              ),
            ),
          ),

          // Status bar
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Colors.black26,
            child: Consumer<WorkspaceState>(
              builder: (context, state, _) => Row(
                children: [
                  Icon(Icons.lightbulb_outline, size: 12, color: Colors.amber),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.selectedCode.isNotEmpty
                          ? '✅ Line ${state.selectedLine}: "${state.selectedCode.length > 50 ? state.selectedCode.substring(0, 50) + "..." : state.selectedCode}" — Click Analyze'
                          : 'Select code or place cursor on a line, then click "Analyze Selection"',
                      style: TextStyle(
                        fontSize: 10,
                        color: state.selectedCode.isNotEmpty ? Colors.greenAccent : Colors.grey[400],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}