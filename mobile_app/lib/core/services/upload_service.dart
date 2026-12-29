import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'picked_upload.dart';

class UploadFailure implements Exception {
  const UploadFailure(this.code);
  final String code;
}

class UploadPage {
  const UploadPage(this.page, this.text, [this.method = 'text']);
  final int page;
  final String text;
  final String method;
  factory UploadPage.fromJson(Map<String, dynamic> map) => UploadPage(
    map['page'] as int,
    map['text'] as String,
    map['method'] as String? ?? 'text',
  );
}

class ExtractedTerm {
  const ExtractedTerm(this.id, this.page, this.excerpt);
  final String id, excerpt;
  final int page;
  factory ExtractedTerm.fromJson(Map<String, dynamic> map) => ExtractedTerm(
    map['id'] as String,
    map['page'] as int,
    map['excerpt'] as String,
  );
}

class ExtractedDocument {
  ExtractedDocument.fromJson(Map<String, dynamic> map)
    : pages = (map['pages'] as List)
          .map(
            (row) => UploadPage.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(),
      terms = (map['terms'] as List)
          .map(
            (row) =>
                ExtractedTerm.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(),
      truncated = map['truncated'] as bool,
      pageCount = map['page_count'] as int,
      warnings = (map['warnings'] as List? ?? []).whereType<String>().toList();
  final List<UploadPage> pages;
  final List<ExtractedTerm> terms;
  final bool truncated;
  final int pageCount;
  final List<String> warnings;
}

class UploadService {
  static Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw const UploadFailure('request_failed');
    }
    if (response.statusCode != 200) {
      final detail = data['detail'];
      throw UploadFailure(detail is String ? detail : 'request_failed');
    }
    return data;
  }

  static Future<ExtractedDocument> extract(
    PickedUpload file,
    String purpose,
    String language,
  ) async {
    if (file.bytes.length > maxUploadBytes)
      throw const UploadFailure('invalid_size');
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/api/v1/uploads/extract'),
    );
    request.fields.addAll({'purpose': purpose, 'language': language});
    request.files.add(
      http.MultipartFile.fromBytes('file', file.bytes, filename: file.name),
    );
    final response = await (() async => http.Response.fromStream(
      await request.send(),
    ))().timeout(const Duration(seconds: 65));
    return ExtractedDocument.fromJson(_decode(response));
  }

  static Future<String> explain(
    String excerpt,
    String language, {
    required bool consent,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/api/v1/uploads/explain'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'excerpt': excerpt,
            'language': language,
            'consent': consent,
          }),
        )
        .timeout(const Duration(seconds: 35));
    return _decode(response)['explanation'] as String;
  }
}
