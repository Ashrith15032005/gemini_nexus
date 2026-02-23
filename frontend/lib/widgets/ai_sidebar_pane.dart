import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class AiSidebarPane extends StatefulWidget {
  const AiSidebarPane({Key? key}) : super(key: key);

  @override
  State<AiSidebarPane> createState() => _AiSidebarPaneState();
}

class _AiSidebarPaneState extends State<AiSidebarPane> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isAnalyzing = false;
  String _currentAnalysis = '';

  @override
  void initState() {
    super.initState();
    // Listen to WorkspaceState changes after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<WorkspaceState>(context, listen: false);
      state.addListener(_onStateChanged);
    });
  }

  void _onStateChanged() {
    final state = Provider.of<WorkspaceState>(context, listen: false);

    // Auto-fire analysis when triggerAnalysis() is called from editor
    if (state.shouldTriggerAnalysis && !_isAnalyzing) {
      _analyzeSelectedCode();
    }

    // Display PDF summary messages from PDF viewer
    if (state.analysisMessage.isNotEmpty) {
      setState(() {
        _currentAnalysis = state.analysisMessage;
      });
      state.clearAnalysisMessage();
    }
  }

  @override
  void dispose() {
    // Remove the listener
    try {
      final state = Provider.of<WorkspaceState>(context, listen: false);
      state.removeListener(_onStateChanged);
    } catch (_) {}
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  void _analyzeSelectedCode() async {
    final state = Provider.of<WorkspaceState>(context, listen: false);

    if (state.selectedCode.isEmpty) {
      setState(() {
        _currentAnalysis = '⚠️ No code selected.\n\nHow to use:\n1. Click on a line in the Code Editor\n2. Drag to select the code you want to analyze\n3. Click "Analyze Selection"';
        _isAnalyzing = false;
      });
      state.analysisDone();
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _currentAnalysis = ''; // Clear previous
    });

    print('🔍 Analyzing: "${state.selectedCode}" on line ${state.selectedLine}');

    try {
      final result = await state.apiService.analyzeCodeLine(
        selectedCode: state.selectedCode,
        lineNumber: state.selectedLine,
        fullCode: state.currentCode,
        thinkingLevel: 'high',
      );

      print('📊 Analysis result: $result');

      // Handle all possible response shapes
      String analysisText = '';

      if (result.containsKey('analysis') && result['analysis'] != null && result['analysis'].toString().isNotEmpty) {
        analysisText = result['analysis'].toString();
      } else if (result.containsKey('error')) {
        analysisText = '❌ Backend error: ${result['error']}';
      } else if (result.containsKey('detail')) {
        analysisText = '❌ Server error: ${result['detail']}';
      } else {
        analysisText = '⚠️ Unexpected response:\n${result.toString()}';
      }

      setState(() {
        _currentAnalysis = analysisText;
        _isAnalyzing = false;
      });
    } catch (e) {
      print('❌ Analysis exception: $e');
      setState(() {
        _currentAnalysis = '❌ Error: $e\n\nMake sure your backend is running:\ncd backend && python main.py';
        _isAnalyzing = false;
      });
    } finally {
      state.analysisDone();
    }
  }

  void _sendMessage() async {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;
    
    final state = Provider.of<WorkspaceState>(context, listen: false);
    
    setState(() {
      _messages.add(ChatMessage(
        text: message,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _chatController.clear();
    });
    
    _scrollToBottom();
    
    // Show loading
    setState(() {
      _messages.add(ChatMessage(
        text: '...',
        isUser: false,
        timestamp: DateTime.now(),
        isLoading: true,
      ));
    });
    
    try {
      final response = await state.apiService.tutorChat(
        message,
        codeContext: state.isNotebookMode ? state.currentCode : '',
      );
      
      setState(() {
        _messages.removeLast(); // Remove loading message
        _messages.add(ChatMessage(
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
      
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages.removeLast();
        _messages.add(ChatMessage(
          text: '❌ Error: $e',
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    }
  }

  void _scrollToBottom() {
    Future.delayed(Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (context, state, _) {
        return Container(
          color: Color(0xFF252526),
          child: Column(
            children: [
              // Header
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFF2D2D2D),
                  border: Border(bottom: BorderSide(color: Colors.grey[800]!)),
                ),
                child: Row(
                  children: [
                    Icon(
                      state.isNotebookMode ? Icons.school : Icons.analytics,
                      color: Colors.purpleAccent,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      state.isNotebookMode ? 'AI Tutor' : 'Code Analysis',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Content area
              Expanded(
                child: state.isNotebookMode
                    ? _buildChatMode()
                    : _buildAnalysisMode(),
              ),
              
              // Input area
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFF2D2D2D),
                  border: Border(top: BorderSide(color: Colors.grey[800]!)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        decoration: InputDecoration(
                          hintText: state.isNotebookMode
                              ? 'Ask the tutor...'
                              : 'Chat with AI...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    SizedBox(width: 8),
                    IconButton(
                      onPressed: _sendMessage,
                      icon: Icon(Icons.send),
                      color: Colors.purpleAccent,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalysisMode() {
    return Column(
      children: [
        // Analyze button - with explicit foreground color
        Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAnalyzing ? null : _analyzeSelectedCode,
              icon: _isAnalyzing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(Icons.auto_awesome, color: Colors.white),
              label: Text(
                _isAnalyzing ? 'Analyzing...' : 'Analyze Selection',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
        
        // Analysis result
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(12),
            child: _isAnalyzing
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 40),
                        CircularProgressIndicator(color: Colors.purpleAccent),
                        SizedBox(height: 20),
                        Text(
                          'Analyzing your code...',
                          style: TextStyle(color: Colors.grey[400], fontSize: 14),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'This may take a few seconds',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : _currentAnalysis.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(height: 40),
                            Icon(Icons.code, size: 48, color: Colors.grey[600]),
                            SizedBox(height: 16),
                            Text(
                              'Select code in the editor',
                              style: TextStyle(color: Colors.grey[500], fontSize: 14),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Then click "Analyze Selection"',
                              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                            ),
                          ],
                        ),
                      )
                    : MarkdownBody(
                        data: _currentAnalysis,
                        styleSheet: MarkdownStyleSheet(
                          p: TextStyle(fontSize: 13, height: 1.5, color: Colors.grey[200]),
                          h2: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          h3: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                          strong: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          code: TextStyle(backgroundColor: Color(0xFF3C3C3C), color: Colors.greenAccent, fontSize: 12),
                        ),
                      ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatMode() {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(12),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildChatMessage(message);
      },
    );
  }

  Widget _buildChatMessage(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: 350),
        decoration: BoxDecoration(
          color: message.isUser ? Colors.deepPurple : Color(0xFF2D2D2D),
          borderRadius: BorderRadius.circular(12),
        ),
        child: message.isLoading
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Thinking...'),
                ],
              )
            : MarkdownBody(
                data: message.text,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(fontSize: 13),
                  code: TextStyle(
                    backgroundColor: Colors.black26,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
      ),
    );
  }

}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isLoading;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isLoading = false,
  });
}