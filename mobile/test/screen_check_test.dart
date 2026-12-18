import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libra/api.dart';
import 'package:libra/main.dart';

const sampleBooks = <J>[
  {
    'id': 17,
    'title': 'The Midnight Library',
    'author': 'Matt Haig',
    'description': 'A new chapter. A world of possibility.',
    'category': 'Fiction',
    'availableCopies': 4
  },
  {
    'id': 18,
    'title': 'The Nightingale',
    'author': 'Kristin Hannah',
    'category': 'Fiction',
    'availableCopies': 2
  },
  {
    'id': 2,
    'title': 'Atomic Habits',
    'author': 'James Clear',
    'description':
        'Atomic Habits offers a proven system for building better habits and breaking bad ones. Small changes, practiced consistently, can lead to remarkable outcomes. This book shows how to create a system that works for you, not against you.',
    'category': 'Self Development',
    'availableCopies': 6
  },
  {
    'id': 19,
    'title': 'The Song of Achilles',
    'author': 'Madeline Miller',
    'category': 'Fiction',
    'availableCopies': 3
  },
  {
    'id': 20,
    'title': 'The Power',
    'author': 'Naomi Alderman',
    'category': 'Fiction',
    'availableCopies': 3
  },
];
const member = <String, dynamic>{
  'name': 'Kim',
  'email': 'student@example.com',
  'role': 'STUDENT',
  'memberId': 'LIB-2026-001'
};
const loan = <String, dynamic>{
  'id': 102,
  'title': 'Atomic Habits',
  'author': 'James Clear',
  'bookId': 2,
  'status': 'BORROWED',
  'dueDate': '2026-10-23',
  'createdAt': '2026-10-16'
};
const reserve = <String, dynamic>{
  'id': 205,
  'title': 'The Psychology of Money',
  'author': 'Morgan Housel',
  'bookId': 10,
  'status': 'RESERVED',
  'createdAt': '2026-10-16'
};
const ready = <String, dynamic>{
  'id': 205,
  'title': 'Deep Work',
  'author': 'Cal Newport',
  'bookId': 6,
  'status': 'READY',
  'createdAt': '2026-10-16'
};
const returned = <String, dynamic>{
  'id': 208,
  'title': 'The Alchemist',
  'author': 'Paulo Coelho',
  'bookId': 1,
  'status': 'RETURNED',
  'returnDate': '2026-10-18',
  'dueDate': '2026-10-20'
};
const review = <String, dynamic>{
  'id': 221,
  'bookId': 2,
  'bookTitle': 'Atomic Habits',
  'title': 'A Life-Changing Read',
  'author': 'Sample Reader',
  'rating': 5,
  'comment': 'Small steps, made refreshingly practical.',
  'createdAt': '2026-10-16'
};
const event = <String, dynamic>{
  'id': 1,
  'title': 'Reading Festival 2026',
  'description': 'A day of reading, discovery, and community at Main Library.',
  'eventDate': '2027-02-03',
  'location': 'Main Library'
};
const branch = <String, dynamic>{
  'name': 'Main Library',
  'address': 'Sample location',
  'hours': 'Mon–Sat · 8 AM–6 PM'
};
const payment = <String, dynamic>{
  'id': 102,
  'title': 'Clean Code',
  'amount': 3,
  'sampleId': 1
};
const capture = bool.fromEnvironment('LIBRA_CAPTURE_REVIEW');
const output = String.fromEnvironment('LIBRA_REVIEW_DIR',
    defaultValue: '/tmp/libra-v2-actual');

void main() {
  testWidgets('All LIBRA screens render at the PDF reference frame size',
      (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('Inter');
      for (final w in [400, 500, 600, 700, 800, 900]) {
        font.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
      }
      await font.load();
      final serif = FontLoader('LibraSerif')
        ..addFont(rootBundle.load('assets/fonts/LibraSerif-Bold.ttf'));
      await serif.load();
      if (capture) {
        final icons = FontLoader('MaterialIcons');
        icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await icons.load();
      }
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    tester.view.padding = const FakeViewPadding(top: 53, bottom: 20);
    tester.view.viewPadding = const FakeViewPadding(top: 53, bottom: 20);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    final api = Api(client: MockClient((r) async {
      final path = r.url.path;
      final dynamic payload;
      if (path.endsWith('/profile'))
        payload = member;
      else if (path.endsWith('/books/2'))
        payload = sampleBooks[2];
      else if (path.endsWith('/books'))
        payload = sampleBooks;
      else if (path.endsWith('/loans'))
        payload = [
          loan,
          reserve,
          ready,
          returned,
          if (path.contains('/staff/'))
            {
              ...loan,
              'id': 108,
              'status': 'PENDING',
              'studentName': 'Sample Reader'
            }
        ];
      else if (path.endsWith('/saved-books'))
        payload = [sampleBooks[2]];
      else if (path.endsWith('/events') ||
          path.endsWith('/events/registrations'))
        payload = [event];
      else if (path.endsWith('/reviews') || path.endsWith('/reviews/mine'))
        payload = [review];
      else if (path.endsWith('/notifications'))
        payload = [
          {
            'id': 1,
            'title': 'Book Borrowed Successfully',
            'message': 'Your request was approved.',
            'createdAt': '2026-10-16',
            'read': false
          }
        ];
      else if (path.endsWith('/staff/summary'))
        payload = {'pending': 1, 'totalBooks': 20};
      else
        payload = {'message': 'Not found'};
      return http.Response.bytes(utf8.encode(jsonEncode(payload)), 200);
    }));
    const boundary = ValueKey('capture');
    await tester
        .pumpWidget(RepaintBoundary(key: boundary, child: Libra(api: api)));
    await tester.pumpAndSettle();
    final a = tester.state<AppState>(find.byType(App));
    final registry = <String, J>{
      'welcome': {},
      'login': {},
      'join': {},
      'forgot': {},
      'email': {'email': 'student@example.com'},
      'reset': {},
      'resetok': {},
      'home': {},
      'explore': {},
      'book': sampleBooks[2],
      'borrow': sampleBooks[2],
      'borrowok': {...loan, 'status': 'PENDING'},
      'books': {},
      'return': loan,
      'returnok': {...loan, 'status': 'RETURN_REQUESTED'},
      'reserve': reserve,
      'reserveok': reserve,
      'reservations': {},
      'cancelres': reserve,
      'cancelresok': {...reserve, 'status': 'CANCELED'},
      'pickup': ready,
      'pickupqr': ready,
      'history': {},
      'saved': {},
      'notices': {},
      'profile': {},
      'settings': {},
      'editprofile': member,
      'change': {},
      'changeok': {},
      'support': {},
      'contact': {},
      'supportok': {'id': 11},
      'rules': {},
      'locations': {},
      'branch': branch,
      'directions': branch,
      'reviews': sampleBooks[2],
      'myreviews': {},
      'review': sampleBooks[2],
      'editreview': review,
      'delreview': review,
      'reviewok': review,
      'delreviewok': review,
      'events': {},
      'myevents': {},
      'event': event,
      'registered': event,
      'eventreg': event,
      'eventregok': event,
      'eventcancel': event,
      'eventcancelok': event,
      'ticket': event,
      'share': event,
      'fines': {},
      'pay': payment,
      'verify': payment,
      'paid': payment,
      'receipt': payment,
      'payments': {},
      'staff': {},
      'inventory': {},
      'queue': {}
    };
    const comparison = {
      'welcome',
      'login',
      'home',
      'explore',
      'book',
      'borrow',
      'return',
      'books',
      'reserve',
      'reservations',
      'history',
      'myreviews',
      'review',
      'profile',
      'notices',
      'events',
      'pay',
      'receipt'
    };
    for (final e in registry.entries) {
      final signedOut = [
        'welcome',
        'login',
        'join',
        'forgot',
        'email',
        'reset',
        'resetok'
      ].contains(e.key);
      final librarian = ['staff', 'inventory', 'queue'].contains(e.key);
      a.user = signedOut
          ? null
          : librarian
              ? {...member, 'role': 'LIBRARIAN'}
              : member;
      a.open('welcome', {}, true);
      const tabs = {'home', 'explore', 'events', 'books', 'profile', 'staff'};
      if (e.key != 'welcome') a.open(e.key, e.value, tabs.contains(e.key));
      if (capture) {
        await tester.runAsync(() async {
          for (final name in [
            'atomic-habits',
            'the-midnight-library',
            'the-nightingale',
            'the-alchemist',
            'deep-work',
            'clean-code',
            'song-of-achilles',
            'the-power',
            'psychology-of-money',
            'library-festival',
            'main-library',
            'digital-workshop'
          ]) {
            await precacheImage(AssetImage('assets/$name.jpg'), a.context);
          }
          await precacheImage(
              const AssetImage('assets/welcome-books.png'), a.context);
        });
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${e.key} at 430 × 932');
      expect(find.byType(Scaffold), findsOneWidget, reason: e.key);
      if (e.key == 'welcome') {
        expect(find.text('Get Started').hitTestable(), findsOneWidget);
        expect(find.textContaining('Already have an account?').hitTestable(),
            findsOneWidget);
      }
      if (e.key == 'book') {
        expect(find.text('About This Book').hitTestable(), findsOneWidget);
        expect(tester.getRect(find.text('Borrow Book')).top, greaterThan(760));
      }
      if (capture && comparison.contains(e.key)) {
        await tester.runAsync(() async {
          final d = Directory(output);
          await d.create(recursive: true);
          final rb =
              tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
          final im = await rb.toImage();
          final png = await im.toByteData(format: ui.ImageByteFormat.png);
          await File('${d.path}/${e.key}.png')
              .writeAsBytes(png!.buffer.asUint8List());
          im.dispose();
        });
      }
    }
    expect(registry.length, greaterThanOrEqualTo(60));
  });
}
