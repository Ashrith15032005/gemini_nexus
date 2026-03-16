import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Thrown when the backend returns a non-200 response or the network fails.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  const ApiException({this.statusCode, required this.message});
  @override
  String toString() => statusCode != null
      ? 'API Error $statusCode: $message'
      : 'API Error: $message';
}

class ApiService {
  /// Override with --dart-define=API_BASE_URL=https://... at build time,
  /// or just change the defaultValue for local dev.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const _defaultTimeout  = Duration(seconds: 30);
  static const _uploadTimeout   = Duration(seconds: 60);
  static const _autocompleteOut = Duration(seconds: 5);

  // ── helpers ──────────────────────────────────────────────────────────────

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> get _json => {'Content-Type': 'application/json'};

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = _defaultTimeout,
  }) async {
    try {
      final response = await http
          .post(_uri(path), headers: _json, body: jsonEncode(body))
          .timeout(timeout);
      return _parse(response);
    } on TimeoutException {
      throw const ApiException(message: 'Request timed out. Is the backend running?');
    } on Exception catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  Map<String, dynamic> _parse(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      return jsonDecode(r.body) as Map<String, dynamic>;
    }
    // Try to extract FastAPI "detail" field
    try {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      final detail = body['detail']?.toString() ?? r.body;
      throw ApiException(statusCode: r.statusCode, message: detail);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(statusCode: r.statusCode, message: r.body);
    }
  }

  // ── health ───────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> health() async {
    try {
      final response = await http
          .get(_uri('/health'))
          .timeout(_defaultTimeout);
      return _parse(response);
    } on TimeoutException {
      throw const ApiException(message: 'Health check timed out. Is the backend running?');
    } on Exception catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  // ── PDF ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> uploadPdf(
    Uint8List pdfBytes,
    String filename,
  ) async {
    try {
      final request = http.MultipartRequest('POST', _uri('/upload-pdf'))
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          pdfBytes,
          filename: filename,
        ));

      final streamed = await request.send().timeout(_uploadTimeout);
      final body = await streamed.stream.bytesToString();

      if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        return {
          'message':     data['message'] ?? 'Uploaded',
          'total_pages': data['total_pages'] ?? 0,
          'filename':    data['filename'] ?? filename,
        };
      }
      throw ApiException(
        statusCode: streamed.statusCode,
        message: 'Upload failed: $body',
      );
    } on TimeoutException {
      throw const ApiException(message: 'Upload timed out.');
    } on Exception catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Upload error: $e');
    }
  }

  Future<void> setCurrentPage(int page) async {
    try {
      await _post('/set-page', {'page_number': page});
    } catch (e) {
      debugPrint('setCurrentPage error: $e');
    }
  }

  Future<String> summarizePage(int page) async {
    final r = await _post('/summarize-page', {'page_number': page});
    return r['summary'] as String? ?? '';
  }

  // ── student ──────────────────────────────────────────────────────────────

  Future<String> tutorChat(
    String message, {
    String codeContext = '',
    int? pageNumber,
  }) async {
    final body = <String, dynamic>{
      'message': message,
      'code_context': codeContext,
      if (pageNumber != null) 'page_number': pageNumber,
    };
    final r = await _post('/tutor-chat', body);
    return r['response'] as String? ?? '';
  }

  Future<Map<String, dynamic>> explainWithCode(
    String concept,
    int pageNumber,
  ) =>
      _post('/explain-with-code', {
        'concept': concept,
        'page_number': pageNumber,
      });

  // ── engineer ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> analyzeCodeLine({
    required String selectedCode,
    required int lineNumber,
    required String fullCode,
  }) =>
      _post('/analyze-line', {
        'selected_code': selectedCode,
        'line_number':   lineNumber,
        'full_code':     fullCode,
      });

  Future<Map<String, dynamic>> analyzeCodeFlow({required String fullCode}) =>
      _post('/analyze-code-flow', {'full_code': fullCode});

  Future<Map<String, dynamic>> impactAnalysis({
    required int lineNumber,
    required String fullCode,
  }) =>
      _post('/impact-analysis', {
        'line_number': lineNumber,
        'full_code':   fullCode,
      });

  Future<String> autocomplete({
    required String codeBefore,
    required String codeAfter,
  }) async {
    try {
      final r = await _post(
        '/autocomplete',
        {'code_before': codeBefore, 'code_after': codeAfter},
        timeout: _autocompleteOut,
      );
      return r['completion'] as String? ?? '';
    } catch (_) {
      return ''; // fail silently for autocomplete
    }
  }

  Future<Map<String, dynamic>> executeCode(String code) =>
      _post('/execute-code', {'code': code});

  Future<String> fixError(String code, String errorMessage) async {
    final r = await _post('/fix-error', {
      'code':          code,
      'error_message': errorMessage,
    });
    return r['fix'] as String? ?? '';
  }

  Future<String> scanWhiteboard(Uint8List imageBytes) async {
    try {
      final request = http.MultipartRequest('POST', _uri('/scan-whiteboard'))
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: 'whiteboard.jpg',
        ));

      final streamed = await request.send().timeout(_defaultTimeout);
      final body     = await streamed.stream.bytesToString();
      final data     = jsonDecode(body) as Map<String, dynamic>;
      return data['generated_code'] as String? ?? '';
    } on TimeoutException {
      throw const ApiException(message: 'Whiteboard scan timed out.');
    } on Exception catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Scan error: $e');
    }
  }
}
