part of 'main.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});
  Widget badge(IconData icon, String title, Color color) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 15),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            RoundIcon(icon, size: 40),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))
          ])));
  Widget activity(BuildContext context, String title, String sub, String points) => SoftCard(
      padding: const EdgeInsets.all(13),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Text(sub, style: TextStyle(fontSize: 11, color: C.muted.tone(context)))
        ])),
        Text(points,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: C.purple.tone(context)))
      ]));
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: AppData.instance,
      builder: (context, _) {
        final d = AppData.instance;
        return ScreenFrame(wide: true, children: [
        const Heading(
            'Your achievements', 'Every contribution makes a difference.'),
        SoftCard(
            color: C.lavender.tone(context),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Your points',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('${d.points}',
                        style: const TextStyle(
                            fontSize: 48, fontWeight: FontWeight.w900)),
                    Text(d.points == 0 ? 'New learner' : 'Active learner',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${d.milestone - d.points} points to next milestone',
                        style: TextStyle(fontSize: 11, color: C.muted.tone(context))),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                        value: d.progress,
                        color: C.purple.tone(context),
                        backgroundColor: C.panel.tone(context),
                        borderRadius: BorderRadius.circular(8))
                  ])),
              const SizedBox(width: 12),
              const Expanded(child: StudyPhoto('study', height: 170))
            ])),
        const SectionTitle('Earned badges'),
        if (d.points == 0) const SoftCard(child: Text('No badges earned yet.'))
        else Row(children: [
          if (d.ownUploads.isNotEmpty) badge(Icons.menu_book_outlined, 'Sharer', C.mint.tone(context)),
          if (d.completed.isNotEmpty) badge(Icons.school_outlined, 'Peer mentor', C.yellow.tone(context)),
          if (d.helpfulCount > 0) badge(Icons.emoji_events_outlined, 'Contributor', C.lavender.tone(context))
        ]),
        const SectionTitle('Contribution history'),
        if (d.points == 0) const SoftCard(child: Text('No contributions yet.')),
        for (final s in d.completed) activity(context, 'Session completed', s.skill, '+50'),
        for (final r in d.ownUploads) activity(context, 'Resource shared', r.title, '+20'),
        for (final r in d.ownUploads)
          if (d.helpfulFor(r).any((id) => id != d.userId))
            activity(context, 'Helpful resource', r.title, '+${d.helpfulFor(r).where((id) => id != d.userId).length * 5}'),
        SoftCard(color: C.mint.tone(context),
            child: InfoLine(Icons.star_outline_rounded, 'Peer rating: ${d.ratingFor(d.userId)}'))
      ]);
      });
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  Widget menu(BuildContext context, String title, String sub, IconData icon, VoidCallback tap) =>
      SoftCard(
          padding: const EdgeInsets.all(12),
          onTap: tap,
          child: Row(children: [
            RoundIcon(icon, color: C.bg.tone(context), size: 40),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(sub,
                      style: TextStyle(fontSize: 11, color: C.muted.tone(context)))
                ])),
            const Icon(Icons.chevron_right_rounded, size: 19)
          ]));
  void edit(BuildContext context) => sheet(context, const EditProfilePanel());

  /// Ask first, then sign out. MainShell hears the change and opens Welcome.
  void signOut(BuildContext context) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
              title: const Text('Sign out?'),
              content: const Text(
                  'You will need your email and password to sign in again.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await AuthService.instance.signOut();
                    },
                    child: const Text('Sign out'))
              ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final u = AuthService.instance.currentUser;
        final d = AppData.instance;
        if (u == null) return const SizedBox.shrink();
        return PageBody(wide: true, children: [
          Row(children: [
            const Spacer(),
            RoundIcon(Icons.edit_outlined, onTap: () => edit(context))
          ]),
          const Heading('My Profile'),
          SoftCard(
              color: C.lavender.tone(context),
              child: Column(children: [
                Avatar(u.initials, color: C.panel.tone(context), size: 80),
                const SizedBox(height: 12),
                Text(u.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800)),
                Text('${u.program} / ${u.regNo}',
                    style: TextStyle(fontSize: 12, color: C.muted.tone(context))),
                Text(u.email,
                    style: TextStyle(fontSize: 12, color: C.muted.tone(context))),
                if (u.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(u.bio, textAlign: TextAlign.center)
                ],
                const SizedBox(height: 8),
                Tag(u.role == UserRole.moderator ? 'Moderator' : 'Student',
                    color: C.panel.tone(context))
              ])),
          Row(children: [
            Expanded(
                child: SoftCard(
                    color: C.mint.tone(context),
                    child: Column(children: [
                      Text('${d.points} points',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      Text('Contributions', style: TextStyle(fontSize: 11))
                    ]))),
            SizedBox(width: 10),
            Expanded(
                child: SoftCard(
                    color: C.yellow.tone(context),
                    child: Column(children: [
                      Text(d.ratingFor(u.id),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      Text('Peer rating', style: TextStyle(fontSize: 11))
                    ])))
          ]),
          menu(context, 'Edit profile', 'Name, program, semester and bio',
              Icons.edit_outlined, () => edit(context)),
          menu(context,
              'Manage my skills',
              'Teach and learn preferences',
              Icons.swap_horiz_rounded,
              () => push(context, const ManageSkillsScreen(),
                  need: Permission.manageSkills)),
          menu(context,
              'Achievements',
              'Badges and contribution history',
              Icons.emoji_events_outlined,
              () => push(context, const AchievementsScreen(),
                  need: Permission.useApp)),
          menu(context,
              'Notifications',
              'See your requests and updates',
              Icons.notifications_none_rounded,
              () => sheet(context, const NotificationPanel())),
          menu(context, 'Sign out', 'Return to welcome screen', Icons.logout_rounded,
              () => signOut(context))
        ]);
      });
}

/// Edit name and program. Same format checks as sign-up.
class EditProfilePanel extends StatefulWidget {
  const EditProfilePanel({super.key});
  @override
  State<EditProfilePanel> createState() => _EditProfilePanelState();
}

class _EditProfilePanelState extends State<EditProfilePanel> {
  final _form = GlobalKey<FormState>();
  late final AppUser? _user = AuthService.instance.currentUser;
  late final _name = TextEditingController(text: _user?.fullName ?? '');
  late final _bio = TextEditingController(text: _user?.bio ?? '');
  late String _program = _user?.program ?? programOptions.first;
  bool _loading = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance
          .updateProfile(fullName: _name.text, program: _program, bio: _bio.text);
      if (!mounted) return;
      demo(context, 'Profile updated.');
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = programOptions.contains(_program)
        ? programOptions
        : [_program, ...programOptions];
    return Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Heading('Edit profile'),
          LabelField('Full name', 'Name',
              controller: _name,
              validator: Validators.fullName,
              formatters: [LengthLimitingTextInputFormatter(50)]),
          SelectField('Program / semester', options,
              initial: _program, validator: Validators.program, onChanged: (v) {
            if (v != null) _program = v;
          }),
          LabelField('Bio', 'A little about you', lines: 3, controller: _bio),
          ErrorBanner(_error),
          PrimaryButton('Save changes', _save, loading: _loading)
        ]));
  }
}
