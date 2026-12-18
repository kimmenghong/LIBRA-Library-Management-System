part of 'main.dart';

mixin ExtraScreens on AppShell {
  final samplePayments = <J>[];
  final _cancelledEventPreviews = <J>[];
  String get _extraReader => s(user ?? {}, 'email', s(user ?? {}, 'id'));

  Widget excol(List<Widget> children) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);

  Widget extraScreen() => switch (p) {
        'events' || 'myevents' => fetch<List<J>>(eventList),
        'event' || 'registered' => eventDetail(),
        'eventreg' => registerEvent(),
        'eventregok' => _eventSuccess(false),
        'eventcancel' => cancelEvent(),
        'eventcancelok' => _eventSuccess(true),
        'ticket' || 'share' => ticket(),
        'locations' => locations(),
        'branch' => branch(),
        'directions' => directions(),
        'rules' => rules(),
        'fines' => fetch<List<J>>(fines),
        'pay' => payment(),
        'verify' => verification(),
        'paid' => _paid(),
        'receipt' => receipt(),
        'payments' => paymentList(),
        _ => const SizedBox.shrink(),
      };

  String? extraHeaderCaption() => switch (p) {
        'event' => 'DEMO event • Main Library',
        'eventreg' => "Sample data · ${s(row, 'title')}",
        'eventcancel' => 'Please review before cancelling',
        'locations' => 'Find a library near you',
        'branch' => "${s(row, 'name')} • DEMO",
        'pay' => 'Secure payment preview · DEMO only',
        'verify' => 'Checking your library fine payment',
        'payments' => 'Track your library payments',
        _ => null,
      };

  // Routes whose primary action stays visible while their content scrolls.
  Widget? extraBottomBar() => switch (p) {
        'event' => _extraActions('Register Now', () => open('eventreg', row)),
        'registered' => _extraActions(
            '←  Back to My Events', () => open('myevents', {}, true),
            secondary: 'Demo event details · Not a real booking'),
        'branch' =>
          _extraActions('Get Directions', () => open('directions', row)),
        'directions' => _extraActions(
            'Back to Library Locations', () => open('locations', {}, true)),
        'pay' => _extraActions(
            'Check Payment Status', () => open('verify', row),
            secondary: 'Cancel', onSecondary: back),
        _ => null,
      };

  Widget _extraActions(
    String primary,
    VoidCallback run, {
    String? secondary,
    VoidCallback? onSecondary,
  }) =>
      Material(
        color: paper,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _extraButton(primary, run),
                if (secondary != null)
                  onSecondary == null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 9),
                          child: _caption(secondary, size: 11))
                      : TextButton(
                          onPressed: onSecondary,
                          child: Text(secondary, style: _goldLink)),
              ],
            ),
          ),
        ),
      );

  static const _goldLink = TextStyle(
      color: Color(0xff836113), fontSize: 12, fontWeight: FontWeight.w700);
  static const _extraRed = Color(0xffdd2121);
  Widget _strong(String value, {double size = 16, Color color = navy}) =>
      Text(value,
          style: TextStyle(
              color: color,
              fontSize: size,
              height: 1.16,
              fontWeight: FontWeight.w800));
  Widget _caption(String value, {double size = 12, Color color = sub}) =>
      Text(value, style: TextStyle(color: color, fontSize: size, height: 1.42));
  Widget _section(String title, {Widget? tail}) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 7),
      child: Row(children: [
        Expanded(child: _strong(title, size: 19)),
        if (tail != null) tail,
      ]));

  Widget _extraButton(String text, VoidCallback? run,
          {bool danger = false, bool outline = false}) =>
      SizedBox(
        width: double.infinity,
        height: 50,
        child: outline
            ? OutlinedButton(
                onPressed: run,
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: gold)),
                child: Text(text, style: _goldLink))
            : FilledButton(
                onPressed: run,
                style: FilledButton.styleFrom(
                    backgroundColor: danger ? _extraRed : gold,
                    foregroundColor: danger ? paper : navy),
                child: Text(text,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
      );

  Widget _smallButton(String text, VoidCallback onTap, {bool plain = false}) =>
      SizedBox(
        height: 34,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            backgroundColor: plain ? paper : gold,
            foregroundColor: navy,
            minimumSize: const Size(0, 34),
            side: plain ? const BorderSide(color: line) : null,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(text,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        ),
      );

  Widget _status(String text, Color fill, Color textColor) => Container(
        decoration:
            BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
        child: Text(text,
            style: TextStyle(
                color: textColor, fontSize: 10, fontWeight: FontWeight.w800)),
      );

  Widget _pairs(List<(String, String)> values, {bool dense = false}) => Column(
        children: [
          for (final (label, value) in values)
            Padding(
              padding: EdgeInsets.symmetric(vertical: dense ? 3.4 : 5),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _caption(label, size: dense ? 10.5 : 12)),
                const SizedBox(width: 12),
                Flexible(
                    child: Text(value,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            fontSize: dense ? 11 : 12,
                            height: 1.28,
                            fontWeight: FontWeight.w700))),
              ]),
            ),
        ],
      );

  Widget _metric(String title, String value) => Expanded(
        child: Container(
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: excol([
            _caption(title, size: 11),
            const Gap(3),
            _strong(value, size: 21)
          ]),
        ),
      );

  String artEvent(J e) => s(e, 'title').contains('Workshop')
      ? 'digital-workshop.jpg'
      : 'library-festival.jpg';
  bool _festival(J e) => s(e, 'title').toLowerCase().contains('festival');

  Widget _eventArt(J e, {double size = 78, bool graphic = false}) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
            width: size,
            height: size,
            child: graphic
                ? const ColoredBox(
                    color: navy,
                    child: Center(
                        child: Icon(Icons.auto_stories_rounded,
                            color: gold, size: 47)))
                : art(artEvent(e))),
      );

  Widget _heroEvent(J event, {bool tap = false, String? badge}) => CardBox(
        Row(children: [
          Expanded(
              child: excol([
            _strong(s(event, 'title'), size: 20, color: paper),
            const Gap(5),
            _caption("${date(event['eventDate'])} · ${s(event, 'location')}",
                size: 11, color: Colors.white70),
            if (tap || badge != null) const Gap(7),
            if (tap) _smallButton('View Event', () => open('event', event)),
            if (badge != null)
              _status(badge, badge == 'Cancelled' ? rose : mint,
                  badge == 'Cancelled' ? alert : green),
          ])),
          const SizedBox(width: 12),
          _eventArt(event, size: 91, graphic: _festival(event)),
        ]),
        color: navy,
        pad: 17,
        radius: 19,
      );

  Widget eventCard(J e,
          {bool owned = false,
          bool past = false,
          bool cancelled = false,
          bool register = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: CardBox(
          Row(children: [
            _eventArt(e, size: owned && !past ? 78 : 75),
            const SizedBox(width: 11),
            Expanded(
                child: excol([
              _strong(s(e, 'title'), size: 14),
              const Gap(3),
              _caption(date(e['eventDate']), size: 11),
              _caption(s(e, 'location'), size: 11),
              if (register) ...[
                const Gap(4),
                _smallButton('Register', () => open('eventreg', e)),
              ],
              if (owned) ...[
                const Gap(5),
                _status(
                    cancelled
                        ? 'Cancelled'
                        : past
                            ? 'Past event'
                            : 'Registered',
                    cancelled ? rose : mint,
                    cancelled ? alert : green),
              ],
            ])),
            if (owned && !past && !cancelled) ...[
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                _smallButton('View Ticket', () => open('ticket', e)),
                TextButton(
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.all(4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  onPressed: () => open('eventcancel', e),
                  child: const Text('Cancel',
                      style: TextStyle(color: alert, fontSize: 11)),
                ),
              ]),
            ],
          ]),
          pad: 12,
          radius: 16,
        ),
      );

  Widget eventList(List<J> raw) {
    final mine = p == 'myevents';
    final term = query.trim().toLowerCase();
    final current = DateTime.now();
    bool past(J e) {
      final d = DateTime.tryParse(s(e, 'eventDate'));
      return d != null &&
          d.isBefore(DateTime(current.year, current.month, current.day));
    }

    final list = (mine && filter == 'Cancelled'
            ? _cancelledEventPreviews
                .where((e) => s(e, 'reader') == _extraReader)
            : raw)
        .where((e) => s(e, 'title').toLowerCase().contains(term))
        .where((e) => switch (filter) {
              'Workshops' => s(e, 'title').contains('Workshop'),
              'News' => false,
              'Past' => past(e),
              'Upcoming' => !past(e),
              _ => true,
            })
        .toList();
    final spotlight =
        !mine && list.isNotEmpty && filter == 'All' && term.isEmpty;
    return excol([
      if (!mine)
        Row(children: [
          Expanded(
              child: excol([
            _strong('Events & News', size: 21),
            _caption('DEMO · Main Library'),
          ])),
          IconButton(
              tooltip: 'Notifications',
              onPressed: () => open('notices'),
              icon: const Icon(Icons.notifications_none_rounded)),
          IconButton(
              tooltip: 'My Events',
              onPressed: () => open('myevents'),
              icon: const Icon(Icons.calendar_today_rounded, size: 19)),
        ]),
      const Gap(8),
      if (mine) ...[
        _status('DEMO', gold, navy),
        const Gap(9),
        CardBox(
            excol([
              Row(children: [
                Expanded(child: _strong('Registered Events', size: 18)),
                _caption('DEMO data', size: 11),
              ]),
              const Gap(11),
              Row(children: [
                _metric('Upcoming', '${raw.where((e) => !past(e)).length}'),
                const SizedBox(width: 10),
                _metric('Past', '${raw.where(past).length}'),
              ]),
            ]),
            pad: 14),
      ] else
        searchBar('Search events, workshops…',
            searchAction: (v) => setState(() => query = v)),
      const Gap(11),
      chips(
        mine
            ? ['Upcoming', 'Past', 'Cancelled']
            : ['All', 'Events', 'Workshops', 'News'],
        selected: mine && filter == 'All' ? 'Upcoming' : filter,
      ),
      if (spotlight) ...[
        _section('Featured Event'),
        _heroEvent(list.first, tap: true),
      ],
      if (filter != 'News') ...[
        _section(
            mine && filter != 'All' ? '$filter Events' : 'Upcoming Events'),
        if (list.isEmpty)
          empty('No events in this view',
              'New library activity will appear here.', Icons.event_outlined),
        for (final e in spotlight ? list.skip(1) : list)
          InkWell(
            onTap: mine && filter == 'Cancelled'
                ? null
                : () => open(mine ? 'registered' : 'event', e),
            borderRadius: BorderRadius.circular(16),
            child: eventCard(e,
                owned: mine,
                past: past(e),
                cancelled: filter == 'Cancelled',
                register: !mine && !past(e)),
          ),
      ],
      if (!mine) ...[
        _section('Latest Announcements'),
        CardBox(
            excol([
              _strong('•  Library News', size: 14),
              const Gap(4),
              _caption('Check back for updates from the library.'),
            ]),
            pad: 12,
            radius: 15),
      ],
    ]);
  }

  Widget eventDetail() {
    final owned = p == 'registered' ||
        row['registered'] == true ||
        row['registered'] == 1;
    if (owned) {
      return excol([
        ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
                width: double.infinity,
                height: 176,
                child: art(artEvent(row)))),
        const Gap(12),
        Row(children: [
          _status('DEMO', sand, navy),
          const SizedBox(width: 6),
          _status('✓ Registered', const Color(0xff2761cb), paper),
        ]),
        const Gap(8),
        _strong(s(row, 'title'), size: 25),
        const Gap(11),
        CardBox(
            excol([
              _iconLine(Icons.calendar_today_rounded, date(row['eventDate'])),
              const Divider(height: 17, color: line),
              _iconLine(Icons.place_outlined, s(row, 'location')),
            ]),
            pad: 13),
        _section('About this event'),
        _caption(s(row, 'description')),
        const Gap(12),
        CardBox(excol([
          _strong('Registration information'),
          const Gap(8),
          _iconLine(Icons.person_outline_rounded, s(user ?? {}, 'name')),
          _caption('Student · Sample registration', size: 11),
        ])),
      ]);
    }
    return excol([
      _heroEvent(row),
      const Gap(9),
      CardBox(
          excol([
            Row(children: [
              _status('Free Entry', gold, navy),
              const SizedBox(width: 7),
              Expanded(
                  child: _caption('DEMO event · Registration recommended',
                      size: 11)),
            ]),
            const Gap(6),
            _caption(s(row, 'description')),
          ]),
          pad: 14),
      const Gap(9),
      CardBox(
          excol([
            _strong('Event Details · DEMO'),
            const Gap(4),
            _pairs([
              ('Date', date(row['eventDate'])),
              ('Venue', s(row, 'location')),
              ('Organizer', 'LIBRA Team'),
            ], dense: true),
          ]),
          pad: 13),
      const Gap(9),
      CardBox(
          excol([
            _strong('About This Event'),
            const Gap(5),
            _caption(s(row, 'description')),
          ]),
          pad: 13),
      const Gap(9),
      CardBox(
          excol([
            _strong('Location Preview · DEMO'),
            const Gap(6),
            mapCard(height: 74, markers: false),
          ]),
          pad: 13),
    ]);
  }

  Widget _iconLine(IconData icon, String title) => Row(children: [
        Icon(icon, color: navy, size: 16),
        const SizedBox(width: 7),
        Expanded(child: _caption(title, color: navy)),
      ]);

  Widget _displayField(String label, String value, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: excol([
          _caption(label, color: navy, size: 11),
          const Gap(4),
          CardBox(_iconLine(icon, value), pad: 12, radius: 11),
        ]),
      );

  Widget registerEvent() => excol([
        CardBox(
            excol([
              _status('Free Entry', gold, navy),
              const Gap(5),
              _strong(s(row, 'title'), size: 21),
              const Gap(4),
              _caption(date(row['eventDate'])),
              _caption(s(row, 'location')),
            ]),
            pad: 15),
        const Gap(11),
        _displayField(
            'Full Name', s(user ?? {}, 'name'), Icons.person_outline_rounded),
        _displayField(
            'Email', s(user ?? {}, 'email'), Icons.mail_outline_rounded),
        _displayField('Participant Type', 'Student', Icons.badge_outlined),
        CardBox(
            excol([
              _strong('Registration Summary', size: 15),
              const Gap(3),
              _caption('1 Participant, Free Registration'),
            ]),
            pad: 13),
        const Gap(7),
        AcknowledgedButton(
          title: 'Confirm Registration',
          checkbox: 'I agree to event guidelines',
          onGo: () => action(() async {
            await api.send('POST', "/events/${n(row, 'id')}/register");
            _cancelledEventPreviews.removeWhere((e) =>
                n(e, 'id') == n(row, 'id') && s(e, 'reader') == _extraReader);
            replace('eventregok', row);
          }),
        ),
        Center(child: TextButton(onPressed: back, child: const Text('Cancel'))),
      ]);

  Widget cancelEvent() => excol([
        CardBox(
            excol([
              _heroEvent(row, badge: 'Confirmed'),
              const Gap(7),
              _status('DEMO', gold, navy),
            ]),
            pad: 11),
        const Gap(13),
        CardBox(excol([
          _strong('Registration Details', size: 19),
          const Gap(6),
          _pairs([
            ('Registration ID', 'EVT-${n(row, 'id')}'),
            ('Participant', s(user ?? {}, 'name')),
            ('Ticket', '1 Person'),
            ('Fee', 'Free'),
          ]),
        ])),
        const Gap(13),
        _tip(Icons.warning_amber,
            'Cancelling releases your reserved seat. Re-registration depends on availability.',
            fill: rose, color: alert),
        const Gap(20),
        _extraButton(
            'Confirm Cancellation',
            () => action(() async {
                  await api.send('POST', "/events/${n(row, 'id')}/cancel");
                  _cancelledEventPreviews.removeWhere((e) =>
                      n(e, 'id') == n(row, 'id') &&
                      s(e, 'reader') == _extraReader);
                  _cancelledEventPreviews.add({...row, 'reader': _extraReader});
                  replace('eventcancelok', row);
                }),
            danger: true),
        const Gap(11),
        _extraButton('Keep Registration', back, outline: true),
      ]);

  Widget _tip(IconData icon, String text,
          {Color fill = sand, Color color = navy}) =>
      CardBox(
          Row(children: [
            CircleAvatar(
                radius: 15,
                backgroundColor: fill == rose ? rose : gold,
                child: Icon(icon, size: 15, color: color)),
            const SizedBox(width: 10),
            Expanded(child: _caption(text, size: 11, color: color)),
          ]),
          pad: 12,
          radius: 16,
          color: fill);

  Widget _resultTop(String title, String detail, {bool pending = false}) =>
      Column(children: [
        const Gap(5),
        Semantics(
          label: pending ? 'Verification pending' : 'Completed',
          child: Container(
            width: 98,
            height: 98,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: gold,
              boxShadow: [
                BoxShadow(
                    color: gold.withValues(alpha: .22),
                    blurRadius: 19,
                    spreadRadius: 5)
              ],
            ),
            alignment: Alignment.center,
            child: CircleAvatar(
              radius: 37,
              backgroundColor: pending ? bg : navy,
              child: Icon(
                  pending ? Icons.schedule_outlined : Icons.check_rounded,
                  size: 38,
                  color: pending ? navy : gold),
            ),
          ),
        ),
        const Gap(19),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: navy,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.12)),
        const Gap(7),
        Text(detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: sub, fontSize: 13, height: 1.42)),
      ]);

  Widget _eventSuccess(bool cancelled) => excol([
        Center(
            child: _resultTop(
                cancelled
                    ? 'Registration Cancelled'
                    : 'Registration Successful!',
                cancelled
                    ? 'Your event registration has been cancelled successfully.'
                    : 'Your spot is confirmed. See you at the event!')),
        const Gap(16),
        if (cancelled) _heroEvent(row, badge: 'Cancelled') else eventCard(row),
        const Gap(10),
        CardBox(excol([
          _strong(cancelled ? 'Registration Details' : 'Confirmation',
              size: 18),
          const Gap(6),
          _pairs([
            ('Registration ID', 'EVT-${n(row, 'id')}'),
            ('Participant', s(user ?? {}, 'name')),
            ('Event Date', date(row['eventDate'])),
            if (!cancelled) ('Venue', s(row, 'location')),
            if (!cancelled) ('Ticket', '1 Person'),
            if (!cancelled) ('Fee', 'Free'),
            ('Status', cancelled ? 'Cancelled' : 'Confirmed'),
            if (cancelled) ('Reserved Seat', 'Released'),
          ], dense: true),
        ])),
        const Gap(12),
        CardBox(
            _caption(
                cancelled
                    ? 'Your digital ticket is no longer valid. You may register again if seats are available.'
                    : 'Present your digital ticket at check-in.',
                size: 11),
            color: sand,
            pad: 13),
        const Gap(16),
        _extraButton(cancelled ? 'Back to My Events' : 'View My Ticket',
            () => cancelled ? open('myevents', {}, true) : open('ticket', row)),
        Center(
            child: TextButton(
                onPressed: () =>
                    open(cancelled ? 'events' : 'myevents', {}, true),
                child: Text(
                    cancelled ? 'Explore More Events' : 'Back to Events',
                    style: _goldLink))),
      ]);

  String _ticketText() =>
      "LIBRA sample ticket EVT-${n(row, 'id')} · ${s(row, 'title')} · ${date(row['eventDate'])}";
  Widget ticket() => excol([
        if (p == 'share') const Gap(78),
        Container(
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: gold.withValues(alpha: .65)),
          ),
          clipBehavior: Clip.antiAlias,
          child: excol([
            ColoredBox(
                color: navy,
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: excol([
                    Row(children: [
                      const CircleAvatar(
                          radius: 18,
                          backgroundColor: gold,
                          child: Text('LIBRA',
                              style: TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 8))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: excol([
                        _strong('Digital Event Ticket', color: paper, size: 15),
                        _caption(s(row, 'title'), color: gold, size: 10),
                      ])),
                      _status('DEMO', gold, navy),
                    ]),
                    const Gap(12),
                    const Divider(height: 1, color: Colors.white24),
                    const Gap(9),
                    Row(children: [
                      _eventArt(row, size: 54, graphic: _festival(row)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: excol([
                        _strong(s(row, 'title'), color: paper, size: 17),
                        _caption(s(row, 'location'), color: gold, size: 11),
                        const Gap(4),
                        _status('Confirmed', mint, green),
                      ])),
                    ]),
                  ]),
                )),
            Padding(
                padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
                child: _pairs([
                  ('Attendee', s(user ?? {}, 'name')),
                  ('Ticket ID', 'EVT-${n(row, 'id')}'),
                  ('Date', date(row['eventDate'])),
                  ('Venue', s(row, 'location')),
                  ('Entry', 'Free Entry'),
                ], dense: true)),
            const Divider(color: gold, height: 12),
            Center(
                child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 5, 8, 13),
              child: Column(children: [
                _caption('Scan at Check-In', size: 11),
                const Gap(6),
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                      color: bg,
                      border: Border.all(color: gold),
                      borderRadius: BorderRadius.circular(13)),
                  child: const _DemoCode(size: 113),
                ),
                const Gap(5),
                _caption('DEMO · NON-SCANNABLE', size: 9),
              ]),
            )),
          ]),
        ),
        const Gap(11),
        if (p != 'share') ...[
          _tip(Icons.info_outline_rounded,
              'At the Event · Present this ticket to library staff'),
          const Gap(12),
          _extraButton('Save Ticket', () => copy(_ticketText())),
          const Gap(9),
          _extraButton('Share Ticket', () => open('share', row), outline: true),
          Center(
              child: TextButton(
                  onPressed: () => open('myevents', {}, true),
                  child: const Text('Back to Events', style: _goldLink))),
        ] else
          Center(
              child: TextButton(
                  onPressed: () => copy(_ticketText()),
                  child: const Text('Copy Ticket Details', style: _goldLink))),
      ]);

  static final branches = <J>[
    {
      'name': 'Main Library',
      'address': '12 Example Lane, Phnom Penh',
      'hours': '8 AM–6 PM',
      'days': 'Mon–Sat',
      'pickup': true,
      'open': true
    },
    {
      'name': 'Central Branch',
      'address': '88 Market Road, Sample City',
      'hours': '9 AM–5 PM',
      'days': 'Mon–Fri',
      'pickup': true,
      'open': true
    },
    {
      'name': 'Riverside Branch',
      'address': '44 Riverside Drive, Sample City',
      'hours': '10 AM–4 PM',
      'days': 'Tue–Sat',
      'pickup': false,
      'open': false
    },
  ];

  Widget locations() => excol([
        searchBar('Search libraries, addresses…',
            searchAction: (q) => setState(() => query = q)),
        const Gap(10),
        chips(['All', 'Open Now', 'Pickup']),
        _section('Nearby Locations',
            tail: const Text('DEMO MAP', style: _goldLink)),
        mapCard(height: 98),
        _section('Branches'),
        for (final b in branches)
          if ((filter != 'Pickup' || b['pickup'] == true) &&
              (filter != 'Open Now' || b['open'] == true) &&
              "${b['name']} ${b['address']}"
                  .toLowerCase()
                  .contains(query.trim().toLowerCase()))
            _branchItem(b),
      ]);

  Widget _branchItem(J b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          decoration: BoxDecoration(
            border: b == branches.first ? Border.all(color: gold) : null,
            borderRadius: BorderRadius.circular(17),
          ),
          child: CardBox(
              excol([
                Row(children: [
                  const CircleAvatar(
                      radius: 16,
                      backgroundColor: sand,
                      child: Icon(Icons.place_outlined, size: 18, color: navy)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: excol([
                    _strong(s(b, 'name'), size: 15),
                    _caption(s(b, 'address'), size: 10),
                  ])),
                  if (b['pickup'] == true) _status('Pickup', gold, navy),
                ]),
                const Gap(7),
                Row(children: [
                  Expanded(child: _caption('Hours', size: 10)),
                  _caption(s(b, 'hours'), size: 11, color: navy),
                  const Spacer(),
                  _status(
                      b['open'] == true ? 'Open' : 'Closed',
                      b['open'] == true ? mint : sand,
                      b['open'] == true ? green : navy),
                ]),
                const Gap(6),
                Row(children: [
                  Expanded(
                      child: _smallButton(
                          'View Details', () => open('branch', b))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _smallButton(
                          'Get Directions', () => open('directions', b),
                          plain: true)),
                ]),
              ]),
              pad: 12,
              radius: 16),
        ),
      );

  Widget branch() => excol([
        ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 116,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                art('main-library.jpg'),
                Positioned(
                    top: 11,
                    left: 11,
                    child: _status('Featured Branch', gold, navy)),
              ]),
            )),
        const Gap(9),
        CardBox(
            excol([
              _strong(s(row, 'name'), size: 22),
              const Gap(4),
              _caption("DEMO address · ${s(row, 'address')}", size: 11),
            ]),
            pad: 14),
        const Gap(9),
        CardBox(
            excol([
              _strong('Location'),
              const Gap(6),
              mapCard(height: 58, markers: false),
            ]),
            pad: 12),
        const Gap(9),
        CardBox(
            excol([
              _strong('Opening Hours · DEMO'),
              const Gap(4),
              _pairs([
                (s(row, 'days', 'Mon–Sat'), s(row, 'hours')),
                ('Sunday', 'Closed')
              ], dense: true),
            ]),
            pad: 12),
        const Gap(9),
        CardBox(
            excol([
              _strong('Facilities'),
              const Gap(8),
              for (final (icon, value) in [
                (Icons.wifi, 'Free Wi-Fi'),
                (Icons.menu_book_outlined, 'Study Rooms'),
                (Icons.computer_outlined, 'Computers'),
                (Icons.auto_stories_outlined, 'Reading Area'),
              ])
                Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: CardBox(_iconLine(icon, value),
                        pad: 7, radius: 9, color: sand)),
            ]),
            pad: 12),
        const Gap(9),
        CardBox(
            excol([
              _strong('Contact'),
              const Gap(3),
              _caption('For library enquiries, open Help & Support.'),
            ]),
            pad: 12),
      ]);

  Widget mapCard(
          {double height = 112, bool markers = true, bool route = false}) =>
      ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(children: [
            Positioned.fill(
                child: CustomPaint(painter: SampleMap(route: route))),
            if (markers && !route) ...[
              Align(
                  alignment: const Alignment(-.80, -.37),
                  child: _mapLabel('1', 'Main', primary: true)),
              Align(
                  alignment: const Alignment(.04, .02),
                  child: _mapLabel('2', 'Central')),
              Align(
                  alignment: const Alignment(.86, .55),
                  child: _mapLabel('3', 'Riverside')),
            ],
            if (!markers) Center(child: _mapLabel('', 'Main', primary: true)),
            if (route) ...[
              const Align(
                  alignment: Alignment(.49, -.55),
                  child:
                      Icon(Icons.location_on_rounded, color: gold, size: 43)),
              Align(
                  alignment: const Alignment(.88, -.33),
                  child: _status('Main Library', paper, navy)),
              Align(
                  alignment: const Alignment(-.64, .78),
                  child: _status('Sample location', paper, navy)),
              const Positioned(
                  left: 7,
                  bottom: 5,
                  child: Text('DEMO MAP · Not to scale',
                      style: TextStyle(fontSize: 9))),
            ],
          ]),
        ),
      );

  Widget _mapLabel(String number, String name, {bool primary = false}) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
            radius: 12,
            backgroundColor: primary ? gold : navy,
            child: Text(number,
                style: TextStyle(
                    color: primary ? navy : paper,
                    fontWeight: FontWeight.w800,
                    fontSize: 10))),
        const SizedBox(width: 3),
        Text(name,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
      ]);

  Widget directions() => excol([
        CardBox(
            excol([
              _iconLine(
                  Icons.near_me_outlined, 'Current location · Illustrative'),
              const Gap(5),
              _iconLine(Icons.place_outlined, s(row, 'name')),
              const Gap(7),
              Wrap(spacing: 6, runSpacing: 5, children: [
                _status('🚙  8 min', navy, paper),
                _status('Walk · 30 min', sand, navy),
                _status('Bike · 10 min', sand, navy),
              ]),
            ]),
            pad: 12),
        const Gap(8),
        mapCard(height: 344, route: true),
        const Gap(8),
        CardBox(
            excol([
              _strong(s(row, 'name'), size: 22),
              _caption("DEMO address · ${s(row, 'address')}", size: 11),
              const Gap(8),
              _strong('8 min (2.4 km)', size: 23),
              const Gap(7),
              _caption(
                  'DEMO route preview. Illustrative locations only. No live GPS, routing or traffic data.',
                  size: 11),
            ]),
            pad: 14),
      ]);

  Widget rules() => excol([
        const Head(
            'Library Rules', 'Everything you need to know before borrowing'),
        const Gap(11),
        CardBox(
            Row(children: [
              const CircleAvatar(
                  radius: 25,
                  backgroundColor: sand,
                  child:
                      Icon(Icons.lock_person_outlined, color: navy, size: 25)),
              const SizedBox(width: 12),
              Expanded(
                  child: excol([
                _strong('Borrowing made simple'),
                const Gap(5),
                _caption(
                    'Review the key borrowing limits, return expectations and membership responsibilities before you start.'),
              ])),
            ]),
            pad: 13),
        _section('At a glance'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _ruleTile(Icons.menu_book_outlined, 'Max 3 Books'),
          const SizedBox(width: 8),
          _ruleTile(Icons.calendar_today_outlined, '7 Days Loan'),
          const SizedBox(width: 8),
          _ruleTile(Icons.schedule, r'$1/Day Late Fine'),
        ]),
        _section('Library policies'),
        _policyCard(Icons.menu_book_outlined, 'Borrowing Rules',
            'Members can borrow up to 3 physical books at a time. Borrowing limits help keep titles available for everyone in the library community.'),
        const Gap(9),
        _policyCard(Icons.assignment_return_outlined, 'Return Guidelines',
            'To complete a return, hand the physical book to library staff before the due date. A return request does not complete the return.'),
        const Gap(9),
        _policyCard(Icons.bookmark_outline, 'Reservations',
            'Reserve unavailable books. Pickup is not guaranteed until a staff member processes your request.'),
        const Gap(10),
        AcknowledgedButton(
            title: 'I Understand',
            checkbox: 'I have read and understood the library rules',
            onGo: back),
      ]);

  Widget _ruleTile(IconData icon, String title) => Expanded(
      child: CardBox(
          ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 74),
              child: excol([
                CircleAvatar(
                    radius: 13,
                    backgroundColor: sand,
                    child: Icon(icon, color: navy, size: 15)),
                const Gap(7),
                _strong(title, size: 12),
              ])),
          pad: 10,
          radius: 14));

  Widget _policyCard(IconData icon, String title, String detail) => CardBox(
      Row(children: [
        CircleAvatar(
            radius: 17,
            backgroundColor: sand,
            child: Icon(icon, color: navy, size: 17)),
        const SizedBox(width: 9),
        Expanded(
            child: excol([
          const Gap(2),
          Text(title, style: _goldLink),
          const Gap(5),
          _caption(detail),
        ])),
      ]),
      pad: 13);

  Widget fines(List<J> all) {
    final due = all.where((x) => overdue(x) > 0).toList();
    final total = due.fold<int>(0, (a, b) => a + overdue(b));
    return excol([
      const Head(
          'Overdue & Fines', 'Review your overdue book and outstanding fine.'),
      const Gap(12),
      CardBox(
          Row(children: [
            Expanded(
                child: excol([
              _caption('Outstanding Fine'),
              _strong(money(total), size: 28)
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              _caption('Overdue Books'),
              _strong('${due.length}', size: 24),
            ]),
          ]),
          pad: 14),
      const Gap(11),
      if (due.isEmpty)
        empty('No overdue books', 'Book due dates appear in My Books.',
            Icons.check_circle_outline),
      for (final l in due) ...[
        CardBox(
            Row(children: [
              Cover(l, w: 66, h: 88),
              const SizedBox(width: 12),
              Expanded(
                  child: excol([
                _strong(s(l, 'title'), size: 17),
                _caption(s(l, 'author'), size: 11),
                const Gap(5),
                Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _status('Overdue', rose, alert),
                      _caption('Due ${date(l['dueDate'])}', size: 10),
                    ]),
                const Gap(5),
                _caption('${overdue(l)} days overdue', size: 11, color: alert),
              ])),
            ]),
            pad: 12),
        const Gap(10),
        CardBox(
            excol([
              _strong('Fine Calculation'),
              const Gap(6),
              Row(children: [
                Expanded(child: _caption('${overdue(l)} days')),
                Expanded(child: _caption(r'× $1.00')),
                _strong('= ${money(overdue(l))}', size: 14),
              ]),
            ]),
            pad: 14),
        const Gap(10),
        CardBox(
            excol([
              Row(children: [
                Expanded(child: _strong('Payment Status')),
                _status('Unpaid', sand, navy),
              ]),
              const Gap(9),
              CardBox(
                  _iconLine(Icons.qr_code_rounded, 'ABA Pay QR · Demo preview'),
                  color: sand,
                  pad: 12,
                  radius: 11),
              const Gap(8),
              _extraButton(
                  'Pay Fine', () => open('pay', {...l, 'amount': overdue(l)})),
              TextButton(
                  onPressed: () => open('payments'),
                  child: const Text('View Payment History')),
            ]),
            pad: 13),
        const Gap(10),
      ],
      if (due.isEmpty)
        _extraButton('View Payment History', () => open('payments'),
            outline: true),
      const Gap(10),
      CardBox(
          excol([
            _strong('Return Reminder'),
            const Gap(5),
            _caption(
                'Paying a fine does not return your book. Hand it to library staff for verification.'),
          ]),
          pad: 14),
    ]);
  }

  Widget payment() => excol([
        CardBox(
            excol([
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: excol([
                  _caption('Amount Due'),
                  _strong(money(n(row, 'amount')), size: 29),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  _caption('Fine Reference', size: 11),
                  _strong("FINE-${n(row, 'id')}", size: 13),
                ]),
              ]),
              const Gap(6),
              RichText(
                  text: TextSpan(
                      style: const TextStyle(
                          color: navy, fontSize: 13, fontFamily: 'Inter'),
                      children: [
                    const TextSpan(text: 'Book  '),
                    TextSpan(
                        text: s(row, 'title'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ])),
            ]),
            pad: 14),
        const Gap(13),
        CardBox(
            ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: excol([
                  ColoredBox(
                      color: const Color(0xffe8383f),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        child: Row(children: [
                          const CircleAvatar(
                              radius: 15,
                              backgroundColor: paper,
                              child: Text('KHQR',
                                  style: TextStyle(
                                      color: _extraRed,
                                      fontSize: 7,
                                      fontWeight: FontWeight.w900))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: _strong('KHQR Payment',
                                  size: 14, color: paper)),
                          _status('DEMO', paper, _extraRed),
                        ]),
                      )),
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: excol([
                        Row(children: [
                          Expanded(child: _caption('LIBRA Library')),
                          _strong(money(n(row, 'amount')), size: 14),
                        ]),
                        const Gap(8),
                        CardBox(
                            Center(
                                child: Column(children: [
                              const _DemoCode(size: 138),
                              const Gap(4),
                              _caption('Illustration only · non-scannable',
                                  size: 10),
                            ])),
                            color: bg,
                            pad: 12,
                            radius: 11),
                      ])),
                ])),
            pad: 0,
            radius: 16),
        const Gap(10),
        CardBox(
            excol([
              _strong('Instructions', size: 15),
              const Gap(6),
              for (final (number, item) in [
                ('1', 'Open ABA Mobile'),
                ('2', 'Scan a valid KHQR'),
                ('3', 'Confirm Payment'),
              ])
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      CircleAvatar(
                          radius: 10,
                          backgroundColor: sand,
                          child: Text(number,
                              style:
                                  const TextStyle(color: navy, fontSize: 10))),
                      const SizedBox(width: 9),
                      Expanded(child: _caption(item, color: navy)),
                    ])),
            ]),
            pad: 13),
        const Gap(10),
        CardBox(
            Row(children: [
              Expanded(child: _caption('Payment Status')),
              _status('Awaiting Verification', sand, navy),
            ]),
            pad: 11),
        const Gap(9),
        _tip(Icons.info_outline_rounded,
            'Demo only. No real payment is processed or verified.'),
      ]);

  void _simulatePayment() {
    final receipt = {
      ...row,
      'sampleId': samplePayments.length + 1,
      'paidDate': DateTime.now().toIso8601String(),
      'reader': _extraReader,
    };
    samplePayments.add(receipt);
    replace('paid', receipt);
  }

  Widget verification() => excol([
        Center(
            child: _resultTop('Verification Pending',
                'This sample ABA KHQR payment is not connected to a bank.',
                pending: true)),
        const Gap(16),
        CardBox(
            _pairs([
              ('Amount', money(n(row, 'amount'))),
              ('Book', s(row, 'title')),
              ('Payment', 'ABA KHQR'),
              ('Fine ID', "FINE-${n(row, 'id')}"),
              ('Status', 'Pending · Preview'),
            ]),
            pad: 13),
        const Gap(12),
        _tip(Icons.lock_outline,
            'Payment success requires confirmed transaction verification.'),
        const Gap(10),
        _tip(Icons.shield_outlined,
            'Demo only. No real payment is processed or verified.',
            fill: paper),
        const Gap(16),
        _extraButton('Check Again · Simulate Success', _simulatePayment),
        Center(
            child: TextButton(
                onPressed: () => open('fines', {}, true),
                child: const Text('Back to Fines', style: _goldLink))),
        Center(
            child: TextButton(
                onPressed: () => open('support'),
                child: const Text('Need help?'))),
      ]);

  Widget _paid() => excol([
        Center(
            child: _resultTop('Payment Successful!',
                'Sample payment only. No money was processed or verified.')),
        const Gap(17),
        CardBox(
            Row(children: [
              Expanded(child: _caption('Sample amount')),
              _strong(money(n(row, 'amount')), size: 30),
              const Spacer(),
              _status('Simulated', mint, green),
            ]),
            pad: 14),
        const Gap(11),
        CardBox(
            excol([
              _strong('Demo Receipt'),
              const Gap(5),
              _pairs(_receiptPairs(), dense: true),
            ]),
            pad: 13),
        const Gap(10),
        _tip(Icons.shield_outlined,
            'Demo only. No real payment is processed or verified.',
            fill: paper),
        const Gap(9),
        CardBox(
            _caption('Fine payment does not confirm physical book return.',
                size: 11),
            color: sand,
            pad: 12),
        const Gap(16),
        _extraButton('View Demo Receipt', () => open('receipt', row)),
        Center(
            child: TextButton(
                onPressed: () => open('books', {}, true),
                child: const Text('Back to My Books', style: _goldLink))),
      ]);

  List<(String, String)> _receiptPairs() => [
        ('Receipt ID', "DEMO-${n(row, 'sampleId')}"),
        ('Fine ID', "FINE-${n(row, 'id')}"),
        ('Book', s(row, 'title')),
        ('Payment Method', 'ABA KHQR preview'),
        ('Payment Date', date(row['paidDate'])),
        ('Late Fee', money(n(row, 'amount'))),
        ('Remaining Balance', 'Unchanged'),
        ('Status', 'Simulated · not paid'),
      ];

  String sampleReceiptText() =>
      "LIBRA DEMO RECEIPT DEMO-${n(row, 'sampleId')} · ${s(row, 'title')} · ${money(n(row, 'amount'))} · No payment processed";
  Widget receipt() => excol([
        CardBox(
            Column(children: [
              const Gap(7),
              const CircleAvatar(
                  radius: 21,
                  backgroundColor: gold,
                  child: Icon(Icons.receipt_long_outlined, color: navy)),
              const Gap(11),
              _status('Sample payment', mint, green),
              const Gap(10),
              _caption('DEMO RECEIPT'),
              const Gap(12),
              _caption('Sample amount'),
              _strong(money(n(row, 'amount')), size: 39),
              const Gap(14),
              const Divider(height: 12, color: gold),
              _pairs(_receiptPairs()),
              const Gap(8),
            ]),
            pad: 14),
        const Gap(14),
        _extraButton('Copy Receipt', () => copy(sampleReceiptText())),
        const Gap(10),
        _extraButton('Back to My Books', () => open('books', {}, true),
            outline: true),
      ]);

  String _monthOf(J r) {
    final parsed = DateTime.tryParse(s(r, 'paidDate'));
    if (parsed == null) return 'Recent';
    return '${months[parsed.month - 1]} ${parsed.year}';
  }

  Widget paymentList() {
    final own =
        samplePayments.where((r) => s(r, 'reader') == _extraReader).toList();
    final filtered = filter == 'Pending' || filter == 'Failed'
        ? <J>[]
        : own.reversed.toList();
    final groups = <String, List<J>>{};
    for (final x in filtered) {
      groups.putIfAbsent(_monthOf(x), () => []).add(x);
    }
    return excol([
      CardBox(
          excol([
            Row(children: [
              Expanded(child: _strong('Payment Summary', size: 15)),
              _caption('Demo data', size: 10),
            ]),
            const Gap(9),
            Row(children: [
              _metric('Total Paid', money(0)),
              const SizedBox(width: 7),
              _metric('Pending', money(0)),
              const SizedBox(width: 7),
              _metric('Previews', '${own.length}'),
            ]),
          ]),
          pad: 13,
          radius: 16),
      const Gap(12),
      chips(['All', 'Simulated', 'Pending', 'Failed']),
      if (filtered.isEmpty)
        empty(
            'No sample transactions',
            'Use the fine preview to try the receipt screens.',
            Icons.receipt_long_outlined),
      for (final group in groups.entries) ...[
        _section(group.key,
            tail: _caption('${group.value.length} previews', size: 11)),
        for (final r in group.value)
          Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: CardBox(
                  excol([
                    Row(children: [
                      const CircleAvatar(
                          radius: 16,
                          backgroundColor: sand,
                          child: Icon(Icons.menu_book_rounded,
                              size: 17, color: navy)),
                      const SizedBox(width: 8),
                      Expanded(
                          child: excol([
                        _strong(s(r, 'title', 'Sample fine'), size: 14),
                        _caption(date(r['paidDate']), size: 11),
                      ])),
                      _strong(money(n(r, 'amount')), size: 14),
                      const SizedBox(width: 7),
                      _status('Demo', mint, green),
                    ]),
                    Row(children: [
                      Expanded(
                          child: TextButton(
                              onPressed: () => open('receipt', r),
                              child: const Text('View Receipt',
                                  style: _goldLink))),
                      _caption('ABA KHQR', size: 11, color: navy),
                    ]),
                  ]),
                  pad: 12,
                  radius: 15)),
      ],
    ]);
  }
}

class SampleMap extends CustomPainter {
  const SampleMap({this.route = false});
  final bool route;
  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()..color = const Color(0xffefede6);
    final block = Paint()..color = const Color(0xffdeddd2);
    final park = Paint()..color = const Color(0xffd4e0cc);
    final road = Paint()
      ..color = route ? Colors.white : const Color(0xffe2e3e7)
      ..strokeWidth = route ? 7 : 5
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, base);
    if (!route) {
      for (final y in [.26, .63]) {
        canvas.drawLine(Offset(w * .07, h * y), Offset(w * .94, h * y), road);
      }
      canvas.drawLine(Offset(w * .45, h * .08), Offset(w * .45, h * .90), road);
      canvas.drawLine(Offset(w * .75, h * .14), Offset(w * .75, h * .96), road);
      canvas.drawCircle(Offset(w * .13, h * .80), h * .2,
          Paint()..color = gold.withValues(alpha: .12));
      return;
    }
    for (int x = 0; x < 6; x++) {
      for (int y = 0; y < 8; y++) {
        final rect =
            Rect.fromLTWH(x * w / 6 + 5, y * h / 8 + 5, w / 6 - 10, h / 8 - 10);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(3)),
            (x == 1 && y > 0 && y < 4) || (x == 4 && y == 5) ? park : block);
      }
    }
    for (int x = 1; x < 6; x++) {
      canvas.drawLine(Offset(x * w / 6, 0), Offset(x * w / 6, h), road);
    }
    for (int y = 1; y < 8; y++) {
      canvas.drawLine(Offset(0, y * h / 8), Offset(w, y * h / 8), road);
    }
    final track = Path()
      ..moveTo(w * .25, h * .83)
      ..lineTo(w * .25, h * .66)
      ..quadraticBezierTo(w * .25, h * .61, w * .30, h * .61)
      ..lineTo(w * .46, h * .61)
      ..quadraticBezierTo(w * .49, h * .61, w * .49, h * .56)
      ..lineTo(w * .49, h * .36)
      ..quadraticBezierTo(w * .49, h * .32, w * .55, h * .32)
      ..lineTo(w * .67, h * .32)
      ..quadraticBezierTo(w * .69, h * .32, w * .69, h * .28)
      ..lineTo(w * .69, h * .22);
    canvas.drawPath(
        track,
        Paint()
          ..color = const Color(0xff3380d0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(
        Offset(w * .25, h * .83), 5, Paint()..color = const Color(0xff3380d0));
  }

  @override
  bool shouldRepaint(SampleMap old) => route != old.route;
}

class _DemoCode extends StatelessWidget {
  const _DemoCode({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Illustration only; not a valid or scannable code',
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: const _DemoCodePainter()),
        ),
      );
}

class _DemoCodePainter extends CustomPainter {
  const _DemoCodePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = navy;
    final unit = size.width / 29;
    // Decorative only; intentionally missing QR finder squares and encoding.
    for (var y = 0; y < 29; y++) {
      for (var x = 0; x < 29; x++) {
        if ((x + y > 23 && x + y < 31) ||
            ((x * 729 + y * 363 + x * y * 83) ^ (x * 7 + y * 11)) % 11 < 5) {
          if (x + y > 23 && x + y < 31) continue;
          canvas.drawRect(Rect.fromLTWH(x * unit, y * unit, unit, unit), paint);
        }
      }
    }
    final label = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
          text: 'DEMO',
          style: TextStyle(
              fontFamily: 'Inter',
              color: alert,
              fontSize: size.width * .15,
              fontWeight: FontWeight.w900,
              backgroundColor: bg)),
    )..layout();
    label.paint(
        canvas,
        Offset(
            (size.width - label.width) / 2, (size.height - label.height) / 2));
    label.dispose();
  }

  @override
  bool shouldRepaint(_DemoCodePainter old) => false;
}
