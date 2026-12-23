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
                    backgroundColor: C.panel.tone(context),
                    indicatorColor: C.mint.tone(context),
                    destinations: [
                      for (var i = 0; i < labels.length; i++)
                        NavigationRailDestination(
                            icon: Icon(icons[i], color: C.ink.tone(context)),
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
                            ProfileScreen()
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
                                color: C.panel.tone(context),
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
                                                            ? C.green
                                                            : Colors
                                                                .transparent,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20)),
                                                    child: Icon(icons[i],
                                                        size: 21,
                                                        color: index == i ? C.bg : C.ink.tone(context))),
                                                const SizedBox(height: 3),
                                                Text(labels[i],
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: index == i
                                                            ? FontWeight.w800
                                                            : FontWeight.w500,
                                                        color: C.ink.tone(context)))
                                              ]))));
                            })))))));
  }
}

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppData get d => AppData.instance;
  String query = '';
  ResourceFilter filter = const ResourceFilter();
  bool get searching => query.trim().isNotEmpty || filter.active;
  List<Resource> get matches => d.resources.where((r) => filter.matches(r, query)).toList();
  List<Peer> get matchingPeers => filter.type == 0 ? d.peers.where((p) => p.matches(query) && filter.matchesProgram(p.program)).toList() : [];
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
                      style: TextStyle(color: C.muted.tone(context), fontSize: 12))
                ])),
            const SizedBox(width: 8),
            const RoundIcon(Icons.arrow_forward_rounded, size: 34)
          ]));
  Widget photoTile(String title, String sub, String photo, Color color,
          VoidCallback tap) =>
      SoftCard(
          color: photo == 'swap' ? C.gold : const Color(0xFFB6C9D3),
          onTap: tap,
          padding: const EdgeInsets.all(10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: SubjectArt(title, size: 100, clear: true)),
            const SizedBox(height: 9),
            Text(title,
                style:
                    const TextStyle(color: C.bg, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(sub, style: const TextStyle(fontSize: 11, color: C.bg)),
            const SizedBox(height: 10),
            const Align(
                alignment: Alignment.centerRight,
                child: RoundIcon(Icons.arrow_forward_rounded, size: 30))
          ]));
  String nextSession(BuildContext context) {
    final s = d.sessionsWith(1).where((s) => s.shared && s.start.isAfter(DateTime.now())).firstOrNull;
    if (s == null) return 'No confirmed session yet';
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
                  CircleAvatar(radius: 23, backgroundColor: C.green, foregroundColor: C.bg, child: Text(u?.initials ?? '?', style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Hello, ${u?.firstName ?? 'there'}!',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('Ready to learn something new?',
                            style: TextStyle(fontSize: 11, color: C.muted.tone(context)))
                      ]))
                ]));
              }),
          IconButton(
            tooltip: _lightMode.value ? 'Switch to dark mode' : 'Switch to light mode',
            style: IconButton.styleFrom(backgroundColor: C.yellow.tone(context),
              foregroundColor: C.gold.tone(context)),
            onPressed: () => _lightMode.value = !_lightMode.value,
            icon: Icon(_lightMode.value ? Icons.dark_mode_outlined : Icons.light_mode_outlined)),
          const SizedBox(width: 6),
          RoundIcon(Icons.notifications_none_rounded,
              onTap: () => sheet(context, const NotificationPanel()))
        ]),
        const SizedBox(height: 25),
        Padding(padding: const EdgeInsets.only(bottom: 20),
          child: Text.rich(TextSpan(children: [
            const TextSpan(text: 'Your '),
            TextSpan(text: 'learning', style: TextStyle(color: C.green.tone(context))),
            const TextSpan(text: ' hub')
          ]), style: const TextStyle(fontSize: 35, height: 1.1, letterSpacing: -1.2, fontWeight: FontWeight.w600))),
        SearchBox('Find notes, papers or skills',
            onChanged: (v) => setState(() => query = v),
            filter: () => sheet(context, FilterPanel(initial: filter,
                onApply: (v) => setState(() => filter = v)))),
        if (searching) ...[
          const SectionTitle('Matching resources'),
          if (matches.isEmpty) const SoftCard(child: Text('No matching resources.')),
          for (final r in matches)
            tile(r.title, r.sub, Icons.description_outlined, C.mint.tone(context),
                () => push(context, PdfViewerScreen(r))),
          if (filter.type == 0) ...[
            const SectionTitle('Matching students'),
            if (matchingPeers.isEmpty) const SoftCard(child: Text('No matching students.')),
            for (final p in matchingPeers)
              tile(p.name, [...p.teach, ...p.learn].join(', '), Icons.person_outline, p.color,
                  () => push(context, StudentDetailsScreen(peer: p)))
          ]
        ] else ...[
        SoftCard(
          onTap: () => push(context, const AchievementsScreen()),
          child: Column(children: [
            Row(children: [
              const Expanded(child: Text('Your contributions', style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w600))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: C.mint.tone(context), borderRadius: BorderRadius.circular(18)), child: Text('${d.points} pts', style: TextStyle(color: C.green.tone(context), fontWeight: FontWeight.bold))),
              Icon(Icons.chevron_right_rounded, color: C.green.tone(context))
            ]),
            const SizedBox(height: 20),
            Row(children: [
              _Metric('Uploads', d.ownUploads.length, C.green.tone(context)),
              _Metric('Sessions', d.completed.length, C.gold.tone(context)),
              _Metric('Helpful', d.helpfulCount, const Color(0xFFFFA898).tone(context))
            ]),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: d.progress, color: C.green.tone(context),
                backgroundColor: C.line.tone(context), borderRadius: BorderRadius.circular(10)),
            const SizedBox(height: 6),
            Text('${d.milestone - d.points} points to next milestone',
                style: TextStyle(color: C.muted.tone(context), fontSize: 12))
          ])),
        const SectionTitle('Explore'),
        PhotoBanner(
            'Academic Library', 'Past papers, notes & lab manuals', 'library',
            color: C.mint.tone(context), onTap: () => widget.onNavigate(1)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: photoTile('Skill Swap', 'Teach and learn with peers',
                  'swap', C.lavender.tone(context), () => widget.onNavigate(2))),
          const SizedBox(width: 10),
          Expanded(
              child: photoTile('Next session', nextSession(context), 'session',
                  C.yellow.tone(context), () => widget.onNavigate(3)))
        ]),
        ]
      ]);
}

class NotificationPanel extends StatelessWidget {
  const NotificationPanel({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AppData.instance, builder: (context, _) {
        final d = AppData.instance;
        final requests = d.connections.where((c) =>
            c.status == 'pending' && c.recipient == d.userId).toList();
        final incoming = d.sharedSessions.where((s) =>
            s.status == 0 && s.recipientId == d.userId).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Heading('Notifications', 'Requests from your community.'),
          if (d.syncError != null) ErrorBanner(d.syncError),
          for (final c in requests)
            SoftCard(color: C.lavender.tone(context), child: InfoLine(Icons.person_add_alt_1_outlined,
                '${d.peers.where((p) => p.id == c.requester).firstOrNull?.name ?? 'A student'} sent a connection request. Open Skill Swap to respond.')),
          for (final s in incoming)
            SoftCard(color: C.mint.tone(context), child: InfoLine(Icons.calendar_today_outlined,
                '${s.partner} requested a session: ${s.skill}. Open Sessions to respond.')),
          if (requests.isEmpty && incoming.isEmpty)
            const SoftCard(child: Text('No new requests.'))
        ]);
      });
}

class ResourceFilter {
  final String program, semester;
  final int type;
  const ResourceFilter({this.program = 'All programs',
      this.semester = 'All semesters', this.type = 0});
  ResourceFilter copyWith({int? type}) => ResourceFilter(
      program: program, semester: semester, type: type ?? this.type);
  bool get active => program != 'All programs' || semester != 'All semesters' || type != 0;
  bool matchesProgram(String value) {
    final text = value.toLowerCase();
    final semesterNumber = semester.split(' ').last;
    return (program == 'All programs' || text.contains(program.toLowerCase())) &&
      (semester == 'All semesters' ||
        RegExp(r'\bsem(?:ester)?\s*' + semesterNumber + r'\b', caseSensitive: false).hasMatch(text));
  }
  bool matches(Resource r, String query) =>
      (type == 0 || r.type == type) &&
      (r.programs.isEmpty ? matchesProgram(r.sub) : r.programs.any(matchesProgram)) &&
      '${r.title} ${r.sub} ${r.desc} ${r.file}'.toLowerCase().contains(query.trim().toLowerCase());
}

class FilterPanel extends StatefulWidget {
  final ResourceFilter initial;
  final ValueChanged<ResourceFilter>? onApply;
  const FilterPanel({super.key, this.initial = const ResourceFilter(), this.onApply});
  @override
  State<FilterPanel> createState() => _FilterPanelState();
}
class _FilterPanelState extends State<FilterPanel> {
  late String program = widget.initial.program;
  late String semester = widget.initial.semester;
  late int type = widget.initial.type;
  static const types = ['All types', 'Past papers', 'Notes', 'Labs', 'Assignments'];
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Filters'),
        SelectField('Program', const ['All programs', 'BSIT', 'BSCS', 'BSSE'],
            initial: program, onChanged: (v) => program = v!),
        SelectField('Semester', ['All semesters', for (int i = 1; i <= 8; i++) 'Semester $i'],
            initial: semester, onChanged: (v) => semester = v!),
        SelectField('Resource type', types, initial: types[type],
            onChanged: (v) => type = types.indexOf(v!)),
        PrimaryButton('Apply filters', () {
          widget.onApply?.call(ResourceFilter(program: program, semester: semester, type: type));
          Navigator.pop(context);
        })
      ]);
}

class _Metric extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _Metric(this.label, this.count, this.color);
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Tooltip(message: 'Share of total points from $label', child: SizedBox.square(dimension: 66, child: Stack(alignment: Alignment.center, children: [
      Positioned.fill(child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 650), curve: Curves.easeOutCubic,
        tween: Tween(begin: 0.0, end: AppData.instance.points == 0 ? 0.0 : count * (label == 'Uploads' ? 20 : label == 'Sessions' ? 50 : 5) / AppData.instance.points),
        builder: (_, value, child) => CircularProgressIndicator(
          value: value, strokeCap: StrokeCap.round, strokeWidth: 5,
          color: color, backgroundColor: color.withAlpha(78)))),
      DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: color.withAlpha(24)), child: SizedBox.square(dimension: 55, child: Center(child: Text('$count', style: TextStyle(color: color, fontSize: 21, fontWeight: FontWeight.w700)))))
    ]))),
    const SizedBox(height: 10),
    Text(label, style: TextStyle(color: color, fontSize: 12))
  ]));
}
