import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'dart:typed_data';
import '../screens/workspace_screen.dart';

class PdfViewerPane extends StatefulWidget {
  const PdfViewerPane({super.key});
  @override
  State<PdfViewerPane> createState() => _PdfViewerPaneState();
}

class _PdfViewerPaneState extends State<PdfViewerPane> {
  Uint8List? _pdfBytes;
  String _filename    = '';
  bool _isUploading   = false;
  bool _isSummarizing = false;
  int  _currentPage   = 1;
  int  _totalPages    = 0;
  final PdfViewerController _pdf = PdfViewerController();

  @override
  void initState() {
    super.initState();
    _pdf.addListener(_onPdfControllerChanged);
  }

  void _onPdfControllerChanged() {
    if (_pdf.pageNumber != _currentPage) {
      setState(() => _currentPage = _pdf.pageNumber);
      _syncPageToBackend();
    }
    if (_pdf.pageCount > 0 && _totalPages == 0) {
      setState(() => _totalPages = _pdf.pageCount);
    }
  }

  Future<void> _syncPageToBackend() async {
    try {
      await Provider.of<WorkspaceState>(context, listen: false)
          .apiService
          .setCurrentPage(_currentPage);
    } catch (_) {}
  }

  Future<void> _pickAndUpload() async {
    setState(() => _isUploading = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null || result.files.first.bytes == null) {
        setState(() => _isUploading = false);
        return;
      }

      final bytes = result.files.first.bytes!;
      final name  = result.files.first.name;

      setState(() { _pdfBytes = bytes; _filename = name; _totalPages = 0; });

      if (!mounted) return;
      await Provider.of<WorkspaceState>(context, listen: false)
          .apiService
          .uploadPdf(bytes, name);

      setState(() { _isUploading = false; _currentPage = 1; });
    } catch (e) {
      setState(() => _isUploading = false);
      if (!mounted) return;
      _snack('Upload failed: $e', isError: true);
    }
  }

  Future<void> _summarizePage() async {
    if (_pdfBytes == null) { _snack('Upload a PDF first'); return; }
    setState(() => _isSummarizing = true);
    try {
      final summary = await Provider.of<WorkspaceState>(context, listen: false)
          .apiService
          .summarizePage(_currentPage);

      if (!mounted) return;
      Provider.of<WorkspaceState>(context, listen: false)
          .addAnalysisMessage('## Page $_currentPage Summary\n\n$summary');

      _snack('Summary sent to AI sidebar');
    } catch (e) {
      _snack('Summarize failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSummarizing = false);
    }
  }

  void _jumpPage(int page) {
    if (page < 1 || page > _totalPages) return;
    try { _pdf.jumpToPage(page); } catch (_) {}
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter(fontSize: 13)),
      backgroundColor: NxColors.bg2,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: isError ? NxColors.red.withValues(alpha: 0.4) : NxColors.teal.withValues(alpha: 0.3)),
      ),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  void dispose() { _pdf.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildToolbar(),
        const Divider(height: 1, thickness: 0.5, color: NxColors.border),
        Expanded(child: _pdfBytes == null ? _buildEmptyState() : _buildViewer()),
      ],
    );
  }

  Widget _buildToolbar() {
    return Container(
      height: 40,
      color: NxColors.bg1,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_rounded, size: 14, color: NxColors.red),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _filename.isEmpty ? 'PDF Viewer' : _filename,
              style: GoogleFonts.inter(fontSize: 12, color: NxColors.textPrimary, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Page controls
          if (_pdfBytes != null) ...[
            _PageNav(
              current: _currentPage,
              total: _totalPages,
              onPrev: _currentPage > 1 ? () => _jumpPage(_currentPage - 1) : null,
              onNext: _currentPage < _totalPages ? () => _jumpPage(_currentPage + 1) : null,
            ),
            const SizedBox(width: 6),
            // Summarize
            _SmallBtn(
              icon: _isSummarizing ? null : Icons.auto_awesome_rounded,
              loading: _isSummarizing,
              color: NxColors.teal,
              tooltip: 'Summarize this page',
              onTap: _isSummarizing ? null : _summarizePage,
            ),
            const SizedBox(width: 4),
          ],

          // Upload
          _SmallBtn(
            icon: _isUploading ? null : Icons.upload_file_rounded,
            loading: _isUploading,
            color: NxColors.violet,
            tooltip: _pdfBytes == null ? 'Upload PDF' : 'Change PDF',
            onTap: _isUploading ? null : _pickAndUpload,
          ),
        ],
      ),
    );
  }

  Widget _buildViewer() {
    return Container(
      color: const Color(0xFF1A1F27),
      child: SfPdfViewer.memory(
        _pdfBytes!,
        controller: _pdf,
        canShowScrollHead: false,
        canShowScrollStatus: false,
        enableDoubleTapZooming: true,
        pageSpacing: 6,
        onDocumentLoaded: (details) {
          setState(() {
            _totalPages = details.document.pages.count;
            _isUploading = false;
          });
        },
        onPageChanged: (details) {
          setState(() => _currentPage = details.newPageNumber);
          _syncPageToBackend();
        },
        onDocumentLoadFailed: (details) {
          _snack('PDF failed to load: ${details.description}', isError: true);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return GestureDetector(
      onTap: _pickAndUpload,
      child: Container(
        color: NxColors.bg0,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: NxColors.bg2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: NxColors.border, width: 0.5),
                ),
                child: const Icon(Icons.upload_file_rounded, size: 26, color: NxColors.textHint),
              ),
              const SizedBox(height: 16),
              Text('Drop or upload a PDF',
                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: NxColors.textMuted)),
              const SizedBox(height: 6),
              Text('Textbooks, manuals, research papers',
                  style: GoogleFonts.inter(fontSize: 12, color: NxColors.textHint)),
              const SizedBox(height: 20),
              InkWell(
                onTap: _pickAndUpload,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: NxColors.violet.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: NxColors.violet.withValues(alpha: 0.3), width: 0.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.upload_file_rounded, size: 14, color: NxColors.violet),
                      const SizedBox(width: 6),
                      Text('Select PDF',
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: NxColors.violet)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _PageNav extends StatelessWidget {
  final int current, total;
  final VoidCallback? onPrev, onNext;
  const _PageNav({required this.current, required this.total, this.onPrev, this.onNext});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NavBtn(icon: Icons.chevron_left, onTap: onPrev),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: NxColors.bg2,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: NxColors.border, width: 0.5),
          ),
          child: Text(
            total > 0 ? '$current / $total' : '$current',
            style: GoogleFonts.inter(fontSize: 11, color: NxColors.textMuted),
          ),
        ),
        _NavBtn(icon: Icons.chevron_right, onTap: onNext),
      ],
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _NavBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 14, color: onTap != null ? NxColors.textMuted : NxColors.textHint),
      ),
    );
  }
}

class _SmallBtn extends StatelessWidget {
  final IconData? icon;
  final bool loading;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;
  const _SmallBtn({this.icon, required this.loading, required this.color, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
          ),
          child: loading
              ? Padding(
                  padding: const EdgeInsets.all(7),
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: color),
                )
              : Icon(icon, size: 14, color: color),
        ),
      ),
    );
  }
}
