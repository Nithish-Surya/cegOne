import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ceg_one/features/announcement/data/announcement_api.dart';

void main() {
  test('admin session is sent when deleting an announcement', () async {
    final api = AnnouncementApi(
      client: MockClient((request) async {
        if (request.url.path == '/api/admin/login') {
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {
            'username': 'staff',
            'password': 'a-long-password',
          });
          return http.Response(
            jsonEncode({'token': 'session-token', 'username': 'staff'}),
            200,
          );
        }

        expect(request.method, 'DELETE');
        expect(request.url.path, '/api/announcements/announcement-id');
        expect(request.headers['Authorization'], 'Bearer session-token');
        return http.Response('', 204);
      }),
    );
    addTearDown(api.close);

    await api.login(username: 'staff', password: 'a-long-password');
    expect(api.isAuthenticated, isTrue);
    expect(api.adminUsername, 'staff');

    await api.deleteAnnouncement('announcement-id');
    api.logout();
    expect(api.isAuthenticated, isFalse);
  });
}
