# LIBRA PDF-matching revision

This version revisits the Flutter UI against the final gold, navy, and ivory LIBRA reference PDFs. It does not use complete PDF pages or screenshots as backgrounds. Cards, text, inputs, and navigation remain Flutter widgets.

- **App-wide:** local Inter fonts, a serif welcome headline, circular back/action controls, five student navigation tabs, ivory background, rounded white cards, and gold pill controls.
- **Welcome and account:** book artwork and page hierarchy, login field order, password controls and provider buttons, profile membership card and account menu, notifications and empty state, support and contact forms.
- **Library:** dark feature banner, image-led Home tiles, two-column Explore collection, Book Details with a fixed navy borrow bar, review layouts, loan and reservation forms with sticky action areas, reading history metrics, and receipt-style confirmations.
- **Events, branches, and fines:** event art and cards, tickets and cancellation, branch cards and maps, red KHQR preview header, and demo receipt layouts.

The supplied mockup dates, names, balances, totals, ratings, and queue promises are not hardcoded to look like live values. Live app records and status messages can change the content and height of a screen. Device status bars and home indicators are supplied by the OS. The reservation switch is represented as an enabled notification policy rather than a setting that is not saved. Sample QR graphics are deliberately non-scannable, payment is simulated, map directions are illustrative, and email reset and Apple/Google authentication are not configured. These are intentional functional differences, not pixel-match bugs.

Six reference screens were not uploaded: Sign Up, Settings, Support Message Success, Saved Books, Reviews & Ratings, and Review Submitted. Those use the same widgets and colors, but exact visual fidelity cannot be checked without the originals.

The test suite renders screens at the reference size, 430 × 932 logical pixels, with sample responses; representative renders were compared with the PDFs. This is not an assertion of pixel-perfect identity or a native-device verification. To reproduce the sample render check:

```bash
cd mobile
flutter test test/screen_check_test.dart
```

For optional PNG output on your computer, pass `--dart-define=LIBRA_CAPTURE_REVIEW=true` and an absolute directory under your account with `--dart-define=LIBRA_REVIEW_DIR=<directory>`.
