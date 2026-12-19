part of 'main.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  void select(int i) => setState(() => index = i);

  // AUTHORIZATION: as soon as the user signs out or the session expires,
  // leave the protected area and go back to the welcome screen.
  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted && !AuthService.instance.isSignedIn) welcome(context);
  }

  static const icons = [
    Icons.home_rounded,
    Icons.menu_book_rounded,
    Icons.swap_horiz_rounded,
    Icons.calendar_month_rounded,
    Icons.person_outline_rounded
  ];
  static const labels = ['Home', 'Library', 'Swap', 'Sessions', 'Profile'];

  @override
  Widget build(BuildContext context) {
    // Large screens use a side menu; phones and small tablets the bottom bar.
    final size = MediaQuery.sizeOf(context);
    final sideMenu = size.width >= 840 && size.height >= 500;
    return Scaffold(
        body: SafeArea(
            bottom: false,
            child: Row(children: [
              if (sideMenu)
                NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: Colors.white,
                    indicatorColor: C.lavender,
                    destinations: [
                      for (var i = 0; i < labels.length; i++)
                        NavigationRailDestination(
                            icon: Icon(icons[i], color: C.ink),
                            label: Text(labels[i]))
                    ]),
              Expanded(
                  key: const ValueKey('page'),
                  child: ListenableBuilder(
                      listenable: AppData.instance,
                      builder: (_, __) => IndexedStack(index: index, children: [
                            // Not const: these rebuild when AppData changes.
                            HomeScreen(onNavigate: select),
                            LibraryScreen(),
                            const DiscoverSkillsScreen(),
                            SessionsScreen(),
                            const ProfileScreen()
                          ])))
            ])),
        bottomNavigationBar: sideMenu
            ? null
            : SafeArea(
                top: false,
                child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Container(
                            margin: const EdgeInsets.fromLTRB(12, 5, 12, 8),
                            padding: const EdgeInsets.symmetric(
                                vertical: 7, horizontal: 4),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28)),
                            child: Row(
                                children: List.generate(5, (i) {
                              return Expanded(
                                  child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => select(i),
                                      child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 4),
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                    width: 44,
                                                    height: 30,
                                                    decoration: BoxDecoration(
                                                        color: index == i
                                                            ? C.lavender
                                                            : Colors
                                                                .transparent,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20)),
                                                    child: Icon(icons[i],
                                                        size: 21,
                                                        color: C.ink)),
                                                const SizedBox(height: 3),
                                                Text(labels[i],
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: index == i
                                                            ? FontWeight.w800
                                                            : FontWeight.w500,
                                                        color: C.ink))
                                              ]))));
                            })))))));
  }
}

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});
  Widget tile(String title, String sub, IconData icon, Color color,
          VoidCallback onTap) =>
      SoftCard(
          color: color,
          onTap: onTap,
          child: Row(children: [
            RoundIcon(icon, size: 48),
            const SizedBox(width: 13),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4)),
                  const SizedBox(height: 5),
                  Text(sub,
                      style: const TextStyle(color: C.muted, fontSize: 12))
                ])),
            const SizedBox(width: 8),
            const RoundIcon(Icons.arrow_forward_rounded, size: 34)
          ]));
  Widget photoTile(String title, String sub, String photo, Color color,
          VoidCallback tap) =>
      SoftCard(
          color: color,
          onTap: tap,
          padding: const EdgeInsets.all(10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            StudyPhoto(photo, height: 105),
            const SizedBox(height: 9),
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(sub, style: const TextStyle(fontSize: 11, color: C.muted)),
            const SizedBox(height: 10),
            const Align(
                alignment: Alignment.centerRight,
                child: RoundIcon(Icons.arrow_forward_rounded, size: 30))
          ]));
  String nextSession(BuildContext context) {
    final s = AppData.instance.nextSession;
    if (s == null) return 'No session yet';
    return '${s.skill} with ${s.partner} / ${MaterialLocalizations.of(context).formatMediumDate(s.start)}';
  }

  @override
  Widget build(BuildContext context) => PageBody(wide: true, children: [
        Row(children: [
          ListenableBuilder(
              listenable: AuthService.instance,
              builder: (context, child) {
                final u = AuthService.instance.currentUser;
                return Expanded(
                    child: Row(children: [
                  Avatar(u?.initials ?? '?', size: 45),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Hello, ${u?.firstName ?? 'there'}!',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const Text('Ready to learn something new?',
                            style: TextStyle(fontSize: 11, color: C.muted))
                      ]))
                ]));
              }),
          RoundIcon(Icons.notifications_none_rounded,
              onTap: () => sheet(context, const NotificationPanel()))
        ]),
        const SizedBox(height: 25),
        const Heading('Your learning hub'),
        SearchBox('Find notes, papers or skills',
            filter: () => sheet(context, const FilterPanel())),
        SoftCard(
            color: C.lavender,
            onTap: () => push(context, const AchievementsScreen()),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const RoundIcon(Icons.emoji_events_outlined, size: 44),
                const SizedBox(width: 12),
                const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Your contributions',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      Text('120 points / Active learner',
                          style: TextStyle(fontSize: 12, color: C.muted))
                    ])),
                const Icon(Icons.arrow_forward_rounded, size: 20)
              ]),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                  value: .6,
                  minHeight: 8,
                  color: C.purple,
                  backgroundColor: Colors.white,
                  borderRadius: BorderRadius.circular(20))
            ])),
        PhotoBanner(
            'Academic Library', 'Past papers, notes & lab manuals', 'library',
            color: C.mint, onTap: () => onNavigate(1)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: photoTile('Skill Swap', 'Teach and learn with peers',
                  'swap', C.lavender, () => onNavigate(2))),
          const SizedBox(width: 10),
          Expanded(
              child: photoTile('Next session', nextSession(context), 'session',
                  C.yellow, () => onNavigate(3)))
        ]),
      ]);
}

class NotificationPanel extends StatelessWidget {
  const NotificationPanel({super.key});
  @override
  Widget build(BuildContext context) =>
      const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Heading('Notifications', 'Sample updates from your community.'),
        SoftCard(
            color: C.lavender,
            child: InfoLine(Icons.person_add_alt_1_outlined,
                'Ayesha accepted your connection request.')),
        SoftCard(
            color: C.mint,
            child: InfoLine(Icons.calendar_today_outlined,
                'Reminder: Flutter basics on Thursday.')),
        SoftCard(
            child: InfoLine(
                Icons.thumb_up_outlined, 'Someone marked your notes helpful.'))
      ]);
}

class FilterPanel extends StatelessWidget {
  const FilterPanel({super.key});
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Filters'),
        const SelectField('Program', ['All programs', 'BSIT', 'BSCS', 'BSSE']),
        const SelectField('Semester', [
          'All semesters',
          'Semester 1',
          'Semester 2',
          'Semester 3',
          'Semester 4',
          'Semester 5'
        ]),
        const SelectField(
            'Resource type', ['All types', 'Past papers', 'Notes', 'Labs']),
        PrimaryButton('Apply filters', () {
          Navigator.pop(context);
        })
      ]);
}
