import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  Future<Map<String, dynamic>> uploadPdf(Uint8List pdfBytes, String filename) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload-pdf'));
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        pdfBytes,
        filename: filename,
      ));
      
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var json = jsonDecode(responseData);
      return {
        'message': json['message'],
        'total_pages': json['total_pages'] ?? 0,
        'filename': json['filename'],
      };
    } catch (e) {
      return {
        'message': 'Error uploading PDF: $e',
        'total_pages': 0,
        'filename': filename,
      };
    }
  }
  
  Future<void> setCurrentPage(int pageNumber) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/set-page'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'page_number': pageNumber}),
      );
    } catch (e) {
      print('Error setting page: $e');
    }
  }
  
  Future<String> summarizePage(int pageNumber) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/summarize-page'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'page_number': pageNumber}),
      );
      
      var json = jsonDecode(response.body);
      return json['summary'];
    } catch (e) {
      return 'Error: $e';
    }
  }
  
  Future<Map<String, dynamic>> analyzeCodeLine({
    required String selectedCode,
    required int lineNumber,
    required String fullCode,
    String thinkingLevel = 'high',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze-line'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'selected_code': selectedCode,
          'line_number': lineNumber,
          'full_code': fullCode,
          'thinking_level': thinkingLevel,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': e.toString()};
    }
  }
  
  Future<Map<String, dynamic>> analyzeCodeFlow({
    required String fullCode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze-code-flow'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_code': fullCode,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': e.toString()};
    }
  }
  
  Future<String> tutorChat(String message, {String codeContext = '', int? pageNumber}) async {
    try {
      final Map<String, dynamic> requestBody = {
        'message': message,
        'code_context': codeContext,
      };
      
      // Add page number if provided
      if (pageNumber != null) {
        requestBody['page_number'] = pageNumber;
      }
      
      final response = await http.post(
        Uri.parse('$baseUrl/tutor-chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      var json = jsonDecode(response.body);
      return json['response'];
    } catch (e) {
      return 'Error: $e';
    }
  }
  
  Future<Map<String, dynamic>> executeCode(String code, {String language = 'python'}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/execute-code'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': code,
          'language': language,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'error': 'Execution failed: $e'};
    }
  }
  
  Future<String> fixError(String code, String errorMessage) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/fix-error'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': code,
          'error_message': errorMessage,
        }),
      );
      
      var json = jsonDecode(response.body);
      return json['fix'];
    } catch (e) {
      return 'Error getting fix: $e';
    }
  }
  
  Future<String> scanWhiteboard(Uint8List imageBytes) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/scan-whiteboard'));
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: 'whiteboard.jpg',
      ));
      
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var json = jsonDecode(responseData);
      return json['generated_code'];
    } catch (e) {
      return 'Error scanning whiteboard: $e';
    }
  }
}