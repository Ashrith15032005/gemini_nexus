import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class TerminalPane extends StatelessWidget {
  const TerminalPane({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) => Column(
        children: [
          _TerminalHeader(onClear: state.clearTerminal),
          const Divider(height: 1, thickness: 0.5, color: NxColors.border),
          Expanded(child: _TerminalOutput(output: state.terminalOutput)),
        ],
      ),
    );
  }
}

class _TerminalHeader extends StatelessWidget {
  final VoidCallback onClear;
  const _TerminalHeader({required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      color: NxColors.bg1,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          // Traffic lights (decorative)
          _Light(color: const Color(0xFFFF5F57)),
          const SizedBox(width: 5),
          _Light(color: const Color(0xFFFFBD2E)),
          const SizedBox(width: 5),
          _Light(color: const Color(0xFF28C840)),
          const SizedBox(width: 10),

          const Icon(Icons.terminal_rounded, size: 12, color: NxColors.green),
          const SizedBox(width: 6),
          Text(
            'Output',
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: NxColors.textMuted),
          ),
          const Spacer(),
          // Clear btn
          Tooltip(
            message: 'Clear',
            child: InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(4),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(Icons.clear_all_rounded, size: 13, color: NxColors.textHint),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Light extends StatelessWidget {
  final Color color;
  const _Light({required this.color});
  @override
  Widget build(BuildContext context) =>
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _TerminalOutput extends StatefulWidget {
  final String output;
  const _TerminalOutput({required this.output});
  @override
  State<_TerminalOutput> createState() => _TerminalOutputState();
}

class _TerminalOutputState extends State<_TerminalOutput> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(_TerminalOutput old) {
    super.didUpdateWidget(old);
    if (widget.output != old.output) _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() { _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D1117),
      child: widget.output.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '# Run your code to see output here',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12, color: NxColors.textHint,
                ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                      widget.output,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 12,
                        height: 1.6,
                        color: _outputColor(widget.output),
                      ),
                    ),
                  ),
                ),
                // Copy button
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Tooltip(
                    message: 'Copy output',
                    child: InkWell(
                      onTap: () => Clipboard.setData(ClipboardData(text: widget.output)),
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: NxColors.bg2,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: NxColors.border, width: 0.5),
                        ),
                        child: const Icon(Icons.copy_rounded, size: 11, color: NxColors.textHint),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Color _outputColor(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('error') || lower.contains('traceback') || lower.contains('exception')) {
      return const Color(0xFFF85149); // red for errors
    }
    if (lower.startsWith('running')) {
      return NxColors.amber;
    }
    return const Color(0xFF7EE787); // green for success output
  }
}
