import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libra/api.dart';
import 'package:libra/main.dart';

void main() {
  testWidgets('Registration signs in and opens the dashboard',
      (t) async {
    await t.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final requests = <String>[];
    final api = Api(client: MockClient((r) async {
      requests.add(r.url.path);
      if (!r.url.path.contains('/auth/')) return http.Response('[]', 200);
      return http.Response(
          jsonEncode({
            'token': 'test',
            'role': 'STUDENT',
            'name': 'New Reader',
          }),
          200);
    }));
    await t.pumpWidget(Libra(api: api));
    final state = t.state<AppState>(find.byType(App));
    state.open('join');
    await t.pumpAndSettle();
    var fields = find.byType(TextFormField);
    for (final (i, value) in [
      'New Reader',
      'newreader@example.com',
      'ReaderPass123!',
      'ReaderPass123!',
    ].indexed) {
      await t.enterText(fields.at(i), value);
    }
    await t.ensureVisible(find.text('Sign Up').first);
    await t.tap(find.text('Sign Up').first);
    await t.pumpAndSettle();
    expect(api.token, 'test');
    expect(requests, contains('/api/auth/register'));
    expect(requests, isNot(contains('/api/auth/login')));
    expect(state.p, 'home');
  });

  final book = <String, dynamic>{
    'id': 2,
    'title': 'Atomic Habits',
    'author': 'James Clear',
    'category': 'Self Development',
    'availableCopies': 4,
    'totalCopies': 4,
    'isbn': '9780735211292',
    'description': 'A practical guide to building habits.'
  };
  http.Response reply(dynamic data, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(data)), status);
  Future<void> prepare(WidgetTester t, Api api,
      {Future<Uint8List?> Function()? photoPicker}) async {
    await t.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(Libra(api: api, photoPicker: photoPicker));
    final login = find.text('Already have an account? Log In');
    await t.ensureVisible(login);
    await t.tap(login);
    await t.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'reader@example.com');
    await t.enterText(fields.at(1), 'local-test-pass');
    await t.tap(find.text('Log In').first);
    await t.pumpAndSettle();
  }

  testWidgets('Student requests a book and sees its real pending state',
      (t) async {
    var loan = false;
    final api = Api(client: MockClient((r) async {
      if (r.url.path.endsWith('/auth/login'))
        return reply({'token': 'test', 'role': 'STUDENT', 'name': 'Reader'});
      expect(r.headers['authorization'], 'Bearer test');
      if (r.url.path.endsWith('/books')) return reply([book]);
      if (r.url.path.endsWith('/books/2')) return reply(book);
      if (r.url.path.endsWith('/books/2/borrow')) {
        loan = true;
        expect(jsonDecode(r.body)['durationDays'], 7);
        return reply({
          'id': 100,
          'bookId': 2,
          'title': 'Atomic Habits',
          'status': 'PENDING'
        });
      }
      if (r.url.path.endsWith('/loans'))
        return reply(loan
            ? [
                {
                  'id': 100,
                  'bookId': 2,
                  'title': 'Atomic Habits',
                  'status': 'PENDING'
                }
              ]
            : []);
      return reply({'message': 'Not found'}, 404);
    }));
    await prepare(t, api);
    expect(find.text('Good Morning, Reader'), findsOneWidget);
    await t.tap(find.text('Explore'));
    await t.pumpAndSettle();
    final item = find.text('Atomic Habits').last;
    await t.ensureVisible(item);
    await t.tap(item);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Borrow Book'));
    await t.tap(find.text('Borrow Book'));
    await t.pumpAndSettle();
    final check = find.byType(CheckboxListTile);
    await t.ensureVisible(check);
    await t.tap(check);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Confirm Borrow'));
    await t.tap(find.text('Confirm Borrow'));
    await t.pumpAndSettle();
    expect(find.text('Borrow Request Submitted!'), findsOneWidget);
    await t.ensureVisible(find.text('Back to My Books'));
    await t.tap(find.text('Back to My Books'));
    await t.pumpAndSettle();
    expect(find.text('Awaiting approval'), findsOneWidget);
    expect(loan, isTrue);
    expect(t.takeException(), isNull);
  });
  testWidgets('Librarian approves without seeing student navigation',
      (t) async {
    var approved = false;
    final api = Api(client: MockClient((r) async {
      if (r.url.path.endsWith('/auth/login'))
        return reply(
            {'token': 'staff', 'role': 'LIBRARIAN', 'name': 'Librarian'});
      if (r.url.path.endsWith('/staff/summary'))
        return reply({'pending': 1, 'totalBooks': 4});
      if (r.url.path.endsWith('/staff/loans'))
        return reply([
          {
            'id': 8,
            'status': approved ? 'BORROWED' : 'PENDING',
            'studentName': 'Reader',
            'title': 'Atomic Habits',
          }
        ]);
      if (r.url.path.endsWith('/loans/8/approve')) {
        approved = true;
        return reply({'status': 'BORROWED'});
      }
      return reply({'message': 'Not found'}, 404);
    }));
    await prepare(t, api);
    expect(find.text('Library Overview'), findsOneWidget);
    expect(find.text('Explore'), findsNothing);
    await t.tap(find.text('Requests').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Approve'));
    await t.pumpAndSettle();
    expect(approved, isTrue);
    expect(find.text('No requests in this view'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Librarian Profile loads without student-only requests',
      (t) async {
    final paths = <String>[];
    final api = Api(client: MockClient((r) async {
      final path = r.url.path;
      paths.add(path);
      if (path.endsWith('/auth/login')) {
        return reply(
            {'token': 'staff', 'role': 'LIBRARIAN', 'name': 'Library Team'});
      }
      if (path.endsWith('/staff/summary')) return reply({'pending': 1});
      if (path.endsWith('/profile')) {
        return reply({
          'role': 'LIBRARIAN',
          'name': 'Library Team',
          'email': 'librarian@example.com',
          'memberId': 'LIB-00002',
        });
      }
      if (path.endsWith('/saved-books')) {
        return reply(
            {'message': 'This action requires a student account.'}, 403);
      }
      if (path.endsWith('/loans')) return reply([]);
      return reply({'message': 'Not found'}, 404);
    }));
    await prepare(t, api);
    await t.tap(find.text('Profile'));
    await t.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Library Team'), findsOneWidget);
    expect(find.text('This action requires a student account.'), findsNothing);
    expect(find.text('Borrowing History'), findsNothing);
    expect(
        paths.where((p) => p.endsWith('/loans') || p.endsWith('/saved-books')),
        isEmpty);
    await t.tap(find.text('Personal Information'));
    await t.pumpAndSettle();
    expect(find.text('librarian@example.com'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Librarian Help opens staff returns, not student borrowing',
      (t) async {
    final api = Api(client: MockClient((r) async {
      final path = r.url.path;
      if (path.endsWith('/auth/login')) {
        return reply(
            {'token': 'staff', 'role': 'LIBRARIAN', 'name': 'Library Team'});
      }
      if (path.endsWith('/staff/summary')) return reply({'pending': 1});
      if (path.endsWith('/profile')) {
        return reply({
          'role': 'LIBRARIAN',
          'name': 'Library Team',
          'email': 'librarian@example.com'
        });
      }
      if (path.endsWith('/staff/loans')) {
        return reply([
          {
            'id': 3,
            'bookId': 4,
            'title': 'Clean Code',
            'studentName': 'Student Reader',
            'status': 'RETURN_REQUESTED'
          }
        ]);
      }
      return reply({'message': 'Not found'}, 404);
    }));
    await prepare(t, api);
    await t.tap(find.text('Profile'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Help & Support'));
    await t.tap(find.text('Help & Support'));
    await t.pumpAndSettle();
    expect(find.text('Return Books'), findsNothing);
    await t.ensureVisible(find.text('Process Returns'));
    await t.tap(find.text('Process Returns'));
    await t.pumpAndSettle();
    expect(find.text('Confirm Received'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Librarian can resolve and reopen a student support request',
      (t) async {
    var state = 'OPEN';
    Map<String, dynamic> ticket() => {
          'id': 16,
          'author': 'Student Reader',
          'subject': 'A book question',
          'message': 'Can I collect my book tomorrow?',
          'createdAt': '2026-12-18',
          'status': state,
        };
    final api = Api(client: MockClient((r) async {
      final path = r.url.path;
      if (path.endsWith('/auth/login')) {
        return reply(
            {'token': 'staff', 'role': 'LIBRARIAN', 'name': 'Library Team'});
      }
      if (path.endsWith('/staff/summary'))
        return reply({'openSupportTickets': 1});
      if (path.endsWith('/staff/support-tickets')) {
        final filter = r.url.queryParameters['status'];
        return reply(filter == state || filter == '' ? [ticket()] : []);
      }
      if (path.endsWith('/staff/support-tickets/16/status')) {
        expect(r.method, 'POST');
        state = jsonDecode(r.body)['status'] as String;
        return reply(ticket());
      }
      return reply({'message': 'Not found'}, 404);
    }));
    await prepare(t, api);
    final inbox = find.text('Support Inbox');
    await t.ensureVisible(inbox);
    await t.tap(inbox);
    await t.pumpAndSettle();
    expect(find.text('A book question'), findsOneWidget);
    await t.tap(find.text('Mark Resolved'));
    await t.pumpAndSettle();
    expect(state, 'RESOLVED');
    expect(find.text('No open support requests'), findsOneWidget);
    await t.tap(find.text('Resolved'));
    await t.pumpAndSettle();
    expect(find.text('A book question'), findsOneWidget);
    await t.tap(find.text('Reopen'));
    await t.pumpAndSettle();
    expect(state, 'OPEN');
    expect(t.takeException(), isNull);
  });
  for (final role in ['STUDENT', 'LIBRARIAN']) {
    testWidgets('$role saves and removes their own profile photo', (t) async {
      String? photo;
      var putCount = 0;
      final profile = <String, dynamic>{
        'role': role,
        'name': 'Library Member',
        'email': 'member@example.com',
        'memberId': 'LIB-00001'
      };
      final api = Api(client: MockClient((r) async {
        final p = r.url.path;
        if (p.endsWith('/auth/login'))
          return reply({...profile, 'token': 'local-test'});
        if (p.endsWith('/profile')) {
          if (r.method == 'PUT') {
            putCount++;
            final changes = jsonDecode(r.body) as Map<String, dynamic>;
            expect(changes.containsKey('photoData'), isTrue);
            photo = changes['photoData'] as String?;
          }
          return reply({...profile, 'photoData': photo});
        }
        if (p.endsWith('/staff/summary')) return reply({});
        if (p.endsWith('/books') ||
            p.endsWith('/loans') ||
            p.endsWith('/saved-books')) return reply([]);
        return reply({'message': 'Not found'}, 404);
      }));
      await prepare(t, api,
          photoPicker: () async => base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAYAAAAGCAIAAABvrngfAAAAFElEQVR4nGM0TpvJgAqYGDAANYUAiJgBPu0MjIoAAAAASUVORK5CYII='));
      await t.tap(find.text('Profile'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Personal Information'));
      await t.tap(find.text('Personal Information'));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.byTooltip('Choose profile photo'));
        for (var i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await t.pump();
          if (find.text('Remove Photo').evaluate().isNotEmpty) break;
        }
      });
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Save Changes'));
      await t.tap(find.text('Save Changes'));
      await t.pumpAndSettle();
      expect(photo, startsWith('data:image/png;base64,'));
      expect(putCount, 1);
      await t.ensureVisible(find.text('Personal Information'));
      await t.tap(find.text('Personal Information'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove Photo'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Save Changes'));
      await t.tap(find.text('Save Changes'));
      await t.pumpAndSettle();
      expect(photo, isNull);
      expect(putCount, 2);
      expect(t.takeException(), isNull);
    });
  }
  test('API sends UTF-8 request bodies and propagates server messages',
      () async {
    final api = Api(client: MockClient((r) async {
      expect(r.headers['authorization'], 'Bearer x');
      expect(jsonDecode(r.body)['comment'], 'សៀវភៅ');
      return reply({'message': 'Duplicate review'}, 409);
    }))
      ..token = 'x';
    await expectLater(
        api.send('POST', '/books/2/reviews', {'comment': 'សៀវភៅ'}),
        throwsA(isA<ApiError>()
            .having((x) => x.message, 'message', 'Duplicate review')));
  });
}
