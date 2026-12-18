import 'package:flutter/material.dart';
import 'api.dart';

const bg = Color(0xfff9f7f2),
    paper = Colors.white,
    gold = Color(0xffd4af37),
    navy = Color(0xff14213d),
    sub = Color(0xff6b7280),
    line = Color(0xffece9e0),
    sand = Color(0xfff0efe9),
    green = Color(0xff16724c),
    mint = Color(0xffe4f6eb),
    alert = Color(0xffbb272c),
    rose = Color(0xfffce9e6);
String s(J row, String key, [String otherwise = '']) =>
    row[key]?.toString() ?? otherwise;
int n(J row, String key) => int.tryParse(s(row, key)) ?? 0;
const months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
String date(Object? raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '');
  return d == null ? '—' : '${months[d.month - 1]} ${d.day}, ${d.year}';
}

String cutName(String x) =>
    x.trim().isEmpty ? 'Reader' : x.trim().split(RegExp(r'\s+')).first;
String label(String status) => switch (status) {
      'PENDING' => 'Awaiting approval',
      'RESERVED' => 'Waitlisted',
      'READY' => 'Ready for pickup',
      'BORROWED' => 'Borrowed',
      'RETURN_REQUESTED' => 'Return pending',
      'RETURNED' => 'Returned',
      'DECLINED' => 'Rejected',
      'CANCELED' => 'Cancelled',
      _ => status,
    };
int overdue(J l) {
  final d = DateTime.tryParse(s(l, 'dueDate'));
  final now = DateTime.now();
  if (d == null || !['BORROWED', 'RETURN_REQUESTED'].contains(s(l, 'status')))
    return 0;
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  return days > 0 ? days : 0;
}

String money(num v) => '\$${v.toStringAsFixed(2)}';

class Gap extends StatelessWidget {
  const Gap([this.height = 14]);
  final double height;
  @override
  Widget build(BuildContext c) => SizedBox(height: height);
}

class CardBox extends StatelessWidget {
  const CardBox(
    this.child, {
    this.color = paper,
    this.pad = 15,
    this.radius = 19,
    super.key,
  });
  final Widget child;
  final Color color;
  final double pad, radius;
  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: color == paper
              ? Border.all(color: const Color(0xffe5e7eb))
              : null,
          boxShadow: color == paper
              ? [
                  const BoxShadow(
                    color: Color(0x10101d36),
                    blurRadius: 9,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(type: MaterialType.transparency, child: child),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {this.color = navy, this.fill = sand, super.key});
  final String text;
  final Color color, fill;
  @override
  Widget build(BuildContext c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Text(
          text,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      );
}

class Head extends StatelessWidget {
  const Head(this.title, [this.subtitle = '']);
  final String title, subtitle;
  @override
  Widget build(BuildContext c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -.7,
              height: 1.06,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const Gap(5),
            Text(
              subtitle,
              style: const TextStyle(color: sub, fontSize: 13, height: 1.45),
            ),
          ],
        ],
      );
}

Widget fullButton(
  String text,
  VoidCallback? action, {
  bool danger = false,
  bool outline = false,
}) =>
    SizedBox(
      width: double.infinity,
      height: 48,
      child: outline
          ? OutlinedButton(onPressed: action, child: Text(text))
          : FilledButton(
              onPressed: action,
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: alert,
                      foregroundColor: Colors.white,
                    )
                  : null,
              child: Text(text),
            ),
    );
Widget blockTitle(String title, {String? action, VoidCallback? tap}) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          if (action != null) TextButton(onPressed: tap, child: Text(action)),
        ],
      ),
    );
Widget rows(List<(String, String)> pairs) => Column(
      children: [
        for (final (k, v) in pairs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child:
                      Text(k, style: const TextStyle(color: sub, fontSize: 13)),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    v,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
Widget note(IconData icon, String text, {bool warning = false}) => CardBox(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: warning ? alert : navy, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: warning ? alert : sub,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
      color: warning ? rose : sand,
    );
Widget art(String path, {BoxFit fit = BoxFit.cover, Widget? fallback}) =>
    Image.asset(
      'assets/$path',
      fit: fit,
      errorBuilder: (_, __, ___) =>
          fallback ??
          const ColoredBox(
            color: sand,
            child: Center(
              child: Icon(Icons.auto_stories_outlined, color: navy),
            ),
          ),
    );
String coverName(J b) {
  final title = s(b, 'title', s(b, 'bookTitle')).toLowerCase();
  const table = {
    'atomic habits': 'atomic-habits',
    'the nightingale': 'the-nightingale',
    'the midnight library': 'the-midnight-library',
    'deep work': 'deep-work',
    'clean code': 'clean-code',
    'the alchemist': 'the-alchemist',
    'the psychology of money': 'psychology-of-money',
    'the song of achilles': 'song-of-achilles',
    'the power': 'the-power',
  };
  return (table[title] ?? '').isEmpty ? '' : '${table[title]}.jpg';
}

class Cover extends StatelessWidget {
  const Cover(this.book, {this.w = 66, this.h = 88, super.key});
  final J book;
  final double w, h;
  @override
  Widget build(BuildContext c) {
    final title = s(book, 'title', s(book, 'bookTitle'));
    final fallback = Container(
      color: navy,
      padding: const EdgeInsets.all(7),
      alignment: Alignment.center,
      child: Text(
        title,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: w > 90 ? 15 : 10,
          color: gold,
          letterSpacing: .4,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    return SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: coverName(book).isEmpty
            ? fallback
            : art(coverName(book), fallback: fallback),
      ),
    );
  }
}

ThemeData libraTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        primary: navy,
        surface: paper,
      ),
      textTheme: ThemeData.light().textTheme.apply(
            fontFamily: 'Inter',
            bodyColor: navy,
            displayColor: navy,
          ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500))),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: navy,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: navy,
          fontWeight: FontWeight.w800,
          fontSize: 20,
          fontFamily: 'Inter',
        ),
        scrolledUnderElevation: 0,
        toolbarHeight: 61,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: navy,
          textStyle:
              const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(side: const BorderSide(color: gold)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xffe5e7eb)),
        ),
      ),
    );

Widget roundIcon(IconData icon, String tooltip, VoidCallback? onTap,
        {Color fill = sand}) =>
    SizedBox.square(
        dimension: 44,
        child: IconButton(
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.standard,
            tooltip: tooltip,
            style: IconButton.styleFrom(
                backgroundColor: fill,
                foregroundColor: navy,
                shape: const CircleBorder()),
            onPressed: onTap,
            icon: Icon(icon, size: 20)));

Widget actionDock(Widget content, {Color color = paper}) => Material(
    color: color,
    child: SafeArea(
        top: false,
        child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: color == navy ? navy : line))),
            child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 530),
                    child: content)))));

class MetricTile extends StatelessWidget {
  const MetricTile(this.label, this.value, {this.color = paper, super.key});
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => CardBox(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            maxLines: 2,
            style: const TextStyle(color: sub, fontSize: 11, height: 1.15)),
        const Gap(5),
        Text(value,
            style: const TextStyle(
                fontSize: 21, fontWeight: FontWeight.w800, height: 1)),
      ]),
      color: color,
      pad: 11,
      radius: 14);
}

Widget cardHeading(String value) => Text(value,
    style: const TextStyle(
        fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -.28));
