import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'design.dart';
import 'firebase_options.dart';
import 'profile_photo.dart';

part 'library.dart';
part 'account.dart';
part 'extras.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  runApp(Libra(api: Api()));
}

class Libra extends StatelessWidget {
  const Libra({required this.api, this.photoPicker, super.key});
  final Api api;
  final Future<Uint8List?> Function()? photoPicker;
  @override
  Widget build(BuildContext c) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'LIBRA',
        theme: libraTheme(),
        home: App(api: api, photoPicker: photoPicker),
      );
}

class App extends StatefulWidget {
  const App({required this.api, this.photoPicker, super.key});
  final Api api;
  final Future<Uint8List?> Function()? photoPicker;
  @override
  State<App> createState() => AppState();
}

class RouteData {
  const RouteData(this.key, [this.data = const {}]);
  final String key;
  final J data;
}

abstract class AppShell extends State<App> {
  Api get api => widget.api;
  J? user;
  bool get staff => s(user ?? {}, 'role') == 'LIBRARIAN';
  final routes = <RouteData>[const RouteData('welcome')];
  RouteData get route => routes.last;
  String get p => route.key;
  J get row => route.data;
  bool busy = false;
  String filter = 'All', query = '';
  bool newest = false;
  Timer? debounce;
  final search = TextEditingController();
  late Future<dynamic> future = Future.value(null);
  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Widget screen();
  Widget? stickyFooter() => null;
  String? headerCaption() => null;
  bool get screenBusy => busy;
  Widget? customHeaderAction() => null;
  void open(String key, [J data = const {}, bool reset = false]) {
    if (!mounted) return;
    setState(() {
      if (reset) routes.clear();
      if (routes.isEmpty || routes.last.key != key || data.isNotEmpty)
        routes.add(RouteData(key, data));
      debounce?.cancel();
      filter = 'All';
      query = '';
      search.clear();
      load();
    });
  }

  void back() {
    if (routes.length > 1 && !busy)
      setState(() {
        routes.removeLast();
        filter = 'All';
        query = '';
        search.clear();
        load();
      });
  }

  void replace(String key, [J data = const {}]) {
    if (!mounted) return;
    setState(() {
      routes.removeLast();
      routes.add(RouteData(key, data));
      debounce?.cancel();
      filter = 'All';
      query = '';
      search.clear();
      load();
    });
  }

  void refresh() => setState(load);
  void select(String value) {
    setState(() {
      filter = value;
      load();
    });
  }

  String path(String url, [Map<String, String>? q]) =>
      q == null ? url : '$url?${Uri(queryParameters: q).query}';
  void load() {
    final id = n(row, 'id');
    final cat = filter == 'All' || filter == 'Browse All' ? '' : filter;
    Future<dynamic>? result;
    switch (p) {
      case 'home':
      case 'explore':
      case 'inventory':
        result = api.list(path('/books', {'q': query, 'category': cat}));
        break;
      case 'book':
        result = api.get('/books/$id');
        break;
      case 'books':
      case 'history':
      case 'reservations':
      case 'fines':
        result = api.list('/loans');
        break;
      case 'saved':
        result = api.list('/saved-books');
        break;
      case 'notices':
        result = api.list('/notifications');
        break;
      case 'profile':
        result = staff
            ? api
                .get('/profile')
                .then((member) => <dynamic>[member, <J>[], <J>[]])
            : Future.wait([
                api.get('/profile'),
                api.list('/loans'),
                api.list('/saved-books'),
              ]);
        break;
      case 'reviews':
        result = api.list('/books/$id/reviews');
        break;
      case 'myreviews':
        result = api.list('/reviews/mine');
        break;
      case 'events':
        result = api.list('/events');
        break;
      case 'myevents':
        result = api.list('/events/registrations');
        break;
      case 'staff':
        result = api.get('/staff/summary');
        break;
      case 'support_inbox':
        final status = switch (filter) {
          'Resolved' => 'RESOLVED',
          'All tickets' => '',
          _ => 'OPEN',
        };
        result = api.list(path('/staff/support-tickets', {'status': status}));
        break;
      case 'queue':
        result = api.list('/staff/loans');
        break;
    }
    future = result ?? Future.value(null);
  }

  Future<void> action(Future<void> Function() perform) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await perform();
    } catch (e) {
      message(
        e is ApiError
            ? e.message
            : 'Could not reach Libra. Check the server and try again.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void message(String text) {
    if (mounted)
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
  }

  Widget fetch<T>(Widget Function(T) build) => FutureBuilder<dynamic>(
        future: future,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done)
            return const Padding(
              padding: EdgeInsets.all(35),
              child: Center(child: CircularProgressIndicator()),
            );
          if (snap.hasError)
            return CardBox(
              Column(
                children: [
                  Text(
                    snap.error is ApiError
                        ? (snap.error as ApiError).message
                        : 'Could not reach the library server.',
                  ),
                  TextButton(
                      onPressed: refresh, child: const Text('Try again')),
                ],
              ),
            );
          return build(snap.data as T);
        },
      );
  Widget empty(
    String title,
    String detail, [
    IconData icon = Icons.auto_stories_outlined,
  ]) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 33,
                backgroundColor: sand,
                child: Icon(icon, size: 29, color: navy),
              ),
              const Gap(),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const Gap(7),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: const TextStyle(color: sub, fontSize: 13),
              ),
            ],
          ),
        ),
      );
  Widget chips(
    List<String> choices, {
    String? selected,
    void Function(String)? change,
    bool goldSelected = true,
  }) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final a in choices)
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => (change ?? select)(a),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                        color: a == (selected ?? filter)
                            ? (goldSelected ? gold : navy)
                            : paper,
                        border: Border.all(
                            color: a == (selected ?? filter)
                                ? Colors.transparent
                                : const Color(0xffe5e7eb)),
                        borderRadius: BorderRadius.circular(26)),
                    child: Text(a,
                        style: TextStyle(
                            fontSize: 12,
                            color: a == (selected ?? filter) && !goldSelected
                                ? paper
                                : navy)),
                  ),
                ),
              ),
          ],
        ),
      );
  Widget searchBar(String hint, {void Function(String)? searchAction}) {
    void emit(String v) {
      if (!mounted) return;
      (searchAction ??
          (val) => setState(() {
                query = val;
                load();
              }))(v);
    }

    return TextField(
      controller: search,
      textInputAction: TextInputAction.search,
      onChanged: (v) {
        debounce?.cancel();
        debounce = Timer(const Duration(milliseconds: 320), () => emit(v));
      },
      onSubmitted: (v) {
        debounce?.cancel();
        emit(v);
      },
      decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search, size: 21, color: sub),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: line)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xffe5e7eb))),
          hintStyle: const TextStyle(color: Color(0xff9299a6), fontSize: 14)),
    );
  }

  Widget link(
    String title,
    IconData icon,
    VoidCallback tap, {
    String? detail,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: CardBox(
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 11),
            dense: true,
            leading: Icon(icon, size: 20),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: detail == null ? null : Text(detail),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: tap,
          ),
          pad: 0,
        ),
      );
  Widget success(
    String headline,
    String detail, {
    Widget? card,
    List<(String, String)> data = const [],
    required String btn,
    required VoidCallback go,
    String? alt,
    VoidCallback? altGo,
  }) =>
      Column(
        children: [
          const Gap(12),
          const CircleAvatar(
            radius: 46,
            backgroundColor: gold,
            child: CircleAvatar(
              radius: 34,
              backgroundColor: navy,
              child: Icon(Icons.check_rounded, color: gold, size: 33),
            ),
          ),
          const Gap(19),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const Gap(8),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: sub),
          ),
          if (card != null) ...[const Gap(18), card],
          if (data.isNotEmpty) ...[const Gap(13), CardBox(rows(data))],
          const Gap(18),
          fullButton(btn, go),
          if (alt != null) TextButton(onPressed: altGo, child: Text(alt)),
        ],
      );

  final pageTitles = const {
    'book': 'Book Details',
    'borrow': 'Confirm Borrowing',
    'borrowok': 'Borrow Request',
    'return': 'Return Book',
    'returnok': 'Return Request',
    'reserve': 'Reserve a Book',
    'reserveok': 'Reservation Success',
    'reservations': 'My Reservations',
    'cancelres': 'Cancel Reservation',
    'cancelresok': 'Reservation Cancelled',
    'pickup': 'Book Pickup',
    'pickupqr': 'Pickup QR Code',
    'history': 'Reading History',
    'saved': 'Saved Books',
    'notices': 'Notifications',
    'settings': 'Settings',
    'editprofile': 'Edit Profile',
    'rules': 'Library Rules',
    'locations': 'Library Locations',
    'branch': 'Branch Details',
    'directions': 'Directions',
    'support': 'Help & Support',
    'contact': 'Contact Support',
    'supportok': 'Support Message',
    'support_inbox': 'Support Inbox',
    'forgot': 'Forgot Password',
    'email': 'Check Your Email',
    'reset': 'Create New Password',
    'resetok': 'Password Reset',
    'change': 'Change Password',
    'changeok': 'Password Update',
    'reviews': 'Reviews & Ratings',
    'myreviews': 'My Reviews',
    'review': 'Write a Review',
    'editreview': 'Edit Review',
    'reviewok': 'Review Submitted',
    'delreview': 'Delete Review?',
    'delreviewok': 'Review Deleted',
    'myevents': 'My Events',
    'event': 'Event Details',
    'registered': 'Event Details',
    'eventreg': 'Event Registration',
    'eventregok': 'Registration Success',
    'eventcancel': 'Cancel Registration',
    'eventcancelok': 'Event Cancellation',
    'ticket': 'My Event Ticket',
    'share': 'Share Event Ticket',
    'fines': 'Overdue & Fines',
    'pay': 'Pay Library Fine',
    'verify': 'Payment Verification',
    'paid': 'Payment Successful',
    'receipt': 'Payment Receipt',
    'payments': 'Payment History',
    'inventory': 'Book Management',
    'queue': 'Borrow Requests',
  };
  static const navStudent = [
    ('home', 'Home', Icons.home_outlined),
    ('explore', 'Explore', Icons.explore_outlined),
    ('events', 'Events & News', Icons.calendar_month_outlined),
    ('books', 'My Books', Icons.menu_book_outlined),
    ('profile', 'Profile', Icons.person_outline),
  ];
  static const navStaff = [
    ('staff', 'Home', Icons.home_outlined),
    ('inventory', 'Books', Icons.auto_stories_outlined),
    ('queue', 'Requests', Icons.assignment_outlined),
    ('profile', 'Profile', Icons.person_outline),
  ];
  Widget? navigation() {
    final nav = staff ? navStaff : navStudent;
    final key = nav.any((e) => e.$1 == p)
        ? p
        : switch (p) {
            'saved' ||
            'history' ||
            'reservations' ||
            'fines' ||
            'payments' =>
              'books',
            'notices' => staff ? 'profile' : 'explore',
            'support_inbox' => 'staff',
            'locations' => 'explore',
            'myreviews' || 'support' => 'profile',
            'myevents' => 'events',
            _ => '',
          };
    if (user == null || key.isEmpty) return null;
    return Material(
      color: bg,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: line)),
          ),
          child: Row(
            children: [
              for (final (dest, name, ico) in nav)
                Expanded(
                  child: InkWell(
                    onTap: busy ? null : () => open(dest, {}, true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ico,
                            size: 21,
                            color: dest == key ? const Color(0xff9a7414) : sub,
                          ),
                          const Gap(3),
                          Text(
                            name,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10,
                              color:
                                  dest == key ? const Color(0xff846510) : sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final action = customHeaderAction();
    final title = ['forgot', 'rules', 'fines'].contains(p)
        ? null
        : p == 'email'
            ? 'LIBRA'
            : pageTitles[p];
    final caption = headerCaption();
    final top = p == 'welcome' || title == null && routes.length == 1
        ? null
        : AppBar(
            toolbarHeight: ['login', 'join', 'forgot'].contains(p) ? 45 : 61,
            leadingWidth: 64,
            leading: routes.length > 1
                ? Align(
                    alignment: Alignment.centerRight,
                    child: roundIcon(Icons.arrow_back_rounded, 'Back', back))
                : null,
            automaticallyImplyLeading: false,
            title: title == null
                ? null
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (caption != null) ...[
                      const Gap(4),
                      Text(caption,
                          style: const TextStyle(
                              color: sub,
                              fontSize: 11,
                              fontWeight: FontWeight.w400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)
                    ],
                  ]),
            actions: [
              if (action != null) action,
              if (p == 'notices')
                roundIcon(Icons.settings_outlined, 'Settings',
                    () => open('settings')),
              if (p == 'reservations')
                roundIcon(Icons.notifications_none_rounded, 'Notifications',
                    () => open('notices')),
              if (p == 'book' ||
                  p == 'event' ||
                  p == 'ticket' ||
                  p == 'receipt')
                roundIcon(Icons.ios_share_rounded, 'Copy details',
                    () => copy(s(row, 'title', title ?? 'LIBRA'))),
              const SizedBox(width: 15),
            ],
          );
    return PopScope(
      canPop: routes.length == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        appBar: top,
        backgroundColor: p == 'welcome' ? const Color(0xfffff8f3) : bg,
        bottomNavigationBar: stickyFooter() ?? navigation(),
        body: SafeArea(
          top: top == null,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 570),
                  child: SingleChildScrollView(
                    key: ValueKey(p),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: screen(),
                  ),
                ),
              ),
              if (busy)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2, color: gold),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    message('Copied');
  }
}

class AppState extends AppShell
    with LibraryScreens, AccountScreens, ExtraScreens {
  @override
  Widget? stickyFooter() => libraryBottomBar() ?? extraBottomBar();
  @override
  String? headerCaption() => libraryHeaderCaption() ?? extraHeaderCaption();
  @override
  Widget? customHeaderAction() => libraryHeaderAction();
  @override
  Widget screen() => switch (p) {
        'welcome' ||
        'login' ||
        'join' ||
        'forgot' ||
        'email' ||
        'reset' ||
        'resetok' ||
        'change' ||
        'changeok' ||
        'profile' ||
        'settings' ||
        'editprofile' ||
        'support' ||
        'contact' ||
        'supportok' ||
        'notices' =>
          accountScreen(),
        'events' ||
        'myevents' ||
        'event' ||
        'registered' ||
        'eventreg' ||
        'eventregok' ||
        'eventcancel' ||
        'eventcancelok' ||
        'ticket' ||
        'share' ||
        'locations' ||
        'branch' ||
        'directions' ||
        'rules' ||
        'fines' ||
        'pay' ||
        'verify' ||
        'paid' ||
        'receipt' ||
        'payments' =>
          extraScreen(),
        _ => libraryScreen(),
      };
}

class FormPane extends StatefulWidget {
  const FormPane(this.fields, this.submit, {required this.onSend, super.key});
  final List<(String, String, bool, int)> fields;
  final String submit;
  final void Function(List<String>) onSend;
  @override
  State<FormPane> createState() => _FormPaneState();
}

class _FormPaneState extends State<FormPane> {
  late final controls =
      widget.fields.map((f) => TextEditingController(text: f.$2)).toList();
  final keyForm = GlobalKey<FormState>();
  final show = <int>{};
  @override
  void dispose() {
    for (final x in controls) x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: keyForm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < widget.fields.length; i++) ...[
              Text(
                widget.fields[i].$1,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const Gap(5),
              TextFormField(
                controller: controls[i],
                maxLines: widget.fields[i].$4,
                obscureText: widget.fields[i].$3 && !show.contains(i),
                keyboardType: widget.fields[i].$1.contains('Email')
                    ? TextInputType.emailAddress
                    : null,
                validator: (v) => widget.fields[i].$1.endsWith('(optional)')
                    ? null
                    : (v ?? '').trim().isEmpty
                        ? 'Required'
                        : null,
                decoration: InputDecoration(
                  hintText: widget.fields[i].$1,
                  suffixIcon: widget.fields[i].$3
                      ? IconButton(
                          tooltip: show.contains(i)
                              ? 'Hide password'
                              : 'Show password',
                          onPressed: () => setState(
                            () =>
                                show.contains(i) ? show.remove(i) : show.add(i),
                          ),
                          icon: Icon(
                            show.contains(i)
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 18,
                          ),
                        )
                      : null,
                ),
              ),
              const Gap(),
            ],
            fullButton(widget.submit, () {
              if (keyForm.currentState!.validate())
                widget.onSend([for (final c in controls) c.text]);
            }),
          ],
        ),
      );
}
