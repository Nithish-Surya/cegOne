import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kIsWeb ? 'http://localhost:3000' : 'http://10.0.2.2:3000',
);

class Announcement {
  const Announcement({
    required this.id,
    required this.description,
    required this.pdfFilename,
    required this.createdAt,
  });

  final String id;
  final String description;
  final String pdfFilename;
  final DateTime createdAt;

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      description: json['description'] as String,
      pdfFilename: json['pdfFilename'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class AnnouncementApi {
  AnnouncementApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _adminToken;
  String? _adminUsername;

  bool get isAuthenticated => _adminToken != null;
  String? get adminUsername => _adminUsername;
  Uri get _announcementsUri => _apiUri('api/announcements');
  Uri get _loginUri => _apiUri('api/admin/login');

  Uri pdfUri(String id) =>
      _apiUri('api/announcements/${Uri.encodeComponent(id)}/pdf');

  Future<List<Announcement>> fetchAnnouncements() async {
    final response = await _client.get(_announcementsUri);
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response.body, response.statusCode));
    }

    final json = jsonDecode(response.body);
    if (json is! List) {
      throw const FormatException('Unexpected announcements response.');
    }
    return json.map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Unexpected announcement entry.');
      }
      return Announcement.fromJson(entry);
    }).toList();
  }

  Future<void> uploadAnnouncement({
    required String description,
    required String filename,
    required Uint8List pdfBytes,
  }) async {
    final request = http.MultipartRequest('POST', _announcementsUri)
      ..headers.addAll(_authorizationHeader())
      ..fields['description'] = description
      ..files.add(
        http.MultipartFile.fromBytes('pdf', pdfBytes, filename: filename),
      );

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    _clearSessionIfUnauthorized(response.statusCode);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response.body, response.statusCode));
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await _client.post(
      _loginUri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response.body, response.statusCode));
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic> ||
        json['token'] is! String ||
        json['username'] is! String) {
      throw const FormatException('Unexpected admin login response.');
    }
    _adminToken = json['token'] as String;
    _adminUsername = json['username'] as String;
  }

  Future<void> deleteAnnouncement(String id) async {
    final response = await _client.delete(
      _apiUri('api/announcements/${Uri.encodeComponent(id)}'),
      headers: _authorizationHeader(),
    );
    _clearSessionIfUnauthorized(response.statusCode);
    if (response.statusCode != 204) {
      throw Exception(_errorMessage(response.body, response.statusCode));
    }
  }

  void logout() {
    _adminToken = null;
    _adminUsername = null;
  }

  void close() => _client.close();

  Map<String, String> _authorizationHeader() {
    final token = _adminToken;
    if (token == null) throw StateError('Sign in to an admin account first.');
    return {'Authorization': 'Bearer $token'};
  }

  void _clearSessionIfUnauthorized(int statusCode) {
    if (statusCode == 401) logout();
  }

  Uri _apiUri(String path) {
    final baseUrl = _apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$baseUrl/$path');
  }

  String _errorMessage(String body, int statusCode) {
    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic> &&
          json['error'] is String &&
          (json['error'] as String).isNotEmpty) {
        return json['error'] as String;
      }
    } on FormatException {
      // Use the HTTP status if the server response is not JSON.
    }
    return 'Server returned $statusCode.';
  }
}
