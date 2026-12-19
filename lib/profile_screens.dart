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
  Widget activity(String title, String sub, String points) => SoftCard(
      padding: const EdgeInsets.all(13),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Text(sub, style: const TextStyle(fontSize: 11, color: C.muted))
        ])),
        Text(points,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: C.purple))
      ]));
  @override
  Widget build(BuildContext context) => ScreenFrame(wide: true, children: [
        const Heading(
            'Your achievements', 'Every contribution makes a difference.'),
        SoftCard(
            color: C.lavender,
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Your points',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const Text('120',
                        style: TextStyle(
                            fontSize: 48, fontWeight: FontWeight.w900)),
                    const Text('Active learner',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    const Text('80 points to next milestone',
                        style: TextStyle(fontSize: 11, color: C.muted)),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                        value: .6,
                        color: C.purple,
                        backgroundColor: Colors.white,
                        borderRadius: BorderRadius.circular(8))
                  ])),
              const SizedBox(width: 12),
              const Expanded(child: StudyPhoto('study', height: 170))
            ])),
        const SectionTitle('Earned badges'),
        Row(children: [
          badge(Icons.menu_book_outlined, 'Sharer', C.mint),
          const SizedBox(width: 8),
          badge(Icons.school_outlined, 'Peer mentor', C.yellow),
          const SizedBox(width: 8),
          badge(Icons.emoji_events_outlined, 'Contributor', C.lavender)
        ]),
        const SectionTitle('Contribution history'),
        activity('Session completed', 'Flutter basics', '+50'),
        activity('Resource shared', 'Data Structures paper', '+20'),
        activity('Helpful resource', 'Lecture notes', '+5'),
        const SoftCard(
            color: C.mint,
            child: InfoLine(
                Icons.star_outline_rounded, 'Peer rating: 4.8 / 5 (sample)'))
      ]);
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  Widget menu(String title, String sub, IconData icon, VoidCallback tap) =>
      SoftCard(
          padding: const EdgeInsets.all(12),
          onTap: tap,
          child: Row(children: [
            RoundIcon(icon, color: C.bg, size: 40),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(sub,
                      style: const TextStyle(fontSize: 11, color: C.muted))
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
        if (u == null) return const SizedBox.shrink();
        return PageBody(wide: true, children: [
          Row(children: [
            const Spacer(),
            RoundIcon(Icons.edit_outlined, onTap: () => edit(context))
          ]),
          const Heading('My Profile'),
          SoftCard(
              color: C.lavender,
              child: Column(children: [
                Avatar(u.initials, color: Colors.white, size: 80),
                const SizedBox(height: 12),
                Text(u.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800)),
                Text('${u.program} / ${u.regNo}',
                    style: const TextStyle(fontSize: 12, color: C.muted)),
                Text(u.email,
                    style: const TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 8),
                Tag(u.role == UserRole.moderator ? 'Moderator' : 'Student',
                    color: Colors.white)
              ])),
          const Row(children: [
            Expanded(
                child: SoftCard(
                    color: C.mint,
                    child: Column(children: [
                      Text('120 points',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      Text('Contributions', style: TextStyle(fontSize: 11))
                    ]))),
            SizedBox(width: 10),
            Expanded(
                child: SoftCard(
                    color: C.yellow,
                    child: Column(children: [
                      Text('4.8 / 5',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      Text('Peer rating', style: TextStyle(fontSize: 11))
                    ])))
          ]),
          menu('Edit profile', 'Name, program and semester',
              Icons.edit_outlined, () => edit(context)),
          menu(
              'Manage my skills',
              'Teach and learn preferences',
              Icons.swap_horiz_rounded,
              () => push(context, const ManageSkillsScreen(),
                  need: Permission.manageSkills)),
          menu(
              'Achievements',
              'Badges and contribution history',
              Icons.emoji_events_outlined,
              () => push(context, const AchievementsScreen(),
                  need: Permission.useApp)),
          menu(
              'Notifications',
              'See your sample updates',
              Icons.notifications_none_rounded,
              () => sheet(context, const NotificationPanel())),
          menu('Sign out', 'Return to welcome screen', Icons.logout_rounded,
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
  late String _program = _user?.program ?? programOptions.first;
  bool _loading = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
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
          .updateProfile(fullName: _name.text, program: _program);
      if (!mounted) return;
      Navigator.pop(context);
      demo(context, 'Profile updated.');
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
          const LabelField('Bio', 'A little about you', lines: 3),
          ErrorBanner(_error),
          PrimaryButton('Save changes', _save, loading: _loading)
        ]));
  }
}
