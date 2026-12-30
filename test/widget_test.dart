// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ceg_one/features/announcement/data/announcement_api.dart';
import 'package:ceg_one/main.dart';

void main() {
  testWidgets('Announcements page provides admin sign-in', (
    WidgetTester tester,
  ) async {
    final api = AnnouncementApi(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        return http.Response(
          jsonEncode([
            {
              'id': 'announcement-id',
              'description': 'Campus notice',
              'pdfFilename': 'notice.pdf',
              'createdAt': '2026-12-30T10:00:00.000Z',
            },
          ]),
          200,
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(CegOneApp(announcementApi: api));
    await tester.tap(find.text('Announcements'));
    await tester.pumpAndSettle();

    expect(find.text('Campus notice'), findsOneWidget);
    expect(find.text('notice.pdf'), findsOneWidget);
    expect(find.byTooltip('Admin sign in'), findsOneWidget);
    expect(find.byTooltip('Delete announcement'), findsNothing);

    await tester.tap(find.byTooltip('Admin sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('signed-in admins can delete an announcement', (
    WidgetTester tester,
  ) async {
    var listRequests = 0;
    final api = AnnouncementApi(
      client: MockClient((request) async {
        if (request.url.path == '/api/admin/login') {
          return http.Response(
            jsonEncode({'token': 'session-token', 'username': 'staff'}),
            200,
          );
        }
        if (request.method == 'DELETE') {
          expect(request.headers['Authorization'], 'Bearer session-token');
          return http.Response('', 204);
        }

        listRequests++;
        return http.Response(
          jsonEncode(
            listRequests == 1
                ? [
                    {
                      'id': 'announcement-id',
                      'description': 'Campus notice',
                      'pdfFilename': 'notice.pdf',
                      'createdAt': '2026-12-30T10:00:00.000Z',
                    },
                  ]
                : [],
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await api.login(username: 'staff', password: 'a-long-password');

    await tester.pumpWidget(CegOneApp(announcementApi: api));
    await tester.tap(find.text('Announcements'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete announcement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('No announcements yet. Pull down to refresh.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Delete announcement'), findsNothing);
  });
}
