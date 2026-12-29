import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'club_event_model.dart';

class ClubAdminService {
  
  static const String _apiUrl = 'http://10.0.2';

  
  static const bool useMockDatabase = true;

  Future<bool> uploadEventTuple(ClubEvent event) async {
    if (useMockDatabase) {
      
      await Future.delayed(const Duration(seconds: 1));
      debugPrint('--- MOCK PSQL INSERT TUPLE ---');
      debugPrint(jsonEncode(event.toJson()));
      return true;
    }

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(event.toJson()),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error uploading to PostgreSQL backend: $e');
      return false;
    }
  }
}
