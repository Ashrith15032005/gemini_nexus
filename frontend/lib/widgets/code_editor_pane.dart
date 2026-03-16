import 'package:flutter/material.dart';
import 'package:code_text_field/code_text_field.dart';
import 'package:flutter_highlight/themes/vs2015.dart';
import 'package:highlight/languages/python.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class CodeEditorPane extends StatefulWidget {
  const CodeEditorPane({super.key});
  @override
  State<CodeEditorPane> createState() => _CodeEditorPaneState();
}

class _CodeEditorPaneState extends State<CodeEditorPane> {
  late CodeController _controller;
  bool _isRunning = false;

  static const _initialCode =
      '# Gemini Nexus – Engineer Mode\n'
      '# Select any line → click Analyze Selection to get AI insights\n\n'
      'def binary_search(arr: list, target: int) -> int:\n'
      '    """Return the index of target in sorted arr, or -1."""\n'
      '    low, high = 0, len(arr) - 1\n\n'
      '    while low <= high:\n'
      '        mid = (low + high) // 2\n'
      '        if arr[mid] == target:\n'
      '            return mid\n'
      '        elif arr[mid] < target:\n'
      '            low = mid + 1\n'
      '        else:\n'
      '            high = mid - 1\n\n'
      '    return -1\n\n\n'
      'nums = [1, 3, 5, 7, 11, 13, 17, 19, 23]\n'
      'result = binary_search(nums, 13)\n'
      'print(f"Found at index: {result}")  # Expected: 5\n';

  @override
  void initState() {
    super.initState();
    _controller = CodeController(text: _initialCode, language: python);
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    final sel = _controller.selection;
    if (!sel.isCollapsed) {
      final text     = _controller.text;
      final selected = sel.textInside(text).trim();
      if (selected.isNotEmpty) {
        final before     = text.substring(0, sel.start);
        final lineNumber = '\n'.allMatches(before).length + 1;
        Provider.of<WorkspaceState>(context, listen: false)
            .updateSelection(selected, lineNumber);
      }
    }
    Provider.of<WorkspaceState>(context, listen: false)
        .updateCode(_controller.text);
  }

  Future<void> _analyzeSelection() async {
    final state = Provider.of<WorkspaceState>(context, listen: false);
    final sel   = _controller.selection;
    String code = '';
    int line    = 0;

    if (!sel.isCollapsed) {
      code = sel.textInside(_controller.text).trim();
      final before = _controller.text.substring(0, sel.start);
      line = '\n'.allMatches(before).length + 1;
    } else {
      // fall back to current line
      final text   = _controller.text;
      final cursor = sel.baseOffset.clamp(0, text.length);
      final lines  = text.split('\n');
      int chars    = 0;
      for (int i = 0; i < lines.length; i++) {
        chars += lines[i].length + 1;
        if (chars > cursor) { code = lines[i].trim(); line = i + 1; break; }
      }
    }

    if (code.isEmpty) {
      _snack('Select some code first, then click Analyze', color: NxColors.amber);
      return;
    }

    state.updateSelection(code, line);
    state.triggerAnalysis();
    _snack('Analyzing line $line…', color: NxColors.teal);
  }

  Future<void> _runCode() async {
    if (_isRunning) return;
    setState(() => _isRunning = true);
    final state = Provider.of<WorkspaceState>(context, listen: false);
    state.setTerminalOutput('Running...\n');

    try {
      final result = await state.apiService.executeCode(_controller.text);
      if (result['success'] == true) {
        final out = result['output']?.toString() ?? '';
        state.setTerminalOutput(out.isEmpty ? '(no output)' : out);
      } else {
        state.setTerminalOutput('ERROR\n\n${result['error'] ?? 'Unknown error'}');
      }
    } catch (e) {
      state.setTerminalOutput('ERROR: $e');
    } finally {
      if (mounted) setState(() => _isRunning = false);
    }
  }

  void _snack(String msg, {Color color = Colors.white}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter(fontSize: 13)),
      backgroundColor: NxColors.bg2,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildToolbar(),
        const Divider(height: 1, thickness: 0.5, color: NxColors.border),
        Expanded(child: _buildEditor()),
        _buildStatusStrip(),
      ],
    );
  }

  Widget _buildToolbar() {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) => Container(
        height: 40,
        color: NxColors.bg1,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Tab label
            _TabLabel(icon: Icons.code_rounded, label: 'main.py'),
            const Spacer(),

            // Analyze btn
            _ToolbarBtn(
              icon: state.isAnalyzing ? null : Icons.auto_awesome_rounded,
              label: state.isAnalyzing ? 'Analyzing…' : 'Analyze',
              loading: state.isAnalyzing,
              color: NxColors.violet,
              onTap: state.isAnalyzing ? null : _analyzeSelection,
            ),
            const SizedBox(width: 6),

            // Run btn
            _ToolbarBtn(
              icon: _isRunning ? null : Icons.play_arrow_rounded,
              label: _isRunning ? 'Running…' : 'Run',
              loading: _isRunning,
              color: NxColors.green,
              onTap: _isRunning ? null : _runCode,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditor() {
    return Container(
      color: const Color(0xFF0D1117),
      child: SingleChildScrollView(
        child: CodeTheme(
          data: CodeThemeData(styles: {
            ...vs2015Theme,
            'root': const TextStyle(
              backgroundColor: Color(0xFF0D1117),
              color: Color(0xFFE6EDF3),
            ),
          }),
          child: CodeField(
            controller: _controller,
            textStyle: GoogleFonts.jetBrainsMono(
              fontSize: 13.5,
              height: 1.6,
              color: const Color(0xFFE6EDF3),
            ),
            lineNumberStyle: LineNumberStyle(
              width: 48,
              margin: 8,
              textStyle: GoogleFonts.jetBrainsMono(
                fontSize: 12,
                color: NxColors.textHint,
              ),
              background: const Color(0xFF0D1117),
            ),
            background: const Color(0xFF0D1117),
            minLines: 30,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusStrip() {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) => Container(
        height: 24,
        color: NxColors.bg1,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            if (state.selectedCode.isNotEmpty) ...[
              Icon(Icons.check_circle_outline, size: 11, color: NxColors.teal.withValues(alpha: 0.8)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Ln ${state.selectedLine} selected: "${state.selectedCode.length > 60 ? '${state.selectedCode.substring(0, 60)}…' : state.selectedCode}"',
                  style: GoogleFonts.inter(fontSize: 11, color: NxColors.teal.withValues(alpha: 0.8)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ] else ...[
              Icon(Icons.info_outline, size: 11, color: NxColors.textHint),
              const SizedBox(width: 5),
              Text(
                'Select code or place cursor on a line, then click Analyze',
                style: GoogleFonts.inter(fontSize: 11, color: NxColors.textHint),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Small reusable widgets ────────────────────────────────────────────────────

class _TabLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TabLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: NxColors.teal, width: 1.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: NxColors.textMuted),
          const SizedBox(width: 5),
          Text(label, style: GoogleFonts.inter(fontSize: 12, color: NxColors.textPrimary)),
        ],
      ),
    );
  }
}

class _ToolbarBtn extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool loading;
  final Color color;
  final VoidCallback? onTap;
  const _ToolbarBtn({
    this.icon,
    required this.label,
    required this.loading,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: onTap != null ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color.withValues(alpha: onTap != null ? 0.3 : 0.1), width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5, color: color))
            else
              Icon(icon, size: 13, color: onTap != null ? color : NxColors.textHint),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: onTap != null ? color : NxColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
