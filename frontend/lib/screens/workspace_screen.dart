import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/pdf_viewer_pane.dart';
import '../widgets/code_editor_pane.dart';
import '../widgets/ai_sidebar_pane.dart';
import '../widgets/terminal_pane.dart';
import '../services/api_service.dart';

// ── Color constants used across the workspace ─────────────────────────────────
class NxColors {
  static const bg0         = Color(0xFF0D1117);
  static const bg1         = Color(0xFF161B22);
  static const bg2         = Color(0xFF21262D);
  static const bg3         = Color(0xFF30363D);
  static const teal        = Color(0xFF00E5CC);
  static const tealDim     = Color(0xFF00B4A0);
  static const green       = Color(0xFF3FB950);
  static const red         = Color(0xFFF85149);
  static const amber       = Color(0xFFD29922);
  static const violet      = Color(0xFF8957E5);
  static const textPrimary = Color(0xFFE6EDF3);
  static const textMuted   = Color(0xFF8B949E);
  static const textHint    = Color(0xFF484F58);
  static const border      = Color(0xFF30363D);
}

// ── App-level state ───────────────────────────────────────────────────────────
class WorkspaceState extends ChangeNotifier {
  String _currentCode    = '# Write your Python code here\nprint("Hello from Gemini Nexus!")\n';
  String _terminalOutput = '';
  bool   _isStudentMode  = false;   // false = Engineer, true = Student/Tutor
  bool   _terminalVisible = true;
  String _selectedCode   = '';
  int    _selectedLine   = 0;
  bool   _isAnalyzing    = false;
  bool   _shouldTriggerAnalysis = false;
  String _analysisMessage = '';
  BackendStatus _backendStatus = BackendStatus.unknown;

  final ApiService apiService = ApiService();

  // getters
  String        get currentCode       => _currentCode;
  String        get terminalOutput    => _terminalOutput;
  bool          get isStudentMode     => _isStudentMode;
  bool          get terminalVisible   => _terminalVisible;
  String        get selectedCode      => _selectedCode;
  int           get selectedLine      => _selectedLine;
  bool          get isAnalyzing       => _isAnalyzing;
  bool          get shouldTriggerAnalysis => _shouldTriggerAnalysis;
  String        get analysisMessage   => _analysisMessage;
  BackendStatus get backendStatus     => _backendStatus;

  void updateCode(String code) { _currentCode = code; notifyListeners(); }

  void updateSelection(String code, int line) {
    _selectedCode = code;
    _selectedLine = line;
    notifyListeners();
  }

  void triggerAnalysis() {
    _shouldTriggerAnalysis = true;
    _isAnalyzing = true;
    notifyListeners();
  }

  void analysisDone() {
    _shouldTriggerAnalysis = false;
    _isAnalyzing = false;
    notifyListeners();
  }

  void addAnalysisMessage(String msg) {
    _analysisMessage = msg;
    notifyListeners();
  }

  void clearAnalysisMessage() {
    _analysisMessage = '';
    notifyListeners();
  }

  void appendTerminal(String text) {
    _terminalOutput += text.endsWith('\n') ? text : '$text\n';
    notifyListeners();
  }

  void setTerminalOutput(String text) {
    _terminalOutput = text;
    notifyListeners();
  }

  void clearTerminal() {
    _terminalOutput = '';
    notifyListeners();
  }

  void toggleMode() {
    _isStudentMode = !_isStudentMode;
    notifyListeners();
  }

  void toggleTerminal() {
    _terminalVisible = !_terminalVisible;
    notifyListeners();
  }

  void setBackendStatus(BackendStatus s) {
    _backendStatus = s;
    notifyListeners();
  }

  Future<void> checkBackend() async {
    setBackendStatus(BackendStatus.checking);
    try {
      await apiService.health();
      setBackendStatus(BackendStatus.online);
    } catch (_) {
      setBackendStatus(BackendStatus.offline);
    }
  }
}

enum BackendStatus { unknown, checking, online, offline }

// ── Screen ────────────────────────────────────────────────────────────────────
class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WorkspaceState()..checkBackend(),
      child: const _WorkspaceBody(),
    );
  }
}

class _WorkspaceBody extends StatelessWidget {
  const _WorkspaceBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NxColors.bg0,
      body: Column(
        children: [
          const _TitleBar(),
          const Divider(height: 1, thickness: 0.5, color: NxColors.border),
          const Expanded(child: _MainContent()),
          const _StatusBar(),
        ],
      ),
    );
  }
}

// ── Title Bar ─────────────────────────────────────────────────────────────────
class _TitleBar extends StatelessWidget {
  const _TitleBar();

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) {
        return Container(
          height: 44,
          color: NxColors.bg1,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              // Logo
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: NxColors.teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: NxColors.teal.withValues(alpha: 0.3), width: 0.5),
                ),
                child: const Icon(Icons.bolt, color: NxColors.teal, size: 14),
              ),
              const SizedBox(width: 10),
              Text(
                'Gemini Nexus',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: NxColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'v2.0',
                style: GoogleFonts.inter(fontSize: 10, color: NxColors.textHint),
              ),

              const Spacer(),

              // Mode toggle
              _ModeToggle(
                isStudent: state.isStudentMode,
                onToggle: state.toggleMode,
              ),

              const SizedBox(width: 12),

              // Backend status
              _BackendPill(status: state.backendStatus),

              const SizedBox(width: 8),

              // Refresh backend
              _TitleBarBtn(
                icon: Icons.refresh,
                tooltip: 'Check backend',
                onTap: state.checkBackend,
              ),

              // Toggle terminal
              _TitleBarBtn(
                icon: Icons.terminal,
                tooltip: 'Toggle terminal',
                onTap: state.toggleTerminal,
                active: state.terminalVisible,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModeToggle extends StatelessWidget {
  final bool isStudent;
  final VoidCallback onToggle;
  const _ModeToggle({required this.isStudent, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        height: 28,
        decoration: BoxDecoration(
          color: NxColors.bg2,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: NxColors.border, width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ModeTab(label: 'Engineer', icon: Icons.code, selected: !isStudent, onTap: isStudent ? onToggle : null),
            _ModeTab(label: 'Student',  icon: Icons.school, selected: isStudent, onTap: isStudent ? null : onToggle),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;
  const _ModeTab({required this.label, required this.icon, required this.selected, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? NxColors.teal.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          children: [
            Icon(icon, size: 12, color: selected ? NxColors.teal : NxColors.textMuted),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? NxColors.teal : NxColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackendPill extends StatelessWidget {
  final BackendStatus status;
  const _BackendPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      BackendStatus.online   => (NxColors.green,  'Backend online'),
      BackendStatus.offline  => (NxColors.red,    'Backend offline'),
      BackendStatus.checking => (NxColors.amber,  'Connecting...'),
      BackendStatus.unknown  => (NxColors.textHint,'Backend unknown'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == BackendStatus.checking)
            SizedBox(
              width: 8, height: 8,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: color),
            )
          else
            Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: GoogleFonts.inter(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _TitleBarBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;
  const _TitleBarBtn({required this.icon, required this.tooltip, this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: active ? NxColors.teal.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 14, color: active ? NxColors.teal : NxColors.textMuted),
        ),
      ),
    );
  }
}

// ── Main Content ──────────────────────────────────────────────────────────────
class _MainContent extends StatelessWidget {
  const _MainContent();

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) {
        return Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  // PDF Viewer (left)
                  const Expanded(flex: 22, child: PdfViewerPane()),
                  const VerticalDivider(width: 1, thickness: 0.5, color: NxColors.border),
                  // Code Editor (centre)
                  const Expanded(flex: 30, child: CodeEditorPane()),
                  const VerticalDivider(width: 1, thickness: 0.5, color: NxColors.border),
                  // AI Sidebar (right)
                  const Expanded(flex: 23, child: AiSidebarPane()),
                ],
              ),
            ),

            if (state.terminalVisible) ...[
              const Divider(height: 1, thickness: 0.5, color: NxColors.border),
              const SizedBox(height: 160, child: TerminalPane()),
            ],
          ],
        );
      },
    );
  }
}

// ── Status Bar ────────────────────────────────────────────────────────────────
class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (ctx, state, _) {
        return Container(
          height: 24,
          color: NxColors.teal.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.bolt, size: 10, color: NxColors.teal),
              const SizedBox(width: 4),
              Text(
                'Gemini 2.5 Flash  ·  1M context',
                style: GoogleFonts.inter(fontSize: 11, color: NxColors.teal),
              ),
              const Spacer(),
              if (state.selectedCode.isNotEmpty) ...[
                Text(
                  'Ln ${state.selectedLine}',
                  style: GoogleFonts.inter(fontSize: 11, color: NxColors.textMuted),
                ),
                const SizedBox(width: 16),
              ],
              Text(
                state.isStudentMode ? 'Student Mode' : 'Engineer Mode',
                style: GoogleFonts.inter(fontSize: 11, color: NxColors.textMuted),
              ),
              const SizedBox(width: 16),
              Text(
                'Python 3',
                style: GoogleFonts.inter(fontSize: 11, color: NxColors.textMuted),
              ),
            ],
          ),
        );
      },
    );
  }
}
