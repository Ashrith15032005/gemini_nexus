import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';
import 'dart:typed_data';

class PdfViewerPane extends StatefulWidget {
  const PdfViewerPane({Key? key}) : super(key: key);

  @override
  State<PdfViewerPane> createState() => _PdfViewerPaneState();
}

class _PdfViewerPaneState extends State<PdfViewerPane> {
  Uint8List? _pdfBytes;
  String _status = '';
  bool _isLoading = false;
  int _currentPage = 1;
  int _totalPages = 0;
  final PdfViewerController _pdfController = PdfViewerController();
  
  // Summary feature
  bool _isSummarizing = false;
  String? _currentSummary;
  bool _showSummary = false;

  @override
  void initState() {
    super.initState();
    _pdfController.addListener(_onPageChanged);
  }

  void _onPageChanged() {
    if (_pdfController.pageNumber != _currentPage) {
      setState(() {
        _currentPage = _pdfController.pageNumber;
        _currentSummary = null; // Clear summary when page changes
      });
      
      // Update total pages from controller if available
      if (_pdfController.pageCount > 0 && _totalPages == 0) {
        setState(() {
          _totalPages = _pdfController.pageCount;
        });
      }
      
      // Send page number to backend
      _updateBackendPage();
      
      print('📄 Current page: $_currentPage of $_totalPages');
    }
  }

  Future<void> _updateBackendPage() async {
    try {
      final state = Provider.of<WorkspaceState>(context, listen: false);
      await state.apiService.setCurrentPage(_currentPage);
    } catch (e) {
      print('Error updating page: $e');
    }
  }

  Future<void> _pickAndUploadPdf() async {
    setState(() => _isLoading = true);
    
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.first.bytes != null) {
        final bytes = result.files.first.bytes!;
        final filename = result.files.first.name;
        
        // Display PDF locally
        setState(() {
          _pdfBytes = bytes;
          _status = 'Uploading to Gemini...';
          _totalPages = 0; // Reset, will be set by onDocumentLoaded
        });
        
        // Upload to backend
        final state = Provider.of<WorkspaceState>(context, listen: false);
        final response = await state.apiService.uploadPdf(bytes, filename);
        
        setState(() {
          _status = '✅ $filename uploaded';
          _isLoading = false;
          _currentPage = 1;
        });
        
        // Don't rely on backend page count, use PDF viewer's count
        
      } else {
        setState(() {
          _status = '';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _status = '❌ Upload failed';
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _summarizePage() async {
    if (_pdfBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please upload a PDF first')),
      );
      return;
    }

    setState(() {
      _isSummarizing = true;
    });

    try {
      final state = Provider.of<WorkspaceState>(context, listen: false);
      final summary = await state.apiService.summarizePage(_currentPage);
      
      // Send summary to AI sidebar instead of showing in PDF viewer
      state.addAnalysisMessage('📄 Page $_currentPage Summary:\n\n$summary');
      
      setState(() {
        _isSummarizing = false;
      });
      
      // Show confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Summary displayed in AI sidebar'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      setState(() {
        _isSummarizing = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _goToPage(int page) {
    print('🔄 Attempting to go to page $page (current: $_currentPage, total: $_totalPages)');
    
    if (page < 1 || page > _totalPages) {
      print('❌ Page $page out of range (1-$_totalPages)');
      return;
    }
    
    if (_pdfController.pageCount == 0) {
      print('❌ PDF not loaded yet');
      return;
    }
    
    try {
      _pdfController.jumpToPage(page);
      print('✅ Jumped to page $page');
    } catch (e) {
      print('❌ Error jumping to page: $e');
    }
  }

  @override
  void dispose() {
    _pdfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Color(0xFF252526),
      child: Column(
        children: [
          // Header with controls
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFF2D2D2D),
              border: Border(bottom: BorderSide(color: Colors.grey[800]!)),
            ),
            child: Column(
              children: [
                // Title and Upload button
                Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'PDF Manual',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Spacer(),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _pickAndUploadPdf,
                      icon: _isLoading
                          ? SizedBox(width: 14, height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(Icons.upload_file, size: 16),
                      label: Text(_pdfBytes == null ? 'Upload PDF' : 'Change PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
                
                // Page controls (only show if PDF loaded)
                if (_pdfBytes != null) ...[
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Previous page
                      IconButton(
                        icon: Icon(Icons.chevron_left),
                        onPressed: _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
                        iconSize: 20,
                        padding: EdgeInsets.all(4),
                      ),
                      
                      // Page indicator
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Page $_currentPage${_totalPages > 0 ? ' / $_totalPages' : ''}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                      
                      // Next page
                      IconButton(
                        icon: Icon(Icons.chevron_right),
                        onPressed: _currentPage < _totalPages ? () => _goToPage(_currentPage + 1) : null,
                        iconSize: 20,
                        padding: EdgeInsets.all(4),
                      ),
                      
                      SizedBox(width: 16),
                      
                      // Summarize button
                      ElevatedButton.icon(
                        onPressed: _isSummarizing ? null : _summarizePage,
                        icon: _isSummarizing
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Icon(Icons.auto_awesome, size: 16),
                        label: Text('Summarize'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple[700],
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          
          // Status bar
          if (_status.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: Colors.black26,
              child: Row(
                children: [
                  if (_isLoading)
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  if (_isLoading) SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _status,
                      style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          
          // Main content area - PDF ONLY
          Expanded(
            child: _pdfBytes == null
                ? _buildEmptyState()
                : Container(
                    color: Color(0xFF1E1E1E),
                    child: _isLoading
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Loading PDF...', style: TextStyle(color: Colors.grey[400])),
                              ],
                            ),
                          )
                        : Stack(
                            children: [
                              SfPdfViewer.memory(
                                _pdfBytes!,
                                controller: _pdfController,
                                canShowScrollHead: true,
                                canShowScrollStatus: true,
                                enableDoubleTapZooming: true,
                                pageSpacing: 4,
                                onDocumentLoaded: (PdfDocumentLoadedDetails details) {
                                  setState(() {
                                    _totalPages = details.document.pages.count;
                                    _isLoading = false;
                                  });
                                  print('✅ PDF loaded: $_totalPages pages');
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('PDF loaded! $_totalPages pages ready'),
                                      backgroundColor: Colors.green,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                onPageChanged: (PdfPageChangedDetails details) {
                                  print('📄 Page changed: ${details.oldPageNumber} → ${details.newPageNumber}');
                                  setState(() {
                                    _currentPage = details.newPageNumber;
                                  });
                                  _updateBackendPage();
                                },
                                onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
                                  print('❌ PDF load failed: ${details.error}');
                                  setState(() {
                                    _isLoading = false;
                                    _status = '❌ Failed to load PDF: ${details.error}';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to load PDF: ${details.error}'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                },
                              ),
                              
                              // Debug overlay (remove after testing)
                              if (_pdfBytes != null && _totalPages == 0)
                                Positioned(
                                  bottom: 20,
                                  left: 20,
                                  child: Container(
                                    padding: EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.8),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'PDF: ${(_pdfBytes!.length / 1024).toStringAsFixed(1)} KB loaded\nWaiting for render...',
                                      style: TextStyle(fontSize: 11, color: Colors.white),
                                    ),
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.upload_file,
            size: 80,
            color: Colors.grey[600],
          ),
          SizedBox(height: 24),
          Text(
            'Upload Your PDF',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[400],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Textbooks, manuals, research papers',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _pickAndUploadPdf,
            icon: Icon(Icons.cloud_upload),
            label: Text('Select PDF File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}