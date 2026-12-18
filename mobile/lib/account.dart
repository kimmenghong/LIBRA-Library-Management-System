part of 'main.dart';

mixin AccountScreens on AppShell {
  Widget cols(List<Widget> c) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: c);
  Widget accountScreen() => switch (p) {
        'welcome' => welcome(),
        'login' || 'join' => authForm(),
        'forgot' => forgot(),
        'email' => recoveryUnavailable(),
        'reset' => recoveryUnavailable(),
        'resetok' => recoveryUnavailable(),
        'change' => changePassword(),
        'changeok' => passwordUpdated(),
        'profile' => fetch<List<dynamic>>(profile),
        'editprofile' => editProfile(),
        'settings' => settings(),
        'notices' => fetch<List<J>>(notices),
        'support' => help(),
        'contact' => contact(),
        'supportok' => success(
            'Message Sent',
            'Your support request was saved in Libra.',
            data: [('Reference', 'SUP-${n(row, 'id')}')],
            btn: 'Back to Help & Support',
            go: () => open('support', {}, true),
          ),
        _ => const SizedBox.shrink(),
      };
  Widget logo({bool serif = false}) => Column(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sand,
              boxShadow: const [
                BoxShadow(
                    color: Color(0x0b14213d),
                    blurRadius: 13,
                    offset: Offset(0, 5))
              ],
            ),
            child: const Icon(Icons.menu_book_outlined, size: 31, color: navy),
          ),
          const Gap(17),
          Text(
            'LIBRA',
            style: TextStyle(
                fontFamily: serif ? 'LibraSerif' : null,
                color: serif ? const Color(0xff1a2b3c) : navy,
                fontWeight: FontWeight.w900,
                fontSize: 32,
                letterSpacing: -.5),
          ),
        ],
      );

  Widget accountSub(String text, {double size = 14}) => Center(
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: sub, fontSize: size, height: 1.6)),
      );

  Widget accountTitle(String text, {double size = 34}) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
            color: navy,
            fontSize: size,
            height: 1.14,
            fontWeight: FontWeight.w800,
            letterSpacing: -.9),
      );

  Widget roundButton(String text, VoidCallback? tap, {double height = 56}) =>
      SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: tap != null
                ? const [
                    BoxShadow(
                        color: Color(0x33d4af37),
                        blurRadius: 14,
                        offset: Offset(0, 6)),
                  ]
                : const [],
          ),
          child: FilledButton(
            onPressed: tap,
            style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: navy,
                disabledBackgroundColor: sand,
                disabledForegroundColor: sub,
                elevation: 0,
                shape: const StadiumBorder()),
            child: Text(text,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      );

  Widget inlineNav(String before, String linkText, VoidCallback go) =>
      TextButton(
        onPressed: go,
        style: TextButton.styleFrom(
            foregroundColor: navy, minimumSize: const Size(48, 44)),
        child: Text.rich(TextSpan(
            style: const TextStyle(fontSize: 13, color: sub),
            children: [
              TextSpan(text: before),
              TextSpan(
                  text: linkText,
                  style: const TextStyle(
                      color: navy,
                      decoration: TextDecoration.underline,
                      fontWeight: FontWeight.w700)),
            ])),
      );

  Widget welcome() => LayoutBuilder(builder: (c, box) {
        final view = View.of(c);
        final fullHeight = MediaQuery.sizeOf(c).height -
            (view.viewPadding.top + view.viewPadding.bottom) /
                view.devicePixelRatio -
            39;
        return ColoredBox(
          color: const Color(0xfffff8f3),
          child: ConstrainedBox(
            constraints:
                BoxConstraints(minHeight: fullHeight < 0 ? 0 : fullHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(children: [
                  const Gap(34),
                  logo(serif: true),
                  const Gap(35),
                  const Text('Your Library,\nAnywhere',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'LibraSerif',
                          color: Color(0xff1a2b3c),
                          fontSize: 39,
                          fontWeight: FontWeight.w800,
                          height: 1.08)),
                  const Gap(16),
                  accountSub('Discover, borrow, and enjoy books with ease.',
                      size: 15),
                  const Spacer(),
                  const Gap(16),
                  SizedBox(
                    height: 346,
                    width: 312,
                    child: art('welcome-books.png', fit: BoxFit.contain),
                  ),
                  const Spacer(),
                  const Gap(17),
                  roundButton('Get Started', () => open('join')),
                  const Gap(9),
                  inlineNav('Already have an account? ', 'Log In',
                      () => open('login')),
                ]),
              ),
            ),
          ),
        );
      });

  Widget providerButton(String caption, Widget symbol) => SizedBox(
        height: 55,
        width: double.infinity,
        child: OutlinedButton(
          onPressed: null,
          style: OutlinedButton.styleFrom(
              backgroundColor: paper,
              foregroundColor: navy,
              side: const BorderSide(color: Color(0xffe5e7eb)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            symbol,
            const SizedBox(width: 12),
            Flexible(
                child: Text('$caption · Unavailable',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5))),
          ]),
        ),
      );

  Widget authForm() {
    final join = p == 'join';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(children: [
        if (join) const Gap(6),
        logo(),
        const Gap(24),
        accountTitle(join ? 'Create Your Account' : 'Welcome Back'),
        const Gap(13),
        accountSub(
            join
                ? 'Start your next chapter with LIBRA.'
                : 'Return to your library and continue reading.',
            size: 15),
        const Gap(27),
        _AccountForm(
          fields: [
            if (join)
              const _AccountField('Full Name', Icons.person_outline,
                  hint: 'Your full name'),
            const _AccountField('Email', Icons.mail_outline,
                hint: 'you@example.com', keyboard: TextInputType.emailAddress),
            const _AccountField('Password', Icons.lock_outline,
                hint: '••••••••', secret: true),
            if (join)
              const _AccountField('Confirm Password', Icons.lock_outline,
                  hint: '••••••••', secret: true),
          ],
          beforeButton: join
              ? null
              : Align(
                  alignment: Alignment.centerRight,
                  child:
                      inlineNav('', 'Forgot Password?', () => open('forgot')),
                ),
          button: (tap) =>
              roundButton(join ? 'Sign Up' : 'Log In', busy ? null : tap),
          onSend: (v) => action(() async {
            if (join && (v[2].length < 10 || v[2] != v[3]))
              throw const ApiError(
                  'Use at least 10 characters and make sure both passwords match.');
            final a = await api
                .send('POST', join ? '/auth/register' : '/auth/login', {
              if (join) 'name': v[0].trim(),
              'email': v[join ? 1 : 0].trim(),
              'password': v[join ? 2 : 1],
            }) as J;
            if (!mounted) return;
            if (join) {
              api.token = null;
              user = null;
              open('login', {}, true);
              message('Account created successfully. Please log in.');
              return;
            }
            api.token = s(a, 'token');
            user = a;
            open(staff ? 'staff' : 'home', {}, true);
          }),
        ),
        if (!join) ...[
          const Gap(18),
          const CardBox(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Demo sign-in details',
                    style: TextStyle(color: navy, fontWeight: FontWeight.w700)),
                Gap(12),
                SelectableText(
                    'Librarian\nEmail: librarian@example.com\nPassword: librarian123',
                    style: TextStyle(color: navy, fontSize: 14, height: 1.5)),
                Gap(12),
                SelectableText(
                    'Student\nEmail: student@example.com\nPassword: student123',
                    style: TextStyle(color: navy, fontSize: 14, height: 1.5)),
              ],
            ),
            color: sand,
          ),
          const Gap(27),
          const Row(children: [
            Expanded(child: Divider(color: line)),
            Padding(
                padding: EdgeInsets.symmetric(horizontal: 11),
                child: Text('or continue with',
                    style: TextStyle(fontSize: 12, color: sub))),
            Expanded(child: Divider(color: line)),
          ]),
          const Gap(25),
          providerButton(
              'Continue with Google',
              const Text('G',
                  style: TextStyle(
                      fontSize: 21, color: navy, fontWeight: FontWeight.w900))),
          const Gap(11),
          providerButton(
              'Continue with Apple', const Icon(Icons.apple, size: 23)),
          const Gap(15),
        ] else
          const Gap(13),
        inlineNav(
            join ? 'Already have an account? ' : "Don’t have an account? ",
            join ? 'Log In' : 'Sign Up',
            () => open(join ? 'login' : 'join')),
      ]),
    );
  }

  Widget iconInfo(IconData icon, String text,
          {bool tinted = false, double diameter = 50}) =>
      CardBox(
        Row(children: [
          CircleAvatar(
              radius: diameter / 2,
              backgroundColor: tinted ? gold : sand,
              child: Icon(icon, color: navy, size: diameter * .51)),
          const SizedBox(width: 13),
          Expanded(
              child: Text(text,
                  style:
                      const TextStyle(color: sub, fontSize: 13, height: 1.5))),
        ]),
        pad: 13,
        radius: 24,
      );

  Widget forgot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          const Gap(7),
          logo(),
          const Gap(29),
          accountTitle('Forgot Password?'),
          const Gap(12),
          accountSub(
              'Enter your registered email to request help resetting your password.'),
          const Gap(23),
          iconInfo(Icons.mark_email_read_outlined,
              'Use the email address you registered with LIBRA.',
              diameter: 64),
          const Gap(25),
          _AccountForm(
            fields: [
              _AccountField('Email', Icons.mail_outline,
                  initial: s(row, 'email'),
                  hint: 'you@example.com',
                  keyboard: TextInputType.emailAddress)
            ],
            beforeButton: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: iconInfo(Icons.verified_user_outlined,
                  'Email recovery requires a configured delivery service.',
                  diameter: 39),
            ),
            button: (tap) =>
                roundButton('Check Recovery Options', busy ? null : tap),
            onSend: (v) => action(() async {
              try {
                await api.send(
                    'POST', '/auth/forgot-password', {'email': v[0].trim()});
                if (mounted)
                  open('email', {'email': v[0].trim(), 'sent': true});
              } on ApiError catch (e) {
                if (mounted)
                  open('email', {'email': v[0].trim(), 'reason': e.message});
              }
            }),
          ),
          const Gap(14),
          inlineNav('Remember your password? ', 'Log In',
              () => open('login', {}, true)),
          const Gap(11),
          const Text('LIBRA',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const Gap(4),
          accountSub('Your library, beautifully kept.', size: 11),
        ]),
      );

  String _obscureEmail(String email) {
    final at = email.indexOf('@');
    if (at < 1) return '';
    return '${email[0]}***${email.substring(at)}';
  }

  Widget recoveryUnavailable() {
    final sent = row['sent'] == true;
    final mail = _obscureEmail(s(row, 'email'));
    return Column(children: [
      const Gap(16),
      const Stack(alignment: Alignment.center, children: [
        CircleAvatar(radius: 50, backgroundColor: Color(0x20d4af37)),
        Icon(Icons.mark_email_read_outlined, color: navy, size: 54),
        Positioned(
            top: 4,
            right: 4,
            child: CircleAvatar(
                radius: 14,
                backgroundColor: gold,
                child: Icon(Icons.security, size: 15, color: navy))),
      ]),
      const Gap(19),
      accountTitle(sent ? 'Check Your Email' : 'Email Recovery Unavailable',
          size: 28),
      const Gap(9),
      accountSub(sent
          ? 'If an account exists for your email, password reset instructions will arrive shortly.'
          : 'No reset email was sent. Ask your library administrator for account recovery.'),
      if (mail.isNotEmpty) ...[
        const Gap(15),
        Chip(
            avatar: const Icon(Icons.mail_outline, size: 17),
            backgroundColor: paper,
            side: const BorderSide(color: line),
            label: Text(mail)),
      ],
      const Gap(20),
      iconInfo(
          Icons.verified_user_outlined,
          sent
              ? 'Check your inbox and spam folder.'
              : 'Email delivery is not configured in this local version.',
          diameter: 39),
      const Gap(20),
      roundButton('Back to Login', () => open('login', {}, true)),
    ]);
  }

  Widget changePassword() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: cols([
          accountSub('Keep your library account secure.'),
          const Gap(12),
          iconInfo(Icons.admin_panel_settings_outlined,
              'Use a unique password for your library account and avoid reusing passwords from other services.',
              diameter: 60),
          const Gap(),
          _AccountForm(
            tight: true,
            showStrength: true,
            fields: const [
              _AccountField('Current Password', Icons.lock_outline,
                  hint: '••••••••', secret: true),
              _AccountField('New Password', Icons.lock_outline,
                  hint: '••••••••', secret: true),
              _AccountField('Confirm New Password', Icons.lock_outline,
                  hint: '••••••••', secret: true),
            ],
            beforeButton: Column(children: [
              inlineNav('', 'Forgot Password?', () => open('forgot')),
              CardBox(
                  cols([
                    const Text('Security advice',
                        style: TextStyle(
                            color: sub,
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                    const Gap(5),
                    const Text(
                        'Use a unique password and a password manager. Never share your password.',
                        style:
                            TextStyle(color: sub, height: 1.45, fontSize: 12)),
                  ]),
                  radius: 24),
              const Gap(25),
            ]),
            button: (tap) => roundButton('Update Password', busy ? null : tap),
            onSend: (v) => action(() async {
              if (v[1].length < 10 || v[1] != v[2])
                throw const ApiError(
                    'Use at least 10 characters and make sure both new passwords match.');
              await api.send('POST', '/auth/change-password',
                  {'oldPassword': v[0], 'newPassword': v[1]});
              if (mounted) replace('changeok');
            }),
          ),
          Center(child: inlineNav('', 'Cancel', back)),
        ]),
      );

  Widget passwordUpdated() => Column(children: [
        const Gap(10),
        const Stack(alignment: Alignment.center, children: [
          CircleAvatar(radius: 51, backgroundColor: Color(0x20d4af37)),
          Icon(Icons.shield, color: gold, size: 83),
          Icon(Icons.check_circle, color: green, size: 34),
        ]),
        const Gap(16),
        accountTitle('Password Updated!', size: 28),
        const Gap(10),
        accountSub(
            'Your password has been changed successfully. Your account is now secure.'),
        const Gap(17),
        CardBox(
            cols([
              Row(children: [
                const CircleAvatar(
                    backgroundColor: sand,
                    radius: 24,
                    child:
                        Icon(Icons.admin_panel_settings_outlined, color: navy)),
                const SizedBox(width: 12),
                Expanded(
                    child: cols([
                  const Text('Password Changed',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const Text('Status', style: TextStyle(color: sub)),
                  const Text('Successful',
                      style:
                          TextStyle(color: green, fontWeight: FontWeight.bold)),
                ])),
              ]),
              const Gap(11),
              const Text('Never share your password with anyone.',
                  style: TextStyle(color: sub, fontSize: 12)),
            ]),
            radius: 24),
        const Gap(13),
        note(Icons.lock_outline,
            'Your account is now secure. You can continue using LIBRA with your new password.'),
        const Gap(22),
        roundButton('Back to Settings', () => open('settings', {}, true),
            height: 52),
        TextButton(
            onPressed: () => open(staff ? 'staff' : 'home', {}, true),
            child: const Text('Go to Home')),
      ]);
  bool _photoChanged = false;
  bool _pickingPhoto = false;
  String? _photoDraft;

  void openProfileEditor(J member) {
    _photoChanged = false;
    _photoDraft = member['photoData'] as String?;
    open('editprofile', member);
  }

  Future<void> pickProfilePhoto() async {
    if (busy || _pickingPhoto) return;
    setState(() => _pickingPhoto = true);
    final startedOn = route;
    try {
      final bytes = await (widget.photoPicker ?? chooseImageBytes)();
      if (bytes == null || !mounted || !identical(route, startedOn)) return;
      final encoded = await encodeProfilePhoto(bytes);
      if (!mounted || !identical(route, startedOn)) return;
      setState(() {
        _photoDraft = encoded;
        _photoChanged = true;
      });
    } on FormatException catch (e) {
      if (mounted && identical(route, startedOn)) message(e.message);
    } on PlatformException catch (e) {
      if (mounted && identical(route, startedOn))
        message(e.message ?? 'Could not open the photo picker.');
    } catch (_) {
      if (mounted && identical(route, startedOn))
        message('Could not read this photo. Choose a JPEG or PNG.');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Widget avatar(String name, {double diameter = 70, Object? photo}) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((a) => a.isNotEmpty).take(2);
    final initials = Text(parts.map((a) => a[0].toUpperCase()).join(),
        style:
            TextStyle(fontSize: diameter * .32, fontWeight: FontWeight.w800));
    final bytes = profilePhotoBytes(photo);
    return CircleAvatar(
      radius: diameter / 2,
      backgroundColor: sand,
      foregroundColor: navy,
      child: bytes == null
          ? initials
          : ClipOval(
              child: Image.memory(bytes,
                  width: diameter,
                  height: diameter,
                  fit: BoxFit.cover,
                  semanticLabel: 'Profile picture',
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Center(child: initials)),
            ),
    );
  }

  Widget menuRow(String name, IconData icon, VoidCallback onTap,
          {bool destructive = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: CardBox(
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: SizedBox(
                height: 44,
                child: Row(children: [
                  const SizedBox(width: 12),
                  CircleAvatar(
                      radius: 13,
                      backgroundColor: destructive ? rose : sand,
                      child: Icon(icon,
                          size: 17, color: destructive ? alert : navy)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(name,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: destructive ? alert : navy))),
                  Icon(Icons.chevron_right,
                      color: destructive ? alert : sub, size: 19),
                  const SizedBox(width: 11),
                ])),
          ),
          pad: 0,
          radius: 18,
        ),
      );

  Widget profile(List<dynamic> data) {
    final u = data[0] as J, l = data[1] as List<J>, saved = data[2] as List<J>;
    final role = s(u, 'role') == 'LIBRARIAN' ? 'Librarian' : 'Student';
    final memberId = s(u, 'memberId', '—');
    final borrowed = l
        .where((x) => ['BORROWED', 'RETURN_REQUESTED'].contains(s(x, 'status')))
        .length;
    return cols([
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Expanded(
            child: Head('My Profile',
                'Digital library membership and account details.')),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => open('settings'),
          style: IconButton.styleFrom(backgroundColor: sand),
          icon: const Icon(Icons.settings_outlined, color: navy, size: 21),
        ),
      ]),
      const Gap(11),
      CardBox(
          Row(children: [
            avatar(s(u, 'name'), photo: u['photoData']),
            const SizedBox(width: 12),
            Expanded(
                child: cols([
              Text(s(u, 'name'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 19)),
              const Gap(4),
              Text(s(u, 'email'),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: sub, fontSize: 12)),
            ])),
            const SizedBox(width: 7),
            Tag(role),
          ]),
          radius: 23),
      const Gap(11),
      CardBox(
        cols([
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: cols([
              const Text('Digital Library Membership',
                  style: TextStyle(
                      color: paper, fontSize: 18, fontWeight: FontWeight.w800)),
              const Gap(3),
              Text('LIBRA • $role Member',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
            const CircleAvatar(
                radius: 19,
                backgroundColor: gold,
                child: Icon(Icons.menu_book_outlined, size: 21, color: navy)),
          ]),
          const Gap(5),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Member ID',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            Text(memberId,
                style: const TextStyle(
                    color: gold, fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
          const Gap(7),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Flexible(
                child: Text('Membership identification',
                    style: TextStyle(color: Colors.white70, fontSize: 12))),
            IconButton(
              tooltip: 'Copy member ID',
              onPressed: memberId == '—' ? null : () => copy(memberId),
              style: IconButton.styleFrom(
                  backgroundColor: paper,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6))),
              icon: const Icon(Icons.badge_outlined, color: navy, size: 25),
            ),
          ]),
        ]),
        color: navy,
        radius: 23,
      ),
      if (!staff) ...[
        const Gap(11),
        Row(children: [
          for (final (i, title, count) in [
            (
              0,
              'Books Read',
              l.where((x) => s(x, 'status') == 'RETURNED').length
            ),
            (1, 'Borrowed', borrowed),
            (2, 'Saved', saved.length),
          ]) ...[
            if (i != 0) const SizedBox(width: 11),
            Expanded(
                child: InkWell(
              onTap: () => open(i == 0
                  ? 'history'
                  : i == 1
                      ? 'books'
                      : 'saved'),
              child: CardBox(
                  cols([
                    Text(title,
                        style: const TextStyle(color: sub, fontSize: 11)),
                    const Gap(4),
                    Text('$count',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 25,
                            height: 1.1)),
                  ]),
                  pad: 11,
                  radius: 23),
            )),
          ],
        ]),
      ],
      const Gap(12),
      const Text('Account Menu',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      const Gap(6),
      menuRow('Personal Information', Icons.person_outline,
          () => openProfileEditor(u)),
      if (!staff)
        menuRow('Borrowing History', Icons.menu_book_outlined,
            () => open('history')),
      menuRow('Notifications', Icons.notifications_none, () => open('notices')),
      menuRow('Settings', Icons.settings_outlined, () => open('settings')),
      menuRow('Help & Support', Icons.help_outline, () => open('support')),
      menuRow('Log Out', Icons.logout, logout, destructive: true),
    ]);
  }

  void logout() => action(() async {
        try {
          await api.send('POST', '/auth/logout');
        } finally {
          if (mounted) {
            api.token = null;
            user = null;
            open('login', {}, true);
          }
        }
      });

  Widget editProfile() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: cols([
          accountSub('Keep your details up to date.'),
          const Gap(12),
          Center(
              child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              avatar(s(row, 'name'),
                  diameter: 82,
                  photo: _photoChanged ? _photoDraft : row['photoData']),
              Positioned(
                  right: -2,
                  bottom: -1,
                  child: IconButton(
                    tooltip: 'Choose profile photo',
                    style: IconButton.styleFrom(backgroundColor: gold),
                    onPressed: busy || _pickingPhoto ? null : pickProfilePhoto,
                    icon: _pickingPhoto
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.photo_camera_outlined,
                            color: navy, size: 19),
                  )),
            ]),
            if ((_photoChanged ? _photoDraft : row['photoData']) != null)
              TextButton(
                  onPressed: busy || _pickingPhoto
                      ? null
                      : () {
                          setState(() {
                            _photoDraft = null;
                            _photoChanged = true;
                          });
                        },
                  child: const Text('Remove Photo')),
            if (_photoChanged)
              const Text('Press Save Changes to keep this update.',
                  style: TextStyle(color: sub, fontSize: 12)),
          ])),
          const Gap(16),
          _AccountForm(
            tight: true,
            fields: [
              _AccountField('Full Name', Icons.person_outline,
                  initial: s(row, 'name')),
              _AccountField('Email', Icons.mail_outline,
                  initial: s(row, 'email'), readonly: true),
              _AccountField('Phone Number', Icons.phone_outlined,
                  initial: s(row, 'phone'),
                  hint: 'Optional',
                  optional: true,
                  keyboard: TextInputType.phone),
              _AccountField('Date of Birth', Icons.calendar_today_outlined,
                  initial: s(row, 'dateOfBirth'),
                  optional: true,
                  pickDate: true,
                  hint: 'Optional'),
              _AccountField('Gender', Icons.person_outline,
                  initial: s(row, 'gender'), hint: 'Optional', optional: true),
            ],
            beforeButton:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardBox(
                  cols([
                    Row(children: [
                      const Expanded(
                          child: Text('Library Member ID · Read-only',
                              style: TextStyle(color: sub, fontSize: 12))),
                      Text(s(row, 'memberId', '—'),
                          style: const TextStyle(
                              color: Color(0xff89690c),
                              fontWeight: FontWeight.w800)),
                    ]),
                    const Gap(7),
                    Row(children: [
                      const Expanded(
                          child: Text('Membership status',
                              style: TextStyle(color: sub, fontSize: 12))),
                      Tag(staff ? 'Librarian' : 'Student'),
                    ]),
                  ]),
                  radius: 23,
                  pad: 14),
              const Gap(9),
              const Text(
                  'Your personal information is kept private. Your library member ID is read-only.',
                  style: TextStyle(color: sub, height: 1.5, fontSize: 12)),
              const Gap(24),
            ]),
            button: (tap) =>
                roundButton('Save Changes', busy || _pickingPhoto ? null : tap),
            onSend: (v) => action(() async {
              final result = await api.send('PUT', '/profile', {
                'name': v[0].trim(),
                'phone': v[2].trim(),
                'dateOfBirth': v[3].trim(),
                'gender': v[4].trim(),
                if (_photoChanged) 'photoData': _photoDraft,
              }) as J;
              if (mounted) {
                user = {...?user, ...result}..remove('photoData');
                _photoDraft = null;
                _photoChanged = false;
                open('profile', {}, true);
                message('Profile updated.');
              }
            }),
          ),
          Center(child: inlineNav('', 'Cancel', back)),
        ]),
      );

  Widget settings() => cols([
        accountSub('Manage your Libra account.'),
        const Gap(14),
        blockTitle('Security'),
        menuRow('Change Password', Icons.lock_outline, () => open('change')),
        menuRow(
            'Notifications', Icons.notifications_none, () => open('notices')),
        blockTitle('Library'),
        if (!staff) ...[
          menuRow('Saved Books', Icons.bookmark_outline, () => open('saved')),
          menuRow('My Reviews', Icons.star_outline, () => open('myreviews')),
        ],
        menuRow('Library Rules', Icons.menu_book_outlined, () => open('rules')),
        menuRow('Help & Support', Icons.help_outline, () => open('support')),
        const Gap(8),
        menuRow('Log Out', Icons.logout, logout, destructive: true),
      ]);
  Widget noticeChip(String name) {
    final active = filter == name || (filter.isEmpty && name == 'All');
    return ChoiceChip(
      label: Text(name),
      selected: active,
      onSelected: (_) => setState(() => filter = name),
      showCheckmark: false,
      backgroundColor: paper,
      selectedColor: navy,
      labelStyle: TextStyle(
          color: active ? paper : navy,
          fontSize: 12,
          fontWeight: FontWeight.w700),
      side: BorderSide(color: active ? navy : const Color(0xffe5e7eb)),
      shape: const StadiumBorder(),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget noticeCard(J row) {
    final title = s(row, 'title');
    final text = s(row, 'message');
    final read = row['read'] == true;
    final k = '$title $text'.toLowerCase();
    final icon =
        k.contains('return') || k.contains('due') || k.contains('reservation')
            ? Icons.calendar_month_outlined
            : k.contains('new')
                ? Icons.campaign_outlined
                : Icons.menu_book_outlined;
    final stamp = DateTime.tryParse(s(row, 'createdAt'))?.toLocal();
    final stampText = stamp == null
        ? ''
        : MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(stamp));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        InkWell(
          onTap: read
              ? null
              : () => action(() async {
                    await api.send(
                        'POST', "/notifications/${n(row, 'id')}/read");
                    if (mounted) refresh();
                  }),
          borderRadius: BorderRadius.circular(20),
          child: Row(children: [
            CircleAvatar(
                radius: 20,
                backgroundColor: read ? sand : gold,
                child: Icon(icon, color: navy, size: 20)),
            const SizedBox(width: 11),
            Expanded(
                child: cols([
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14))),
                if (!read)
                  const Padding(
                      padding: EdgeInsets.only(top: 6, left: 6),
                      child: CircleAvatar(radius: 3.2, backgroundColor: gold)),
              ]),
              const Gap(4),
              Text(text,
                  style:
                      const TextStyle(color: sub, fontSize: 12, height: 1.4)),
              if (stampText.isNotEmpty) ...[
                const Gap(5),
                Text(stampText,
                    style: const TextStyle(color: sub, fontSize: 10)),
              ],
            ])),
          ]),
        ),
        radius: 23,
        pad: 15,
      ),
    );
  }

  Widget notices(List<J> all) {
    final filtered = all.where((j) {
      final kind = "${s(j, 'title')} ${s(j, 'message')}".toLowerCase();
      final borrowing =
          RegExp(r'(borrow|return|reservation|due|request)').hasMatch(kind);
      return filter == 'Unread'
          ? j['read'] != true
          : filter == 'Borrowing'
              ? borrowing
              : filter == 'Updates'
                  ? !borrowing
                  : true;
    }).toList();
    final now = DateTime.now();
    final today = <J>[], earlier = <J>[];
    for (final j in filtered) {
      final d = DateTime.tryParse(s(j, 'createdAt'))?.toLocal();
      (d != null &&
                  d.year == now.year &&
                  d.month == now.month &&
                  d.day == now.day
              ? today
              : earlier)
          .add(j);
    }
    return cols([
      roundButton(
          'Mark All Read',
          all.any((v) => v['read'] != true)
              ? () => action(() async {
                    await api.send('POST', '/notifications/read-all');
                    if (mounted) refresh();
                  })
              : null,
          height: 44),
      const Gap(8),
      Wrap(spacing: 7, children: [
        for (final i in ['All', 'Unread', 'Borrowing', 'Updates']) noticeChip(i)
      ]),
      if (filtered.isEmpty)
        Padding(
          padding: EdgeInsets.only(
              top: (MediaQuery.sizeOf(context).height * .19)
                  .clamp(85.0, 180.0)
                  .toDouble()),
          child: Center(
              child: Column(children: [
            const CircleAvatar(
                radius: 58,
                backgroundColor: Color(0x20d4af37),
                child: Icon(Icons.notifications_none, size: 60, color: navy)),
            const Gap(21),
            accountTitle('No notifications yet', size: 21),
            const Gap(8),
            accountSub(
                'Borrowing reminders and library updates will appear here. Enjoy a little quiet.',
                size: 13),
          ])),
        ),
      if (today.isNotEmpty) ...[
        blockTitle('Today'),
        for (final a in today) noticeCard(a),
      ],
      if (earlier.isNotEmpty) ...[
        blockTitle('Earlier'),
        for (final a in earlier) noticeCard(a),
      ],
    ]);
  }

  Widget supportBanner({double height = 82}) => SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(alignment: Alignment.center, children: [
            const Positioned.fill(child: ColoredBox(color: sand)),
            const Positioned(
                left: -33,
                top: -22,
                child: CircleAvatar(
                    radius: 65, backgroundColor: Color(0xffece4c5))),
            const Positioned(
                right: -25,
                bottom: -32,
                child: CircleAvatar(
                    radius: 68, backgroundColor: Color(0xffdedfd9))),
            Transform.translate(
                offset: const Offset(-34, -12),
                child: const CircleAvatar(
                    radius: 21,
                    backgroundColor: navy,
                    child: Icon(Icons.person_outline, size: 14, color: paper))),
            Transform.translate(
                offset: const Offset(36, -12),
                child: Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                        color: gold, borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.menu_book_outlined,
                        size: 15, color: navy))),
            Transform.translate(
                offset: const Offset(1, 14),
                child: const CircleAvatar(
                    radius: 20,
                    backgroundColor: paper,
                    child: Icon(Icons.help_outline, size: 13, color: navy))),
          ]),
        ),
      );

  Widget help() {
    final faqs = (staff
            ? [
                (
                  'How do I handle a borrow request?',
                  'Open Requests and review Pending. Approve only when an available copy can be checked out.'
                ),
                (
                  'How do I process a return?',
                  'Open the Returns tab and choose Confirm Received after the book is physically returned.'
                ),
                (
                  'How can I update the catalog?',
                  'Open Books to add, edit, or archive titles. A book with open loans cannot be archived.'
                ),
              ]
            : [
                (
                  'How do I borrow a book?',
                  'Open Explore, select a title and confirm the borrow request. Staff approves available copies.'
                ),
                (
                  'How long can I keep a book?',
                  'Seven days from librarian approval. You can have up to three open loans or requests.'
                ),
                (
                  'What happens if my book is overdue?',
                  'A sample fine is shown in Overdue & Fines. Return the physical book to staff.'
                ),
              ])
        .where((f) =>
            query.isEmpty ||
            f.$1.toLowerCase().contains(query.toLowerCase()) ||
            f.$2.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return cols([
      accountSub('How can we help you?', size: 13),
      const Gap(11),
      CardBox(
          cols([
            supportBanner(),
            const Gap(11),
            searchBar('Search FAQs',
                searchAction: (q) => setState(() => query = q)),
          ]),
          pad: 11,
          radius: 24),
      blockTitle('Quick Support'),
      GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 10,
          mainAxisExtent: 59,
        ),
        children: [
          for (final (title, icon, key) in staff
              ? [
                  ('Borrow Requests', Icons.assignment_outlined, 'queue'),
                  (
                    'Process Returns',
                    Icons.assignment_return_outlined,
                    'returns'
                  ),
                  ('Manage Books', Icons.menu_book_outlined, 'inventory'),
                  ('Account Help', Icons.person_outline, 'settings'),
                ]
              : [
                  ('Borrowing Guide', Icons.menu_book_outlined, 'rules'),
                  ('Return Books', Icons.assignment_return_outlined, 'books'),
                  ('Late Fees', Icons.menu_book_outlined, 'fines'),
                  ('Account Help', Icons.person_outline, 'settings'),
                ])
            CardBox(
              InkWell(
                onTap: () => key == 'returns'
                    ? open('queue', {'initialLane': 'Returns'})
                    : open(key, {}, key == 'books'),
                borderRadius: BorderRadius.circular(15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 13,
                        backgroundColor: sand,
                        child: Icon(icon, size: 17, color: navy)),
                    const SizedBox(width: 7),
                    Flexible(
                        child: Text(title,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700))),
                  ]),
                ),
              ),
              radius: 16,
              pad: 0,
            ),
        ],
      ),
      blockTitle('FAQs'),
      CardBox(
        faqs.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(15),
                child: Text('No matching questions.',
                    style: TextStyle(color: sub)))
            : Theme(
                data: Theme.of(context).copyWith(dividerColor: line),
                child: Column(children: [
                  for (int i = 0; i < faqs.length; i++) ...[
                    if (i != 0) const Divider(height: 1),
                    ExpansionTile(
                      visualDensity: VisualDensity.compact,
                      tilePadding: const EdgeInsets.symmetric(horizontal: 13),
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(faqs[i].$1,
                          style: const TextStyle(fontSize: 14)),
                      childrenPadding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Text(faqs[i].$2,
                            style: const TextStyle(
                                color: sub, fontSize: 12, height: 1.45))
                      ],
                    ),
                  ],
                ]),
              ),
        pad: 0,
        radius: 22,
      ),
      const Gap(13),
      CardBox(
          cols([
            const Text('Contact Support',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Gap(4),
            const Text('Need more help? Our team is here to assist you.',
                style: TextStyle(color: sub, fontSize: 12)),
            const Gap(8),
            roundButton('Contact Support', () => open('contact'), height: 46),
            TextButton(
              onPressed: () => open('contact', {'subject': 'Report a Problem'}),
              style: TextButton.styleFrom(
                  foregroundColor: alert,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft),
              child: const Text('Report a Problem'),
            ),
          ]),
          pad: 14,
          radius: 23),
    ]);
  }

  Widget contact() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: cols([
          accountSub('We’re here to help you.', size: 13),
          const Gap(10),
          supportBanner(height: 90),
          const Gap(14),
          _AccountForm(
            tight: true,
            fields: [
              _AccountField('Full Name', Icons.person_outline,
                  initial: s(user ?? {}, 'name'), readonly: true),
              _AccountField('Email Address', Icons.mail_outline,
                  initial: s(user ?? {}, 'email'), readonly: true),
              _AccountField('Subject', Icons.help_outline,
                  initial: s(row, 'subject', 'Borrowing'),
                  choices: const [
                    'Borrowing',
                    'Returns',
                    'Account Help',
                    'Report a Problem',
                    'Other'
                  ]),
              const _AccountField('Message', null,
                  lines: 5, hint: 'Describe your issue...'),
            ],
            beforeButton: cols([
              const Text(
                  'Your message is kept private and reviewed by the library support team. Do not include passwords or payment details.',
                  style: TextStyle(color: sub, fontSize: 12, height: 1.5)),
              const Gap(24),
            ]),
            button: (tap) => roundButton('Send Message', busy ? null : tap),
            onSend: (v) => action(() async {
              final result = await api.send('POST', '/support/tickets', {
                'subject': v[2].trim(),
                'message': v[3].trim(),
              }) as J;
              if (mounted) replace('supportok', result);
            }),
          ),
          const Gap(11),
          Row(children: [
            Expanded(
                child: _supportShortcut(
                    Icons.mail_outline,
                    'Email Support',
                    () => message(
                        'An external support address hasn’t been configured. Use Send Message.'))),
            const SizedBox(width: 10),
            Expanded(
                child: _supportShortcut(
                    Icons.help_outline, 'Help Center', () => open('support'))),
          ]),
        ]),
      );

  Widget _supportShortcut(IconData icon, String title, VoidCallback tap) =>
      TextButton.icon(
        onPressed: tap,
        icon: Icon(icon, size: 17),
        label: Text(title, textAlign: TextAlign.center),
        style: TextButton.styleFrom(
            foregroundColor: navy,
            backgroundColor: sand,
            minimumSize: const Size(0, 46),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.symmetric(horizontal: 5)),
      );
}

class _AccountField {
  const _AccountField(
    this.label,
    this.icon, {
    this.initial = '',
    this.hint = '',
    this.secret = false,
    this.optional = false,
    this.readonly = false,
    this.lines = 1,
    this.keyboard,
    this.pickDate = false,
    this.choices = const [],
  });
  final String label, initial, hint;
  final IconData? icon;
  final bool secret, optional, readonly, pickDate;
  final int lines;
  final TextInputType? keyboard;
  final List<String> choices;
}

class _AccountForm extends StatefulWidget {
  const _AccountForm(
      {required this.fields,
      required this.button,
      required this.onSend,
      this.beforeButton,
      this.tight = false,
      this.showStrength = false});
  final List<_AccountField> fields;
  final Widget Function(VoidCallback) button;
  final void Function(List<String>) onSend;
  final Widget? beforeButton;
  final bool tight, showStrength;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final formKey = GlobalKey<FormState>();
  final revealed = <int>{};
  late final List<TextEditingController> input =
      widget.fields.map((a) => TextEditingController(text: a.initial)).toList();

  @override
  void dispose() {
    for (final c in input) {
      c.dispose();
    }
    super.dispose();
  }

  void submit() {
    if (formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      widget.onSend([for (final c in input) c.text]);
    }
  }

  InputDecoration decoration(_AccountField f, int i) => InputDecoration(
        hintText: f.hint.isEmpty ? null : f.hint,
        prefixIcon: f.icon == null ? null : Icon(f.icon, size: 19, color: sub),
        prefixIconConstraints:
            const BoxConstraints(minWidth: 46, minHeight: 40),
        hintStyle: const TextStyle(color: sub, fontSize: 14),
        filled: true,
        fillColor: paper,
        contentPadding: EdgeInsets.symmetric(
            horizontal: 14, vertical: widget.tight ? 12 : 16),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: Color(0xffe5e7eb))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: gold)),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: line)),
        suffixIcon: f.secret
            ? IconButton(
                tooltip:
                    revealed.contains(i) ? 'Hide password' : 'Show password',
                onPressed: () => setState(() {
                  if (!revealed.remove(i)) revealed.add(i);
                }),
                icon: Icon(
                    revealed.contains(i)
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: sub),
              )
            : null,
      );

  Future<void> dateInput(int i) async {
    final now = DateTime.now();
    final parsed = DateTime.tryParse(input[i].text);
    final cutoff = DateTime(1900);
    final picked = await showDatePicker(
      context: context,
      initialDate:
          parsed != null && !parsed.isBefore(cutoff) && !parsed.isAfter(now)
              ? parsed
              : DateTime(now.year - 18, now.month, now.day),
      firstDate: cutoff,
      lastDate: now,
      helpText: 'Date of Birth',
    );
    if (picked == null || !mounted) return;
    input[i].text = picked.toIso8601String().split('T').first;
  }

  String? validate(_AccountField f, String? text) {
    if (f.readonly || f.optional) return null;
    if ((text ?? '').trim().isEmpty) return 'Required';
    if (f.keyboard == TextInputType.emailAddress &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  Widget field(_AccountField f, int i) {
    if (f.choices.isNotEmpty) {
      final start =
          f.choices.contains(input[i].text) ? input[i].text : f.choices.first;
      return DropdownButtonFormField<String>(
        isExpanded: true,
        value: start,
        decoration: decoration(f, i),
        items: f.choices
            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
            .toList(),
        onChanged: (v) => input[i].text = v ?? start,
      );
    }
    return TextFormField(
      controller: input[i],
      style: const TextStyle(color: navy, fontSize: 15),
      obscureText: f.secret && !revealed.contains(i),
      enableSuggestions: !f.secret,
      autocorrect: !f.secret,
      readOnly: f.readonly || f.pickDate,
      onTap: f.pickDate ? () => dateInput(i) : null,
      keyboardType: f.keyboard,
      maxLines: f.lines,
      textInputAction: f.lines > 1
          ? TextInputAction.newline
          : i == input.length - 1
              ? TextInputAction.done
              : TextInputAction.next,
      onFieldSubmitted:
          i == input.length - 1 && f.lines == 1 ? (_) => submit() : null,
      validator: (v) => validate(f, v),
      decoration: decoration(f, i),
    );
  }

  Widget strength() => ValueListenableBuilder<TextEditingValue>(
        valueListenable: input[1],
        builder: (context, value, _) {
          final p = value.text;
          final rules = [
            ('10+ characters', p.length >= 10),
            ('Uppercase letter', RegExp(r'[A-Z]').hasMatch(p)),
            ('Number', RegExp(r'[0-9]').hasMatch(p)),
            ('Symbol', RegExp(r'[^a-zA-Z0-9\s]').hasMatch(p)),
          ];
          final score = rules.where((r) => r.$2).length;
          return CardBox(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Password strength',
                    style: TextStyle(color: sub, fontSize: 12)),
                Text(
                    score == 0
                        ? 'Not set'
                        : score == 4
                            ? 'Strong'
                            : score >= 2
                                ? 'Fair'
                                : 'Weak',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: score == 4 ? green : const Color(0xff85660d))),
              ]),
              const Gap(7),
              Row(children: [
                for (var j = 0; j < 4; j++) ...[
                  if (j > 0) const SizedBox(width: 5),
                  Expanded(
                      child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                              color: j < score ? gold : line,
                              borderRadius: BorderRadius.circular(5)))),
                ],
              ]),
              const Gap(6),
              for (final (rule, met) in rules)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 2.6, backgroundColor: met ? gold : line),
                    const SizedBox(width: 7),
                    Text(rule,
                        style:
                            TextStyle(color: met ? navy : sub, fontSize: 11)),
                  ]),
                ),
            ]),
            pad: 13,
            radius: 22,
          );
        },
      );

  @override
  Widget build(BuildContext context) => Form(
        key: formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < widget.fields.length; i++) ...[
            Text(widget.fields[i].label,
                style: const TextStyle(
                    color: navy, fontSize: 13, fontWeight: FontWeight.w500)),
            const Gap(5),
            field(widget.fields[i], i),
            Gap(widget.tight
                ? 9
                : i == widget.fields.length - 1
                    ? 7
                    : 17),
          ],
          if (widget.showStrength) strength(),
          if (widget.beforeButton != null) widget.beforeButton!,
          widget.button(submit),
        ]),
      );
}
