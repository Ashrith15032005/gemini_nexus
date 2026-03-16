import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class AiSidebarPane extends StatefulWidget {
  const AiSidebarPane({super.key});
  @override
  State<AiSidebarPane> createState() => _AiSidebarPaneState();
}

class _AiSidebarPaneState extends State<AiSidebarPane> {
  final TextEditingController _chatInput = TextEditingController();
  final ScrollController      _scroll    = ScrollController();
  final FocusNode             _focusNode = FocusNode();
  final List<_ChatMsg>        _messages  = [];
  bool   _isAnalyzing = false;
  bool   _isLoading   = false;
  String _analysis    = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<WorkspaceState>(context, listen: false)
          .addListener(_onStateChange);
    });
  }

  void _onStateChange() {
    final state = Provider.of<WorkspaceState>(context, listen: false);

    if (state.shouldTriggerAnalysis && !_isAnalyzing) {
      _runAnalysis();
    }
    if (state.analysisMessage.isNotEmpty) {
      setState(() => _analysis = state.analysisMessage);
      state.clearAnalysisMessage();
    }
  }

  @override
  void dispose() {
    try {
      Provider.of<WorkspaceState>(context, listen: false)
          .removeListener(_onStateChange);
    } catch (_) {}
    _chatInput.dispose();
    _scroll.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Analysis ──────────────────────────────────────────────────────────────

  Future<void> _runAnalysis() async {
    final state = Provider.of<WorkspaceState>(context, listen: false);

    if (state.selectedCode.isEmpty) {
      setState(() => _analysis = '_No code selected._\n\nSelect a line in the editor, then click **Analyze Selection**.');
      state.analysisDone();
      return;
    }

    setState(() { _isAnalyzing = true; _analysis = ''; });

    try {
      final result = await state.apiService.analyzeCodeLine(
        selectedCode: state.selectedCode,
        lineNumber:   state.selectedLine,
        fullCode:     state.currentCode,
      );

      final text = result['analysis']?.toString()
          ?? result['error']?.toString()
          ?? result['detail']?.toString()
          ?? 'Unexpected response.';

      setState(() => _analysis = text);
    } catch (e) {
      setState(() => _analysis = '**Error:** $e\n\nMake sure the backend is running:\n```\ncd backend && python main.py\n```');
    } finally {
      setState(() => _isAnalyzing = false);
      state.analysisDone();
    }
  }

  Future<void> _analyzeFlow() async {
    final state = Provider.of<WorkspaceState>(context, listen: false);
    setState(() { _isAnalyzing = true; _analysis = ''; });
    try {
      final result = await state.apiService.analyzeCodeFlow(fullCode: state.currentCode);
      setState(() => _analysis = result['analysis']?.toString() ?? '');
    } catch (e) {
      setState(() => _analysis = '**Error:** $e');
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  // ── Chat ──────────────────────────────────────────────────────────────────

  Future<void> _sendMessage() async {
    final text = _chatInput.text.trim();
    if (text.isEmpty) return;

    final state = Provider.of<WorkspaceState>(context, listen: false);
    _chatInput.clear();

    setState(() {
      _messages.add(_ChatMsg.user(text));
      _messages.add(_ChatMsg.loading());
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final response = await state.apiService.tutorChat(
        text,
        codeContext: state.currentCode,
      );
      setState(() {
        _messages.removeLast();
        _messages.add(_ChatMsg.assistant(response));
      });
    } catch (e) {
      setState(() {
        _messages.removeLast();
        _messages.add(_ChatMsg.assistant('**Error:** $e'));
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) => Column(
        children: [
          _PanelHeader(isStudent: state.isStudentMode),
          const Divider(height: 1, thickness: 0.5, color: NxColors.border),
          Expanded(
            child: state.isStudentMode
                ? _buildChatArea()
                : _buildAnalysisArea(state),
          ),
          const Divider(height: 1, thickness: 0.5, color: NxColors.border),
          _buildInputBar(state),
        ],
      ),
    );
  }

  // ── Analysis area ─────────────────────────────────────────────────────────

  Widget _buildAnalysisArea(WorkspaceState state) {
    return Column(
      children: [
        // Quick-action bar
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: _ActionBtn(
                  icon: Icons.auto_awesome_rounded,
                  label: state.isAnalyzing ? 'Analyzing…' : 'Analyze Selection',
                  color: NxColors.violet,
                  loading: state.isAnalyzing,
                  onTap: state.isAnalyzing ? null : _runAnalysis,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ActionBtn(
                  icon: Icons.account_tree_rounded,
                  label: 'Code Flow',
                  color: NxColors.teal,
                  loading: false,
                  onTap: state.isAnalyzing ? null : _analyzeFlow,
                ),
              ),
            ],
          ),
        ),

        // Result
        Expanded(
          child: _isAnalyzing
              ? const _LoadingView(label: 'Analysing code…')
              : _analysis.isEmpty
                  ? const _EmptyAnalysis()
                  : _AnalysisResult(
                      markdown: _analysis,
                      onCopy: () => Clipboard.setData(ClipboardData(text: _analysis)),
                    ),
        ),
      ],
    );
  }

  // ── Chat area ─────────────────────────────────────────────────────────────

  Widget _buildChatArea() {
    if (_messages.isEmpty) return const _EmptyChat();
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(10),
      itemCount: _messages.length,
      itemBuilder: (ctx, i) => _ChatBubble(msg: _messages[i]),
    );
  }

  // ── Input bar ─────────────────────────────────────────────────────────────

  Widget _buildInputBar(WorkspaceState state) {
    return Container(
      color: NxColors.bg1,
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _chatInput,
              focusNode: _focusNode,
              minLines: 1,
              maxLines: 4,
              style: GoogleFonts.inter(fontSize: 13, color: NxColors.textPrimary),
              decoration: InputDecoration(
                hintText: state.isStudentMode
                    ? 'Ask the AI tutor…'
                    : 'Ask about your code…',
                isDense: true,
              ),
              onSubmitted: (_) {
                _sendMessage();
                _focusNode.requestFocus();
              },
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: (_isLoading || _isAnalyzing) ? null : _sendMessage,
            borderRadius: BorderRadius.circular(6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: (_isLoading || _isAnalyzing)
                    ? NxColors.bg3
                    : NxColors.teal.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (_isLoading || _isAnalyzing)
                      ? NxColors.border
                      : NxColors.teal.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: (_isLoading || _isAnalyzing)
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 1.5, color: NxColors.textMuted),
                    )
                  : const Icon(Icons.send_rounded, size: 14, color: NxColors.teal),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _PanelHeader extends StatelessWidget {
  final bool isStudent;
  const _PanelHeader({required this.isStudent});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      color: NxColors.bg1,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(
            isStudent ? Icons.school_rounded : Icons.analytics_rounded,
            size: 14,
            color: isStudent ? NxColors.teal : NxColors.violet,
          ),
          const SizedBox(width: 7),
          Text(
            isStudent ? 'AI Tutor' : 'Code Analysis',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: NxColors.textPrimary),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: NxColors.teal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Gemini 2.5',
              style: GoogleFonts.inter(fontSize: 10, color: NxColors.teal, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool loading;
  final VoidCallback? onTap;
  const _ActionBtn({required this.icon, required this.label, required this.color, required this.loading, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: onTap != null ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: onTap != null ? 0.25 : 0.1), width: 0.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5, color: color))
            else
              Icon(icon, size: 13, color: onTap != null ? color : NxColors.textHint),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12, fontWeight: FontWeight.w500,
                color: onTap != null ? color : NxColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  final String label;
  const _LoadingView({required this.label});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28, height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: NxColors.teal.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 14),
          Text(label, style: GoogleFonts.inter(fontSize: 13, color: NxColors.textMuted)),
        ],
      ),
    );
  }
}

class _EmptyAnalysis extends StatelessWidget {
  const _EmptyAnalysis();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: NxColors.bg2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NxColors.border, width: 0.5),
              ),
              child: const Icon(Icons.auto_awesome_rounded, size: 22, color: NxColors.textHint),
            ),
            const SizedBox(height: 14),
            Text('Select code to analyse',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: NxColors.textMuted)),
            const SizedBox(height: 6),
            Text(
              'Click on a line in the editor,\nthen press Analyze Selection',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: NxColors.textHint, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: NxColors.teal.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NxColors.teal.withValues(alpha: 0.2), width: 0.5),
              ),
              child: const Icon(Icons.school_rounded, size: 22, color: NxColors.teal),
            ),
            const SizedBox(height: 14),
            Text('AI Tutor ready',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: NxColors.textMuted)),
            const SizedBox(height: 6),
            Text(
              'Ask anything about your PDF\nor the code you\'re writing',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: NxColors.textHint, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalysisResult extends StatelessWidget {
  final String markdown;
  final VoidCallback onCopy;
  const _AnalysisResult({required this.markdown, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 36),
          child: MarkdownBody(
            data: markdown,
            styleSheet: _mdSheet(),
            selectable: true,
          ),
        ),
        Positioned(
          bottom: 8, right: 8,
          child: Tooltip(
            message: 'Copy',
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: NxColors.bg2,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: NxColors.border, width: 0.5),
                ),
                child: const Icon(Icons.copy_rounded, size: 12, color: NxColors.textMuted),
              ),
            ),
          ),
        ),
      ],
    );
  }

  MarkdownStyleSheet _mdSheet() => MarkdownStyleSheet(
    p:      GoogleFonts.inter(fontSize: 13, height: 1.6, color: NxColors.textPrimary),
    h2:     GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: NxColors.textPrimary),
    h3:     GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: NxColors.violet),
    strong: GoogleFonts.inter(fontWeight: FontWeight.w600, color: NxColors.textPrimary),
    em:     GoogleFonts.inter(color: NxColors.textMuted, fontStyle: FontStyle.italic),
    code:   GoogleFonts.jetBrainsMono(
      fontSize: 12,
      backgroundColor: NxColors.bg2,
      color: const Color(0xFF79C0FF),
    ),
    codeblockDecoration: BoxDecoration(
      color: NxColors.bg2,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: NxColors.border, width: 0.5),
    ),
    blockquoteDecoration: BoxDecoration(
      border: Border(left: BorderSide(color: NxColors.teal.withValues(alpha: 0.5), width: 3)),
      color: NxColors.teal.withValues(alpha: 0.05),
    ),
    listBullet: GoogleFonts.inter(fontSize: 13, color: NxColors.teal),
  );
}

class _ChatBubble extends StatelessWidget {
  final _ChatMsg msg;
  const _ChatBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    if (msg.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24, height: 24,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: NxColors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.bolt, size: 12, color: NxColors.teal),
            ),
            const _TypingDots(),
          ],
        ),
      );
    }

    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 24, height: 24,
              margin: const EdgeInsets.only(right: 8, top: 2),
              decoration: BoxDecoration(
                color: NxColors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: NxColors.teal.withValues(alpha: 0.2), width: 0.5),
              ),
              child: const Icon(Icons.bolt, size: 12, color: NxColors.teal),
            ),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isUser ? NxColors.violet.withValues(alpha: 0.15) : NxColors.bg2,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isUser ? 10 : 2),
                  topRight: Radius.circular(isUser ? 2 : 10),
                  bottomLeft: const Radius.circular(10),
                  bottomRight: const Radius.circular(10),
                ),
                border: Border.all(
                  color: isUser
                      ? NxColors.violet.withValues(alpha: 0.3)
                      : NxColors.border,
                  width: 0.5,
                ),
              ),
              child: isUser
                  ? Text(msg.text,
                      style: GoogleFonts.inter(fontSize: 13, color: NxColors.textPrimary, height: 1.5))
                  : MarkdownBody(
                      data: msg.text,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet(
                        p: GoogleFonts.inter(fontSize: 13, height: 1.5, color: NxColors.textPrimary),
                        code: GoogleFonts.jetBrainsMono(fontSize: 12, backgroundColor: NxColors.bg1, color: const Color(0xFF79C0FF)),
                        codeblockDecoration: BoxDecoration(color: NxColors.bg1, borderRadius: BorderRadius.circular(6)),
                        strong: GoogleFonts.inter(fontWeight: FontWeight.w600, color: NxColors.textPrimary),
                      ),
                    ),
            ),
          ),
          if (isUser) ...[
            Container(
              width: 24, height: 24,
              margin: const EdgeInsets.only(left: 8, top: 2),
              decoration: BoxDecoration(
                color: NxColors.violet.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: NxColors.violet.withValues(alpha: 0.2), width: 0.5),
              ),
              child: const Icon(Icons.person_rounded, size: 12, color: NxColors.violet),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with TickerProviderStateMixin {
  late final List<AnimationController> _ctls;

  @override
  void initState() {
    super.initState();
    _ctls = List.generate(3, (i) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true, period: Duration(milliseconds: 1000 + i * 150)));
  }

  @override
  void dispose() {
    for (final c in _ctls) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _ctls.map((c) => FadeTransition(
        opacity: c,
        child: Container(
          width: 6, height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: const BoxDecoration(color: NxColors.teal, shape: BoxShape.circle),
        ),
      )).toList(),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _ChatMsg {
  final String text;
  final bool isUser;
  final bool isLoading;
  final DateTime ts;

  _ChatMsg._({required this.text, required this.isUser, required this.isLoading})
      : ts = DateTime.now();

  factory _ChatMsg.user(String text)      => _ChatMsg._(text: text, isUser: true,  isLoading: false);
  factory _ChatMsg.assistant(String text) => _ChatMsg._(text: text, isUser: false, isLoading: false);
  factory _ChatMsg.loading()              => _ChatMsg._(text: '',   isUser: false, isLoading: true);
}
