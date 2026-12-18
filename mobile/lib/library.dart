part of 'main.dart';

mixin LibraryScreens on AppShell {
  Widget libraryScreen() => switch (p) {
        'home' || 'explore' => fetch<List<J>>(catalogue),
        'book' => fetch<J>(details),
        'borrow' || 'reserve' || 'return' || 'cancelres' => loanForm(),
        'borrowok' ||
        'reserveok' ||
        'returnok' ||
        'cancelresok' =>
          loanSuccess(),
        'books' || 'reservations' || 'history' => fetch<List<J>>(loanList),
        'saved' => fetch<List<J>>(
            (items) => Column(
              children: [
                if (items.isEmpty)
                  empty('No saved books', 'Save a book from its details page.'),
                ...items.map((b) => bookCard(b, tap: () => open('book', b))),
              ],
            ),
          ),
        'pickup' || 'pickupqr' => pickup(),
        'myreviews' || 'reviews' => fetch<List<J>>(reviewList),
        'review' || 'editreview' => reviewForm(),
        'reviewok' || 'delreviewok' => reviewCompletion(),
        'delreview' => deleteReview(),
        'staff' => fetch<J>(staffHome),
        'support_inbox' => staff
            ? fetch<List<J>>(librarianInbox)
            : empty(
                'Librarian access required',
                'Use the student Help & Support page to submit a message.',
                Icons.lock_outline),
        'inventory' => fetch<List<J>>(inventory),
        'editor' => bookEditor(),
        'queue' => fetch<List<J>>(staffQueue),
        _ => empty('Screen unavailable', 'Go back and choose a library tool.'),
      };
  Widget col(List<Widget> c) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: c);
  Widget bookCard(
    J b, {
    VoidCallback? tap,
    List<Widget> controls = const [],
    String? status,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: CardBox(
          InkWell(
            onTap: tap,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Cover(b),
                const SizedBox(width: 12),
                Expanded(
                  child: col([
                    Text(
                      s(b, 'title', s(b, 'bookTitle')),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const Gap(2),
                    Text(
                      s(b, 'author'),
                      style: const TextStyle(color: sub, fontSize: 12),
                    ),
                    if (status != null) ...[
                      const Gap(6),
                      Tag(
                        status,
                        fill: status.toLowerCase().contains('overdue')
                            ? rose
                            : sand,
                      ),
                    ],
                    ...controls,
                  ]),
                ),
              ],
            ),
          ),
        ),
      );
  final Set<int> goldSaved = {};
  bool loanConsent = false;
  final reviewEditorKey = GlobalKey<_ReviewFieldsState>();
  final int libraryDays = 7;

  String? libraryHeaderCaption() => switch (p) {
        'reserve' => 'Join the waitlist for your next read',
        'cancelres' => 'Please review before cancelling',
        'pickupqr' => 'Present this card to library staff',
        'review' || 'editreview' => 'Share your reading experience',
        'delreview' => 'Please confirm your decision',
        _ => null,
      };
  Widget? libraryHeaderAction() {
    if (p != 'book' || staff) return null;
    final id = n(row, 'id');
    return Padding(
        padding: const EdgeInsets.only(right: 7),
        child: roundIcon(
            goldSaved.contains(id)
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            'Save book',
            () => action(() async {
                  final old = goldSaved.contains(id);
                  await api.send(old ? 'DELETE' : 'POST', '/saved-books/$id');
                  if (!mounted) return;
                  setState(
                      () => old ? goldSaved.remove(id) : goldSaved.add(id));
                  message(
                      old ? 'Book removed from Saved Books.' : 'Book saved.');
                })));
  }

  Widget? libraryBottomBar() {
    if (p == 'book' && !staff) {
      return FutureBuilder<dynamic>(
          future: future,
          builder: (c, ss) {
            if (!ss.hasData || ss.data is! J) return const SizedBox.shrink();
            final b = ss.data as J, available = n(b, 'availableCopies') > 0;
            return actionDock(
                Row(children: [
                  Expanded(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(
                            available
                                ? 'Borrow for 7 days'
                                : 'Reserve this book',
                            style: const TextStyle(color: paper, fontSize: 15)),
                        const Gap(3),
                        Text(available ? 'Available now' : 'Join the waitlist',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ])),
                  FilledButton(
                      onPressed: busy
                          ? null
                          : () {
                              loanConsent = false;
                              open(available ? 'borrow' : 'reserve', b);
                            },
                      child: Text(available ? 'Borrow Book' : 'Reserve Book')),
                ]),
                color: navy);
          });
    }
    if (p == 'review' || p == 'editreview') {
      return actionDock(Column(mainAxisSize: MainAxisSize.min, children: [
        fullButton(p == 'editreview' ? 'Save Changes' : 'Submit Review',
            busy ? null : () => reviewEditorKey.currentState?.submit()),
        SizedBox(
            height: 34,
            child: TextButton(onPressed: back, child: const Text('Cancel'))),
      ]));
    }
    if (!['borrow', 'return', 'reserve'].contains(p)) return null;
    final label = p == 'borrow'
        ? 'Confirm Borrow'
        : p == 'return'
            ? 'Request Return'
            : 'Confirm Reservation';
    return actionDock(Column(mainAxisSize: MainAxisSize.min, children: [
      fullButton(
          label, busy || p != 'reserve' && !loanConsent ? null : commitLoan),
      SizedBox(
          height: 34,
          child: TextButton(onPressed: back, child: const Text('Cancel'))),
    ]));
  }

  Widget catalogue(List<J> b) {
    final home = p == 'home';
    final map = {for (final x in b) s(x, 'title'): x};
    const choices = [
      'The Nightingale',
      'Atomic Habits',
      'The Song of Achilles',
      'The Power'
    ];
    final first = [
      for (final key in choices)
        if (map.containsKey(key)) map[key]!,
      ...b.where((x) =>
          !choices.contains(s(x, 'title')) &&
          s(x, 'title') != 'The Midnight Library')
    ];
    final defaultShelf = query.isEmpty && filter == 'All';
    final list = newest
        ? ([...b]..sort((a, c) => n(c, 'id').compareTo(n(a, 'id'))))
        : defaultShelf
            ? first
            : b;
    final featured = map['The Midnight Library'] ?? b.firstOrNull;
    return col([
      Row(children: [
        Expanded(
            child: home
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text('Good Morning, ${cutName(s(user ?? {}, 'name'))}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.6,
                                height: 1.12)),
                        const Gap(5),
                        const Text('Your next chapter awaits.',
                            style: TextStyle(color: sub, fontSize: 13)),
                      ])
                : const Head('Explore Books')),
        roundIcon(Icons.notifications_none_rounded, 'Notifications',
            () => open('notices')),
        if (home) ...[
          const SizedBox(width: 10),
          roundIcon(Icons.person_outline_rounded, 'Profile',
              () => open('profile', {}, true),
              fill: gold)
        ],
      ]),
      const Gap(16),
      searchBar('Search books, authors...'),
      if (!home) ...[
        const Gap(11),
        Wrap(spacing: 10, children: [
          smallPill('Filters', () => showCatalogueFilters(),
              fill: gold, icon: Icons.tune_rounded),
          smallPill(newest ? 'Sort: Newest' : 'Sort: Popular',
              () => setState(() => newest = !newest),
              fill: paper),
        ]),
      ],
      const Gap(10),
      chips([
        'All',
        'Fiction',
        'Technology',
        'Science',
        home ? 'History' : 'Business'
      ]),
      if (featured != null && defaultShelf) ...[
        blockTitle(home ? 'Featured' : 'Discover Your Next Read'),
        featuredBook(featured),
      ],
      blockTitle(home ? 'Popular Books' : 'Explore Collection',
          action: defaultShelf ? 'See All' : null,
          tap: () => home ? open('explore', {}, true) : showCatalogueFilters()),
      if (list.isEmpty)
        empty('No books found', 'Try another search or category.'),
      if (list.isNotEmpty)
        collectionGrid(
            home
                ? list.take(2).toList()
                : defaultShelf
                    ? list.take(4).toList()
                    : list,
            heroCards: home),
      if (home && list.length > 2) ...[
        blockTitle('New Arrivals', action: 'See All', tap: () {
          newest = true;
          open('explore', {}, true);
        }),
        collectionGrid(list.skip(2).take(2).toList()),
      ],
      if (!home && defaultShelf && list.length > 4)
        Padding(
            padding: const EdgeInsets.only(top: 11),
            child: fullButton('Browse All Books', () => select('Browse All'),
                outline: true)),
      if (home) const Gap(9),
    ]);
  }

  Future<void> showCatalogueFilters() async {
    final cat = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
                child: ListView(shrinkWrap: true, children: [
                  const Padding(
                      padding: EdgeInsets.all(10),
                      child: Head('Filters', 'Choose a category')),
                  for (final k in [
                    'All',
                    'Fiction',
                    'Technology',
                    'Science',
                    'Business',
                    'History',
                    'Self Development',
                    'Design',
                    'Finance'
                  ])
                    ListTile(
                        title: Text(k),
                        selected: filter == k,
                        trailing: filter == k ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.pop(ctx, k)),
                ]))));
    if (cat != null && mounted) select(cat);
  }

  Widget smallPill(String label, VoidCallback onTap,
          {Color fill = sand, IconData? icon}) =>
      InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: fill == paper
                          ? const Color(0xffe5e7eb)
                          : Colors.transparent)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 14),
                  const SizedBox(width: 5)
                ],
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500)),
              ])));
  Widget featuredBook(J b) => CardBox(
      Row(children: [
        Expanded(
            child: col([
          Text(s(b, 'title'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: paper,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4)),
          const Gap(5),
          Text(
              s(b, 'title') == 'The Midnight Library'
                  ? 'A new chapter. A world of\npossibility.'
                  : s(b, 'description'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const Gap(7),
          smallPill('Read Now', () => open('book', b), fill: gold),
        ])),
        const SizedBox(width: 12),
        Cover(b, w: 88, h: 120),
      ]),
      color: navy,
      pad: 13,
      radius: 22);
  Widget collectionGrid(List<J> list, {bool heroCards = false}) =>
      LayoutBuilder(builder: (context, box) {
        final full = box.maxWidth < 320;
        final w = full ? box.maxWidth : (box.maxWidth - 13) / 2;
        return Wrap(spacing: 13, runSpacing: 12, children: [
          for (final b in list)
            SizedBox(
                width: w,
                child: CardBox(
                    InkWell(
                        onTap: () => open('book', b),
                        borderRadius: BorderRadius.circular(15),
                        child: heroCards
                            ? col([
                                Cover(b, w: w - 22, h: 118),
                                const Gap(8),
                                compactBookText(b),
                              ])
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                    Cover(b, w: 54, h: 84),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: compactBookText(b,
                                            showStatus: true)),
                                  ])),
                    pad: 9,
                    radius: 19)),
        ]);
      });
  Widget compactBookText(J b, {bool showStatus = false}) => col([
        Text(s(b, 'title'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 13, height: 1.15)),
        const Gap(3),
        Text(s(b, 'author'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: sub, fontSize: 11.5)),
        if (showStatus) ...[
          const Gap(5),
          Tag(n(b, 'availableCopies') > 0 ? 'Available' : 'Waitlist')
        ],
      ]);
  Widget details(J b) {
    final available = n(b, 'availableCopies') > 0;
    final author = s(b, 'author');
    return col([
      const Gap(10),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Cover(b, w: 132, h: 191),
        const SizedBox(width: 16),
        Expanded(
            child: col([
          Head(s(b, 'title'), author),
          const Gap(8),
          Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 5,
              children: [
                smallPill('Reviews', () => open('reviews', b),
                    icon: Icons.star_border_rounded),
                Text(s(b, 'category'),
                    style: const TextStyle(color: sub, fontSize: 12)),
              ]),
          const Gap(9),
          Tag(available ? 'Available' : 'Currently unavailable',
              fill: available ? sand : const Color(0xffffd29e)),
        ])),
      ]),
      blockTitle('About This Book'),
      Text(s(b, 'description'),
          style: const TextStyle(color: sub, fontSize: 14, height: 1.52)),
      const Gap(4),
      TextButton(
          onPressed: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                      title: Text(s(b, 'title')),
                      content: Text(s(b, 'description')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Close'))
                      ])),
          child: const Text('Read More')),
      blockTitle('Author Details'),
      CardBox(
          Row(children: [
            CircleAvatar(
                radius: 23,
                backgroundColor: gold,
                child: Text(
                    author.isEmpty
                        ? 'L'
                        : author
                            .split(' ')
                            .where((t) => t.isNotEmpty)
                            .take(2)
                            .map((t) => t[0])
                            .join()
                            .toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            const SizedBox(width: 12),
            Expanded(
                child: col([
              Text(author, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Author of ${s(b, 'title')}',
                  style: const TextStyle(color: sub, fontSize: 12)),
            ])),
          ]),
          pad: 10),
      blockTitle('Borrowing'),
      CardBox(
          Row(children: [
            Expanded(
                child: col([
              const Text('Borrowing period',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const Gap(3),
              const Text('Standard library checkout',
                  style: TextStyle(color: sub, fontSize: 12)),
            ])),
            const Tag('7 days'),
          ]),
          pad: 13),
      const Gap(10),
    ]);
  }

  bool get isBorrowForm => p == 'borrow';
  bool get isReserveForm => p == 'reserve';
  bool get isReturnForm => p == 'return';
  Widget titledPanel(String title, List<Widget> contents,
          {Color color = paper}) =>
      CardBox(col([cardHeading(title), const Gap(7), ...contents]),
          color: color, radius: 21);
  Widget callout(String title, String description, IconData icon,
          {bool warning = false}) =>
      CardBox(
          col([
            Row(children: [
              CircleAvatar(
                  radius: 15,
                  backgroundColor: warning ? rose : gold,
                  child: Icon(icon, size: 17, color: warning ? alert : navy)),
              const SizedBox(width: 9),
              Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700))),
            ]),
            const Gap(7),
            Text(description,
                style: const TextStyle(color: sub, fontSize: 12, height: 1.4)),
          ]),
          color: warning ? rose : sand,
          pad: 13);
  void beginLoan(String key, J b) {
    loanConsent = false;
    open(key, b);
  }

  void commitLoan() => action(() async {
        final borrow = isBorrowForm,
            reserve = isReserveForm,
            requestReturn = isReturnForm,
            id = n(row, 'id');
        final endpoint = borrow
            ? '/books/$id/borrow'
            : reserve
                ? '/books/$id/reserve'
                : requestReturn
                    ? '/loans/$id/return'
                    : '/loans/$id/cancel';
        final result = await api.send(
                'POST', endpoint, borrow ? {'durationDays': libraryDays} : null)
            as J;
        final source = row;
        replace(
            borrow
                ? 'borrowok'
                : reserve
                    ? 'reserveok'
                    : requestReturn
                        ? 'returnok'
                        : 'cancelresok',
            {...source, ...result});
      });
  Widget loanForm() {
    final borrow = isBorrowForm,
        reserve = isReserveForm,
        requestReturn = isReturnForm;
    final status = borrow
        ? 'Available'
        : reserve
            ? 'Currently unavailable'
            : label(s(row, 'status'));
    final day = DateTime.now();
    final details = borrow
        ? [
            ('Requested on', date(day)),
            (
              'Due if approved today',
              date(day.add(Duration(days: libraryDays)))
            ),
            ('Duration', '7 days'),
            ('Borrow limit', '3 books'),
            ('Fee', 'Free')
          ]
        : reserve
            ? [
                ('Availability', '0 copies'),
                ('Waitlist position', 'Assigned after request'),
                ('Pickup Location', 'Main Library')
              ]
            : requestReturn
                ? [
                    ('Borrowed', date(row['checkoutDate'] ?? row['createdAt'])),
                    ('Due', date(row['dueDate'])),
                    ('Return Requested', date(day)),
                    ('Status', overdue(row) == 0 ? 'On time' : 'Overdue'),
                    ('Estimated late fee', money(overdue(row)))
                  ]
                : [
                    ('Reservation ID', 'RES-${n(row, 'id')}'),
                    ('Status', status),
                    ('Pickup Location', 'Main Library')
                  ];
    return col([
      if (borrow || requestReturn) ...[
        Head(
            borrow ? 'Confirm Borrowing' : 'Return Book',
            borrow
                ? 'Review the selected book and borrowing details before confirming your request.'
                : 'Review the selected book and return details before requesting the return.'),
        const Gap(15),
      ],
      if (reserve || !borrow && !requestReturn) const Gap(3),
      largeLoanBook(row, status),
      const Gap(3),
      titledPanel(
          borrow
              ? 'Borrowing Details'
              : reserve || !requestReturn
                  ? 'Reservation Details'
                  : 'Return Summary',
          [rows(details)]),
      const Gap(14),
      if (borrow || requestReturn)
        callout(
            'Return reminder',
            requestReturn
                ? 'Hand the physical book to library staff before the due date. The library needs to verify the return.'
                : 'Return the book on time to avoid late fees. Check Notifications for borrowing updates.',
            Icons.calendar_month_rounded)
      else if (reserve) ...[
        titledPanel('Notify Me When Available', [
          const Text(
              'You’ll receive an in-app notification when staff marks your book ready.',
              style: TextStyle(color: sub, fontSize: 12)),
          const Gap(7),
          const Tag('Enabled', fill: gold)
        ]),
        const Gap(12),
        callout('Availability', 'Estimates may change as copies are returned.',
            Icons.info_outline),
        const Gap(12),
        titledPanel('Library Reservation Rules', const [
          Text(
              '•  Wait for a ready notification.\n•  Collect at Main Library when notified.\n•  You may cancel before pickup.',
              style: TextStyle(color: sub, fontSize: 12, height: 1.55)),
        ]),
      ] else
        note(Icons.warning_amber,
            'Cancelling removes you from the waiting list. Rebooking may change your position.',
            warning: true),
      if (borrow || requestReturn) ...[
        const Gap(3),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
                borrow
                    ? 'I agree to the library borrowing rules'
                    : 'I understand staff must verify the physical return',
                style: const TextStyle(fontSize: 12)),
            checkboxShape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            activeColor: gold,
            checkColor: navy,
            value: loanConsent,
            onChanged: (v) => setState(() => loanConsent = v ?? false)),
      ],
      if (!borrow && !requestReturn && !reserve) ...[
        const Gap(18),
        fullButton('Confirm Cancellation', busy ? null : commitLoan,
            danger: true),
        const Gap(9),
        fullButton('Keep Reservation', back, outline: true),
      ],
    ]);
  }

  Widget largeLoanBook(J b, String status) => CardBox(
      Row(children: [
        Cover(b, w: 96, h: 124),
        const SizedBox(width: 15),
        Expanded(
            child: col([
          Text(s(b, 'title', s(b, 'bookTitle')),
              style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.55,
                  height: 1.1)),
          const Gap(4),
          Text(s(b, 'author'), style: const TextStyle(fontSize: 14)),
          const Gap(9),
          Tag(status,
              fill: status == 'Currently unavailable'
                  ? const Color(0xfff6a351)
                  : status == 'Ready for pickup'
                      ? mint
                      : sand),
        ])),
      ]),
      pad: 13,
      radius: 24);
  Widget loanSuccess() {
    final b = p == 'borrowok', r = p == 'reserveok', t = p == 'returnok';
    final title = b
        ? 'Borrow Request Submitted!'
        : r
            ? 'Reservation Successful!'
            : t
                ? 'Return Request Submitted!'
                : 'Reservation Cancelled';
    final receiptTitle = b
        ? 'Request Receipt'
        : r
            ? 'Reservation Details'
            : t
                ? 'Request Status'
                : 'Reservation Details';
    final detail = b
        ? 'The library will review your request.'
        : r
            ? 'You have joined the book waiting list.'
            : t
                ? 'Please hand your book to library staff for verification.'
                : 'Your reservation has been cancelled successfully.';
    final state = label(s(row, 'status'));
    return col([
      const Gap(6),
      Center(child: successEmblem()),
      const Gap(16),
      Center(
          child: Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  height: 1.09))),
      const Gap(10),
      Center(
          child: Text(detail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: sub, fontSize: 13))),
      const Gap(20),
      largeLoanBook(row, state),
      const Gap(15),
      titledPanel(receiptTitle, [
        rows([
          (
            r || (!b && !t) ? 'Reservation ID' : 'Reference',
            "${r || (!b && !t) ? 'RES' : t ? 'RET' : 'LIB'}-${n(row, 'id')}"
          ),
          ('Status', state),
          if (row['createdAt'] != null)
            ('Request date', date(row['createdAt'])),
          if (b) ('Borrow period', '7 days after approval'),
          if (t && row['dueDate'] != null) ('Due Date', date(row['dueDate'])),
          if (t) ('Staff Verification', 'Pending'),
          if (r) ('Pickup Location', 'Main Library'),
        ])
      ]),
      const Gap(13),
      callout(
          b
              ? 'Return reminder'
              : r
                  ? 'Waitlist update'
                  : t
                      ? 'Pending staff verification'
                      : 'Reservation cancelled',
          b
              ? 'Your loan starts when the library approves your request.'
              : r
                  ? 'We’ll notify you when staff marks your copy ready.'
                  : t
                      ? 'Your book remains borrowed until staff confirms its return.'
                      : 'You have been removed from the waitlist.',
          t ? Icons.assignment_return_rounded : Icons.info_outline_rounded),
      const Gap(19),
      fullButton(r || (!b && !t) ? 'View My Reservations' : 'Back to My Books',
          () => open(r || (!b && !t) ? 'reservations' : 'books', {}, true)),
      Center(
          child: TextButton(
              onPressed: () => open(t ? 'home' : 'explore', {}, true),
              child: Text(t ? 'Return to Home' : 'Explore More Books'))),
    ]);
  }

  Widget successEmblem() => Stack(alignment: Alignment.center, children: [
        SizedBox(
            width: 190,
            height: 109,
            child: CustomPaint(painter: GoldConfetti())),
        Container(
            width: 106,
            height: 106,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: gold, boxShadow: [
              BoxShadow(
                  color: gold.withValues(alpha: .24),
                  blurRadius: 20,
                  offset: const Offset(0, 4))
            ]),
            alignment: Alignment.center,
            child: const CircleAvatar(
                radius: 36,
                backgroundColor: navy,
                child: Icon(Icons.check_rounded, color: gold, size: 36))),
      ]);
  Widget loanList(List<J> all) {
    final holds = all
        .where((l) => ['RESERVED', 'READY'].contains(s(l, 'status')))
        .toList();
    final ready = holds.where((l) => s(l, 'status') == 'READY').length;
    final active = all
        .where((l) => ['PENDING', 'BORROWED', 'RETURN_REQUESTED']
            .contains(s(l, 'status')))
        .toList();
    final checked = active.where((l) => s(l, 'status') != 'PENDING').length;
    final finished = all.where((l) => s(l, 'status') == 'RETURNED').toList();
    if (p == 'reservations') {
      final visible = switch (filter) {
        'History' => all.where((l) => s(l, 'status') == 'CANCELED').toList(),
        'Waitlisted' =>
          holds.where((l) => s(l, 'status') == 'RESERVED').toList(),
        'Ready' => holds.where((l) => s(l, 'status') == 'READY').toList(),
        _ => holds,
      };
      return col([
        CardBox(col([
          cardHeading('${holds.length} Active Reservations'),
          const Gap(5),
          Text('${holds.length - ready} waitlisted · $ready ready for pickup',
              style: const TextStyle(color: sub, fontSize: 12)),
          const Gap(12),
          Row(children: [
            Expanded(
                child: MetricTile('Active', '${holds.length}', color: sand)),
            const SizedBox(width: 8),
            Expanded(
                child: MetricTile('Waitlisted', '${holds.length - ready}',
                    color: sand)),
            const SizedBox(width: 8),
            Expanded(child: MetricTile('Ready', '$ready', color: sand)),
          ]),
        ])),
        const Gap(15),
        chips(['All', 'Waitlisted', 'Ready', 'History']),
        const Gap(14),
        if (visible.isEmpty)
          empty('No reservations in this view',
              'Reserve an unavailable book from Explore.'),
        ...visible.map((l) => loanTile(l, compact: true)),
        const Gap(4),
        callout(
            'Availability updates',
            'Waitlisted books can be collected only after you receive a ready notification.',
            Icons.notifications_none),
      ]);
    }
    if (p == 'history' || filter == 'History') {
      final rowsVisible = finished
          .where(
              (l) => s(l, 'title').toLowerCase().contains(query.toLowerCase()))
          .toList();
      if (newest)
        rowsVisible
            .sort((a, b) => s(b, 'returnDate').compareTo(s(a, 'returnDate')));
      else
        rowsVisible.sort((a, b) => s(a, 'title').compareTo(s(b, 'title')));
      return col([
        if (p == 'books') ...myBooksHead(),
        Row(children: [
          smallPill(
              'Filters', () => setState(() => historySearch = !historySearch),
              fill: gold, icon: Icons.tune_rounded),
          const Spacer(),
          smallPill(newest ? 'Sort: Newest' : 'Sort: Title',
              () => setState(() => newest = !newest),
              fill: paper),
        ]),
        if (historySearch) ...[
          const Gap(10),
          searchBar('Search reading history',
              searchAction: (q) => setState(() => query = q.trim()))
        ],
        const Gap(17),
        IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: MetricTile('Books Read', '${finished.length}')),
          const SizedBox(width: 9),
          Expanded(
              child: MetricTile('Returned On Time',
                  '${finished.where(returnedOnTime).length}')),
          const SizedBox(width: 9),
          Expanded(
              child: MetricTile('Titles Explored',
                  '${finished.map((l) => n(l, 'bookId')).toSet().length}')),
        ])),
        const Gap(17),
        chips(['All', 'Completed', 'Returned'],
            selected: filter == 'History' ? 'All' : filter,
            change: (k) => setState(() => filter = k)),
        blockTitle('History', action: '${rowsVisible.length} records'),
        if (rowsVisible.isEmpty)
          empty('No reading history',
              'Books appear here after the library confirms their return.'),
        ...rowsVisible.map((l) => loanTile(l, compact: true)),
      ]);
    }
    return col([
      ...myBooksHead(),
      CardBox(Row(children: [
        Expanded(
            child: col([
          cardHeading('$checked of 3 Books Borrowed'),
          const Gap(5),
          Text(
              checked == 0
                  ? 'No copies currently checked out.'
                  : '$checked ${checked == 1 ? 'book is' : 'books are'} currently checked out.',
              style: const TextStyle(color: sub, fontSize: 12)),
        ])),
        if (active.isNotEmpty) const Tag('Active now'),
      ])),
      const Gap(13),
      chips(['Currently Borrowed', 'History', 'Saved'],
          selected: 'Currently Borrowed', change: (a) {
        if (a == 'Saved') open('saved');
        if (a == 'History') open('history');
      }),
      blockTitle('Currently Borrowed', action: '${active.length} active'),
      if (active.isEmpty)
        empty('No current loans', 'Use Explore to find your next book.'),
      ...active.map((l) => loanTile(l)),
      const Gap(4),
      CardBox(Row(children: [
        Expanded(
            child: col([
          const Text('Reading Activity',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const Gap(4),
          Text('$checked borrowed · ${finished.length} returned',
              style: const TextStyle(fontSize: 12, color: sub)),
        ])),
        Tag('${active.length} active'),
      ])),
      const Gap(16),
      link('My Reservations', Icons.bookmark_outline,
          () => open('reservations')),
      link('Overdue & Fines', Icons.schedule, () => open('fines')),
    ]);
  }

  bool historySearch = false;
  bool returnedOnTime(J r) {
    final due = DateTime.tryParse(s(r, 'dueDate')),
        ret = DateTime.tryParse(s(r, 'returnDate'));
    return due != null && ret != null && !ret.isAfter(due);
  }

  List<Widget> myBooksHead() => [
        Row(children: [
          const Expanded(
              child: Head('My Books',
                  'Track your borrowed titles and reading activity.')),
          roundIcon(Icons.notifications_none_rounded, 'Notifications',
              () => open('notices'))
        ]),
        const Gap(18),
      ];
  Widget loanTile(J l, {bool compact = false}) {
    final status = s(l, 'status'), late = overdue(l);
    final due = DateTime.tryParse(s(l, 'dueDate')), now = DateTime.now();
    final days = due == null
        ? null
        : DateTime.utc(due.year, due.month, due.day)
            .difference(DateTime.utc(now.year, now.month, now.day))
            .inDays;
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CardBox(
            Row(children: [
              InkWell(
                  onTap: () => open('book', {'id': n(l, 'bookId')}),
                  child:
                      Cover(l, w: compact ? 76 : 78, h: compact ? 106 : 113)),
              const SizedBox(width: 12),
              Expanded(
                  child: col([
                Text(s(l, 'title', s(l, 'bookTitle')),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const Gap(4),
                Text(s(l, 'author'),
                    style: const TextStyle(fontSize: 12, color: sub)),
                const Gap(5),
                Wrap(spacing: 7, runSpacing: 6, children: [
                  Tag(late > 0 ? 'Overdue · $late days' : label(status),
                      fill: late > 0
                          ? rose
                          : status == 'RETURNED'
                              ? mint
                              : status == 'READY'
                                  ? gold
                                  : sand,
                      color: late > 0 ? alert : navy),
                  if (due != null &&
                      ['BORROWED', 'RETURN_REQUESTED'].contains(status))
                    Tag('Due ${date(due)}'),
                  if (days != null && days >= 0 && status == 'BORROWED')
                    Tag(days == 0 ? 'Due today' : '$days days left',
                        fill: gold),
                  if (status == 'RETURNED' && l['returnDate'] != null)
                    Text(date(l['returnDate']),
                        style: const TextStyle(fontSize: 12, color: sub)),
                ]),
                const Gap(6),
                Wrap(spacing: 7, runSpacing: 5, children: [
                  if (status == 'BORROWED')
                    smallPill('Return Book', () => beginLoan('return', l),
                        fill: gold),
                  if (status == 'RESERVED' || status == 'READY')
                    smallPill('Cancel', () => open('cancelres', l)),
                  if (status == 'READY')
                    smallPill('View Details', () => open('pickup', l)),
                  if (status == 'RETURNED')
                    smallPill('Borrow Again',
                        () => open('book', {'id': n(l, 'bookId')})),
                ]),
              ])),
            ]),
            pad: 11,
            radius: 22));
  }

  Widget pickup() {
    final qr = p == 'pickupqr';
    final qCard = CardBox(
        col([
          CardBox(
              Row(children: [
                const CircleAvatar(
                    radius: 14,
                    backgroundColor: gold,
                    child: Text('L',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w900))),
                const SizedBox(width: 8),
                const Expanded(
                    child: Text('LIBRA Digital Pickup Card',
                        style: TextStyle(
                            color: paper,
                            fontSize: 13,
                            fontWeight: FontWeight.w800))),
                const Tag('DEMO', fill: gold),
              ]),
              color: navy,
              pad: 8,
              radius: 11),
          const Gap(10),
          Center(child: Icon(Icons.qr_code_2_rounded, size: qr ? 116 : 76)),
          const Gap(5),
          const Center(
              child: Text('Sample card · Not scannable',
                  style: TextStyle(color: sub, fontSize: 11))),
          const Gap(10),
          Text('Pickup code · PICK-${n(row, 'id')}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        pad: 10);
    final details = titledPanel('Pickup Details', [
      rows([
        ('Location', 'Main Library'),
        ('Reservation', 'RES-${n(row, 'id')}'),
        ('Status', label(s(row, 'status'))),
      ])
    ]);
    return col([
      if (qr) ...[qCard, const Gap(13)],
      loanTile(row, compact: true),
      details,
      const Gap(13),
      if (!qr) ...[qCard, const Gap(13)],
      titledPanel(qr ? 'How to Pick Up' : 'Instructions', const [
        Text(
            '1. Visit the library desk.\n2. Show your reservation reference.\n3. Wait for library staff to verify pickup.',
            style: TextStyle(fontSize: 13, height: 1.6)),
      ]),
      const Gap(13),
      fullButton(qr ? 'Done' : 'View Pickup Code',
          () => qr ? open('reservations', {}, true) : open('pickupqr', row)),
      Center(
          child: TextButton(
              onPressed: () => open(qr ? 'support' : 'locations'),
              child: Text(qr ? 'Need Help?' : 'Get Directions'))),
    ]);
  }

  Widget reviewList(List<J> records) {
    final mine = p == 'myreviews';
    final average = records.isEmpty
        ? 0.0
        : records.fold<int>(0, (a, b) => a + n(b, 'rating')) / records.length;
    final visible = filter == 'Pending' ? <J>[] : records;
    return col([
      Center(
          child: Text(
              mine ? 'Manage your reading experiences' : s(row, 'title'),
              style: const TextStyle(color: sub, fontSize: 13))),
      const Gap(14),
      CardBox(IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: col([
          Text('${records.length}',
              style:
                  const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const Gap(4),
          Text(mine ? 'Reviews Written' : 'Reviews',
              style: const TextStyle(fontSize: 12, color: sub))
        ])),
        const VerticalDivider(width: 16, color: line),
        Expanded(
            child: col([
          Text(records.isEmpty ? '—' : '${average.toStringAsFixed(1)}/5 ★',
              style:
                  const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const Gap(4),
          const Text('Average Rating',
              style: TextStyle(fontSize: 12, color: sub))
        ])),
      ]))),
      const Gap(12),
      if (mine)
        chips(['All', 'Published', 'Pending'],
            change: (a) => setState(() => filter = a))
      else if (!staff)
        fullButton('Write a Review', () => open('review', row)),
      const Gap(13),
      if (visible.isEmpty)
        empty('No reviews in this view', 'Reviews will appear here.',
            Icons.star_outline_rounded),
      for (final r in visible)
        Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: CardBox(
                col([
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (mine) ...[
                      Cover({...r, 'title': s(r, 'bookTitle')}, w: 56, h: 83),
                      const SizedBox(width: 11)
                    ],
                    Expanded(
                        child: col([
                      Text(mine ? s(r, 'bookTitle') : s(r, 'author', 'Reader'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const Gap(5),
                      ratingStars(n(r, 'rating')),
                      const Gap(4),
                      Text(s(r, 'title'),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    ])),
                    if (mine)
                      const Tag('Published', fill: const Color(0xfff6f0d9)),
                  ]),
                  const Gap(6),
                  if (r['spoiler'] == true && !mine)
                    ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Contains spoilers'),
                        children: [Text(s(r, 'comment'))])
                  else
                    Text(s(r, 'comment'),
                        style: const TextStyle(
                            fontSize: 13, color: sub, height: 1.35)),
                  Row(children: [
                    Expanded(
                        child: Text(date(r['createdAt']),
                            style: const TextStyle(fontSize: 11, color: sub))),
                    if (mine) ...[
                      TextButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          onPressed: () => open('editreview', r),
                          label: const Text('Edit')),
                      TextButton.icon(
                          icon: const Icon(Icons.delete_outline, size: 15),
                          onPressed: () => open('delreview', r),
                          label: const Text('Delete')),
                    ]
                  ]),
                ]),
                pad: 11)),
      if (mine)
        Center(
            child: TextButton(
                onPressed: () => open('explore', {}, true),
                child: const Text('Explore More Books →'))),
    ]);
  }

  Widget ratingStars(int rating) => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 1,
          children: [
            for (int i = 1; i <= 5; i++)
              Icon(
                  i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: gold,
                  size: 16),
            const SizedBox(width: 4),
            Text('$rating/5',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ]);
  Widget reviewForm() {
    final edit = p == 'editreview',
        item = edit ? {...row, 'title': row['bookTitle']} : row;
    return col([
      largeLoanBook(item, edit ? 'Published' : 'Review this title'),
      const Gap(12),
      ReviewFields(
          key: reviewEditorKey,
          row: row,
          edit: edit,
          send: (payload) => action(() async {
                final id = n(row, 'id');
                await api.send(edit ? 'PUT' : 'POST',
                    edit ? '/reviews/$id' : '/books/$id/reviews', payload);
                replace('reviewok', {...row, ...payload});
              })),
      const Gap(6),
      titledPanel(edit ? 'Last Edited' : 'Review guidelines', [
        Text(
            edit
                ? date(row['createdAt'])
                : 'Share thoughtful, book-focused feedback. Mark spoilers clearly so readers can choose when to see them.',
            style: const TextStyle(color: sub, fontSize: 12, height: 1.4)),
      ]),
    ]);
  }

  Widget deleteReview() => col([
        largeLoanBook({...row, 'title': row['bookTitle']}, 'Published'),
        const Gap(13),
        titledPanel('Review Preview', [
          ratingStars(n(row, 'rating')),
          const Gap(9),
          Text(s(row, 'title'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const Gap(5),
          Text(s(row, 'comment'),
              style: const TextStyle(color: sub, fontSize: 13, height: 1.45))
        ]),
        const Gap(14),
        note(Icons.warning_amber_rounded,
            'This action permanently deletes your review and rating. It cannot be undone.',
            warning: true),
        const Gap(14),
        fullButton(
            'Delete Review',
            () => action(() async {
                  await api.send('DELETE', "/reviews/${n(row, 'id')}");
                  replace('delreviewok', row);
                }),
            danger: true),
        const Gap(9),
        fullButton('Keep Review', back, outline: true),
      ]);
  Widget reviewCompletion() {
    final deleted = p == 'delreviewok';
    return success(
        deleted ? 'Review Deleted Successfully' : 'Review Submitted',
        deleted
            ? 'Your review and rating have been permanently removed.'
            : 'Thank you for sharing your reading experience.',
        card: largeLoanBook(
            {...row, 'title': s(row, 'bookTitle', s(row, 'title'))},
            deleted ? 'Deleted' : 'Published'),
        data: [
          ('Status', deleted ? 'Deleted' : 'Published'),
          ('Rating', "${n(row, 'rating')}/5")
        ],
        btn: 'Back to My Reviews',
        go: () => open('myreviews', {}, true));
  }

  Widget staffHome(J stats) => col([
        Head('Library Overview', date(DateTime.now())),
        const Gap(),
        CardBox(
          col([
            const Text(
              'TODAY’S ACTIVITY',
              style: TextStyle(color: gold, fontWeight: FontWeight.w800),
            ),
            const Gap(8),
            Text(
              "${n(stats, 'checkoutsToday')} checkouts  ·  ${n(stats, 'returnsToday')} returns",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
          ]),
          color: navy,
        ),
        const Gap(),
        LayoutBuilder(builder: (context, box) {
          final columns = box.maxWidth < 280 ? 1 : 2;
          final width = (box.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (label, key) in [
              ('Catalog Books', 'totalBooks'),
              ('Members', 'members'),
              ('Overdue Loans', 'overdue'),
              ('Pending Requests', 'pending'),
            ])
              SizedBox(
                  width: width, child: MetricTile(label, s(stats, key, '0'))),
          ]);
        }),
        blockTitle('Daily Work'),
        link('Borrow Requests', Icons.assignment_outlined, () => open('queue'),
            detail: "${n(stats, 'pending')} pending"),
        link('Process Returns', Icons.assignment_return_outlined,
            () => open('queue', {'initialLane': 'Returns'}),
            detail: 'Verify physical returns and restore stock'),
        link('Overdue Loans', Icons.schedule_outlined,
            () => open('queue', {'initialLane': 'Overdue'}),
            detail: "${n(stats, 'overdue')} overdue"),
        link('Support Inbox', Icons.support_agent_rounded,
            () => open('support_inbox'),
            detail: "${n(stats, 'openSupportTickets')} open"),
        link('Manage Books', Icons.auto_stories_outlined,
            () => open('inventory')),
      ]);
  Widget librarianInbox(List<J> tickets) {
    final current = filter == 'All' ? 'Open' : filter;
    return col([
      const Text('Read and resolve support requests from library members.',
          style: TextStyle(color: sub, fontSize: 13, height: 1.45)),
      const Gap(13),
      chips(['Open', 'Resolved', 'All tickets'], selected: current),
      const Gap(13),
      if (tickets.isEmpty)
        empty(
            current == 'Open'
                ? 'No open support requests'
                : 'No requests in this view',
            'New student messages appear here.',
            Icons.inbox_outlined),
      for (final t in tickets)
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CardBox(col([
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Text(s(t, 'subject'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 17))),
                const SizedBox(width: 9),
                Tag(s(t, 'status') == 'RESOLVED' ? 'Resolved' : 'Open',
                    fill: s(t, 'status') == 'RESOLVED' ? mint : gold),
              ]),
              const Gap(5),
              Text(
                  "${s(t, 'author', 'Library member')} · ${date(t['createdAt'])}",
                  style: const TextStyle(color: sub, fontSize: 12)),
              const Gap(10),
              SelectableText(s(t, 'message'),
                  style: const TextStyle(fontSize: 14, height: 1.45)),
              const Gap(14),
              if (s(t, 'status') == 'RESOLVED')
                fullButton(
                    'Reopen', busy ? null : () => changeTicket(t, 'OPEN'),
                    outline: true)
              else
                fullButton('Mark Resolved',
                    busy ? null : () => changeTicket(t, 'RESOLVED')),
            ]))),
    ]);
  }

  void changeTicket(J t, String state) => action(() async {
        await api.send('POST', "/staff/support-tickets/${n(t, 'id')}/status",
            {'status': state});
        if (!mounted) return;
        refresh();
        message(state == 'RESOLVED'
            ? 'Support request resolved.'
            : 'Support request reopened.');
      });

  Widget inventory(List<J> records) => col([
        const Head('Book Management', 'Add, edit or archive catalogue titles.'),
        const Gap(),
        searchBar('Search by title, author or ISBN…'),
        const Gap(),
        fullButton('+ Add New Book', () => open('editor')),
        blockTitle('All Books'),
        if (records.isEmpty)
          empty('No books found', 'Add a book or try another search.'),
        for (final b in records)
          bookCard(
            b,
            status:
                "${n(b, 'availableCopies')} / ${n(b, 'totalCopies')} copies",
            controls: [
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => open('editor', b),
                    child: const Text('Edit'),
                  ),
                  TextButton(
                    onPressed: () => promptArchive(b),
                    child:
                        const Text('Archive', style: TextStyle(color: alert)),
                  ),
                ],
              ),
            ],
          ),
      ]);
  Future<void> promptArchive(J b) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Archive this book?'),
        content: Text(s(b, 'title')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted)
      await action(() async {
        await api.send('DELETE', "/books/${n(b, 'id')}");
        refresh();
        message('Book archived.');
      });
  }

  Widget bookEditor() {
    final fields = [
      'title',
      'author',
      'category',
      'isbn',
      'publisher',
      'location',
      'description',
      'totalCopies',
    ];
    final labels = [
      'Title',
      'Author',
      'Category',
      'ISBN',
      'Publisher (optional)',
      'Location (optional)',
      'Description (optional)',
      'Total Copies',
    ];
    return col([
      Head(row.isEmpty ? 'Add New Book' : 'Edit Book'),
      const Gap(),
      FormPane(
        [
          for (int i = 0; i < fields.length; i++)
            (
              labels[i],
              s(row, fields[i], i == 7 ? '1' : ''),
              false,
              i == 6 ? 3 : 1,
            ),
        ],
        'Save Book',
        onSend: (values) => action(() async {
          final j = <String, dynamic>{
            for (int i = 0; i < fields.length; i++)
              fields[i]:
                  i == 7 ? int.tryParse(values[i]) ?? -1 : values[i].trim(),
            'coverColor': s(row, 'coverColor', '#14213D'),
          };
          await api.send(
            row.isEmpty ? 'POST' : 'PUT',
            row.isEmpty ? '/books' : "/books/${n(row, 'id')}",
            j,
          );
          replace('inventory');
          message('Book saved.');
        }),
      ),
    ]);
  }

  Widget staffQueue(List<J> records) {
    final lane = filter == 'All' ? s(row, 'initialLane', 'Pending') : filter;
    final items = records
        .where(
          (x) => switch (lane) {
            'Pending' => [
                'PENDING',
                'RESERVED',
                'READY',
              ].contains(s(x, 'status')),
            'Approved' => ['BORROWED', 'RETURNED'].contains(s(x, 'status')),
            'Returns' => s(x, 'status') == 'RETURN_REQUESTED',
            'Overdue' => overdue(x) > 0,
            _ => s(x, 'status') == 'DECLINED',
          },
        )
        .toList();
    return col([
      const Head('Borrow Requests', 'Review and process member requests.'),
      const Gap(),
      chips([
        'Pending',
        'Approved',
        'Rejected',
        'Returns',
        'Overdue',
      ], selected: lane),
      const Gap(),
      if (items.isEmpty)
        empty(
          'No requests in this view',
          'New requests will appear here.',
          Icons.inbox_outlined,
        ),
      for (final l in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: CardBox(
            col([
              Text(
                s(l, 'studentName'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              Text(
                date(l['createdAt']),
                style: const TextStyle(color: sub, fontSize: 12),
              ),
              const Gap(8),
              Text('Requested: ${s(l, 'title')}'),
              const Gap(7),
              Tag(label(s(l, 'status'))),
              if (s(l, 'status') == 'RESERVED')
                TextButton(
                    onPressed: () => loanAction(l, 'ready'),
                    child: const Text('Mark Ready for Pickup')),
              if (['PENDING', 'RESERVED', 'READY'].contains(s(l, 'status')))
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => loanAction(l, 'approve'),
                        child: const Text(
                          'Approve',
                          style: TextStyle(color: green),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => loanAction(l, 'decline'),
                        child: const Text(
                          'Reject',
                          style: TextStyle(color: alert),
                        ),
                      ),
                    ),
                  ],
                ),
              if (s(l, 'status') == 'RETURN_REQUESTED')
                TextButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Confirm physical return'),
                        content: const Text(
                          'Only confirm if the book has been handed to library staff.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Confirm received'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && mounted) loanAction(l, 'complete');
                  },
                  child: const Text('Confirm Received'),
                ),
            ]),
          ),
        ),
    ]);
  }

  void loanAction(J l, String actionName) => action(() async {
        await api.send('POST', "/loans/${n(l, 'id')}/$actionName");
        refresh();
        message('Request updated.');
      });
}

class AcknowledgedButton extends StatefulWidget {
  const AcknowledgedButton({
    required this.title,
    required this.onGo,
    this.checkbox,
    this.danger = false,
    super.key,
  });
  final String title;
  final String? checkbox;
  final bool danger;
  final VoidCallback onGo;
  @override
  State<AcknowledgedButton> createState() => _AcknowledgedState();
}

class _AcknowledgedState extends State<AcknowledgedButton> {
  bool checked = false;
  @override
  Widget build(BuildContext c) => Column(
        children: [
          if (widget.checkbox != null)
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title:
                  Text(widget.checkbox!, style: const TextStyle(fontSize: 13)),
              value: checked,
              onChanged: (v) => setState(() => checked = v ?? false),
            ),
          fullButton(
            widget.title,
            widget.checkbox == null || checked ? widget.onGo : null,
            danger: widget.danger,
          ),
        ],
      );
}

class ReviewFields extends StatefulWidget {
  const ReviewFields({
    required this.row,
    required this.edit,
    required this.send,
    super.key,
  });
  final J row;
  final bool edit;
  final void Function(J) send;
  @override
  State<ReviewFields> createState() => _ReviewFieldsState();
}

class _ReviewFieldsState extends State<ReviewFields> {
  late int rating = widget.edit ? n(widget.row, 'rating') : 5;
  late bool spoiler = widget.row['spoiler'] == true;
  late final title = TextEditingController(
    text: widget.edit ? s(widget.row, 'title') : '',
  );
  late final comment = TextEditingController(
    text: widget.edit ? s(widget.row, 'comment') : '',
  );
  @override
  void dispose() {
    title.dispose();
    comment.dispose();
    super.dispose();
  }

  void submit() {
    if (title.text.trim().isEmpty || comment.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a title and a review.')));
      return;
    }
    widget.send({
      'rating': rating,
      'title': title.text.trim(),
      'comment': comment.text.trim(),
      'spoiler': spoiler
    });
  }

  @override
  Widget build(BuildContext c) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your Rating',
              style: TextStyle(fontWeight: FontWeight.w800)),
          Wrap(children: [
            for (int i = 1; i <= 5; i++)
              IconButton(
                  tooltip: '$i stars',
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() => rating = i),
                  icon: Icon(
                      i <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: gold,
                      size: 37)),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$rating/5',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
                [
                  '',
                  'Poor',
                  'Fair',
                  'Good',
                  'Very good',
                  'Excellent!'
                ][rating.clamp(0, 5)],
                style: const TextStyle(color: sub, fontSize: 12)),
          ]),
        ])),
        const Gap(12),
        const Text('Review Title', style: TextStyle(fontSize: 13)),
        const Gap(5),
        TextField(
            controller: title,
            maxLength: 100,
            decoration: const InputDecoration(
                hintText: 'Add a short title', counterText: '')),
        const Gap(10),
        const Text('Your Review', style: TextStyle(fontSize: 13)),
        const Gap(5),
        TextField(
            controller: comment,
            maxLength: 500,
            maxLines: 4,
            decoration: const InputDecoration(
                hintText: 'What did you love about this book?')),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('This review contains spoilers',
                style: TextStyle(color: sub, fontSize: 13)),
            value: spoiler,
            onChanged: (v) => setState(() => spoiler = v ?? false)),
      ]);
}

class GoldConfetti extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    final a = Paint()
      ..color = gold.withValues(alpha: .42)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    for (final (dx, dy, cx, cy) in [
      (12.0, 24.0, 16.0, 30.0),
      (25.0, 72.0, 27.0, 67.0),
      (159.0, 24.0, 163.0, 19.0),
      (174.0, 65.0, 177.0, 70.0)
    ]) {
      c.drawLine(Offset(dx, dy), Offset(cx, cy), a);
    }
  }

  @override
  bool shouldRepaint(covariant GoldConfetti oldDelegate) => false;
}
