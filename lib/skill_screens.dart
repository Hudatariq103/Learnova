part of 'main.dart';

class Peer {
  final String id, name, initials, program, bio;
  final List<String> teach, learn;
  final Color color;
  Peer(this.id, this.name, this.initials, this.program, this.bio,
      this.teach, this.learn, this.color);
  factory Peer.fromJson(String id, Map<String, dynamic> j) {
    final name = (j['fullName'] as String).trim();
    final words = name.split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    return Peer(id, name, words.isEmpty ? '?' :
        (words.first[0] + (words.length > 1 ? words.last[0] : '')).toUpperCase(),
        j['program'] as String? ?? '', j['bio'] as String? ?? '',
        List<String>.from(j['teach'] ?? []), List<String>.from(j['learn'] ?? []),
        [C.mint, C.lavender, C.yellow][id.hashCode.abs() % 3]);
  }
  bool matches(String q) => [name, program, ...teach, ...learn].join(' ').toLowerCase().contains(q.trim().toLowerCase());
}

Future<void> swapAction(BuildContext context, Future<void> Function() action,
    String success) async {
  try {
    await action();
    if (context.mounted) demo(context, success);
  } catch (_) {
    if (context.mounted) demo(context, 'Could not save. Check the connection or request status.');
  }
}

class DiscoverSkillsScreen extends StatefulWidget {
  const DiscoverSkillsScreen({super.key});
  @override
  State<DiscoverSkillsScreen> createState() => _DiscoverSkillsScreenState();
}

class _DiscoverSkillsScreenState extends State<DiscoverSkillsScreen> {
  int tab = 0;
  String query = '';
  AppData get d => AppData.instance;
  List<Peer> get shown => d.peers.where((p) {
    final c = d.connectionWith(p.id);
    return p.matches(query) && (tab == 0 ||
        (tab == 1 && c?.status == 'accepted') ||
        (tab == 2 && c?.status == 'pending' && c?.recipient == d.userId));
  }).toList();
  Widget peer(Peer p) {
    final c = d.connectionWith(p.id);
    return SoftCard(
      color: p.color,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(p.initials, color: C.panel.tone(context)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text(p.program, style: TextStyle(color: C.muted.tone(context), fontSize: 11)),
                Text('${d.ratingFor(p.id)} · ${d.completedWith(p.id)} sessions with you',
                    style: TextStyle(color: C.muted.tone(context), fontSize: 11))
              ])),
          RoundIcon(Icons.arrow_outward_rounded, size: 32,
              onTap: () => push(context, StudentDetailsScreen(peer: p)))
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 7, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
            children: [const Text('Teaches', style: TextStyle(fontSize: 11)),
              if (p.teach.isEmpty) Tag('None added', color: C.panel.tone(context)),
              for (final skill in p.teach) Tag(skill, color: C.panel.tone(context))]),
        const SizedBox(height: 7),
        Wrap(spacing: 7, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
            children: [const Text('Wants to learn', style: TextStyle(fontSize: 11)),
              if (p.learn.isEmpty) Tag('None added', color: C.yellow.tone(context)),
              for (final skill in p.learn) Tag(skill, color: C.yellow.tone(context))]),
        const SizedBox(height: 12),
        if (c?.status == 'pending' && c?.recipient == d.userId)
          Row(children: [
            Expanded(child: SmallButton('Accept', () => swapAction(context, () => d.respond(c!, true), 'Connection accepted.'))),
            const SizedBox(width: 8),
            Expanded(child: SmallButton('Decline', () => swapAction(context, () => d.respond(c!, false), 'Connection declined.')))
          ])
        else if (c?.status == 'pending')
          Tag('Request sent', color: C.panel.tone(context))
        else
          SizedBox(width: double.infinity,
              child: SmallButton(c?.status == 'accepted' ? 'Book a session' : 'Connect', () {
                if (c?.status == 'accepted') {
                  push(context, BookSessionScreen(peer: p), need: Permission.bookSession);
                } else {
                  push(context, StudentDetailsScreen(peer: p));
                }
              }))
      ]));
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) => PageBody(wide: true, children: [
        Row(children: [
          const Spacer(),
          RoundIcon(Icons.tune_rounded,
              onTap: () => push(context, const ManageSkillsScreen(), need: Permission.manageSkills))
        ]),
        const Heading('Skill Swap', 'Discover peers and exchange knowledge.'),
        SearchBox('Search a skill or student', onChanged: (v) => setState(() => query = v)),
        PillTabs(const ['Discover', 'Connections', 'Requests'], tab,
            (i) => setState(() => tab = i)),
        if (tab == 0)
          const PhotoBanner('Better together', 'Teach what you know. Learn something new.', 'swap'),
        SectionTitle(tab == 0 ? 'Recommended for you' : tab == 1 ? 'Your connections' : 'Incoming requests'),
        if (d.syncError != null) ErrorBanner(d.syncError),
        if (d.peersLoading) const SoftCard(child: Text('Loading students...'))
        else if (shown.isEmpty) const SoftCard(child: Text('No matching students here yet.'))
        else ...shown.map(peer),
        const SizedBox(height: 5),
        PrimaryButton('Manage my skills',
            () => push(context, const ManageSkillsScreen(), need: Permission.manageSkills),
            icon: Icons.edit_outlined)
      ]));
}

class StudentDetailsScreen extends StatelessWidget {
  final Peer? peer;
  const StudentDetailsScreen({super.key, this.peer});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppData.instance,
    builder: (context, _) {
      final d = AppData.instance;
      final p = d.peers.where((x) => x.id == peer?.id).firstOrNull ?? peer;
      if (p == null) return const ScreenFrame(children: [Heading('Student profile'), SoftCard(child: Text('Choose a student from Skill Swap.'))]);
      final c = d.connectionWith(p.id);
      return ScreenFrame(children: [
        const Heading('Student profile'),
        SoftCard(color: C.lavender.tone(context), child: Column(children: [
          Avatar(p.initials, color: C.panel.tone(context), size: 82),
          const SizedBox(height: 12),
          Text(p.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
          Text(p.program, style: TextStyle(color: C.muted.tone(context), fontSize: 13))
        ])),
        Row(children: [
          Expanded(child: SoftCard(color: C.mint.tone(context), child: Column(children: [
            const Icon(Icons.star_outline_rounded),
            Text(d.ratingFor(p.id), textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const Text('Peer rating', style: TextStyle(fontSize: 11))
          ]))),
          const SizedBox(width: 10),
          Expanded(child: SoftCard(color: C.yellow.tone(context), child: Column(children: [
            const Icon(Icons.calendar_today_outlined),
            Text('${d.completedWith(p.id)}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const Text('Completed with you', textAlign: TextAlign.center, style: TextStyle(fontSize: 11))
          ])))
        ]),
        const SectionTitle('About'),
        Text(p.bio.isEmpty ? 'No bio yet.' : p.bio),
        const SectionTitle('Skills I teach'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (p.teach.isEmpty) const Text('No skills added yet.'),
          for (final skill in p.teach) Tag(skill, color: C.mint.tone(context))]),
        const SectionTitle('Skills I want to learn'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (p.learn.isEmpty) const Text('No skills added yet.'),
          for (final skill in p.learn) Tag(skill)]),
        const SizedBox(height: 30),
        if (c?.status == 'pending' && c?.recipient == d.userId)
          Row(children: [
            Expanded(child: SmallButton('Accept', () => swapAction(context, () => d.respond(c!, true), 'Connection accepted.'))),
            const SizedBox(width: 8),
            Expanded(child: SmallButton('Decline', () => swapAction(context, () => d.respond(c!, false), 'Connection declined.')))
          ])
        else if (c?.status == 'pending')
          const SoftCard(child: Text('Connection request sent.'))
        else if (c?.status == 'accepted')
          PrimaryButton('Book a session', () => push(context, BookSessionScreen(peer: p), need: Permission.bookSession))
        else
          PrimaryButton('Send connection request',
              () => swapAction(context, () => d.connect(p), 'Connection request sent.'),
              icon: Icons.person_add_alt_1_rounded)
      ]);
    });
}

class ManageSkillsScreen extends StatelessWidget {
  const ManageSkillsScreen({super.key});

  /// Adds a new skill, or renames [old] when it is given.
  void editSkill(BuildContext context, List<String> skills, [String? old]) {
    final form = GlobalKey<FormState>();
    var name = old ?? '';
    sheet(
        context,
        Form(
            key: form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Heading(old == null ? 'Add a skill' : 'Edit skill'),
                  LabelField('Skill name', 'e.g. Flutter',
                      initial: old,
                      formatters: [LengthLimitingTextInputFormatter(30)],
                      onChanged: (v) => name = v.trim(),
                      validator: (_) {
                        if (name.isEmpty) return 'Please enter a skill';
                        final exists = skills.any((s) =>
                            s != old && s.toLowerCase() == name.toLowerCase());
                        return exists
                            ? 'This skill is already in your list'
                            : null;
                      }),
                  PrimaryButton('Save skill', () {
                    if (!form.currentState!.validate()) return;
                    old == null
                        ? skills.add(name)
                        : skills[skills.indexOf(old)] = name;
                    AppData.instance.save();
                    Navigator.pop(context);
                  })
                ])));
  }

  Widget skillGroup(BuildContext context, String title, String sub,
          List<String> skills, Color color) =>
      SoftCard(
          color: color,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(sub, style: TextStyle(color: C.muted.tone(context), fontSize: 12)),
            const SizedBox(height: 12),
            if (skills.isEmpty) const Text('No skills added yet.'),
            for (final s in skills) ...[
              Container(
                  padding: const EdgeInsets.fromLTRB(14, 0, 3, 0),
                  decoration: BoxDecoration(
                      color: C.panel.tone(context),
                      borderRadius: BorderRadius.circular(30)),
                  child: Row(children: [
                    Expanded(
                        child: Text(s,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    IconButton(
                        onPressed: () => editSkill(context, skills, s),
                        icon: const Icon(Icons.edit_outlined, size: 18)),
                    IconButton(
                        onPressed: () => confirm(context, 'Remove skill?',
                                '$s will be removed from your list.', () {
                              skills.remove(s);
                              AppData.instance.save();
                            }),
                        icon: const Icon(Icons.close_rounded, size: 18))
                  ])),
              const SizedBox(height: 7)
            ],
            TextButton.icon(
                onPressed: () => editSkill(context, skills),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add a skill'))
          ]));
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AppData.instance,
      builder: (context, _) => ScreenFrame(wide: true, children: [
            const Heading(
                'My skills', 'Build a profile that helps others find you.'),
            skillGroup(context, 'I can teach', 'Share what you already know.',
                AppData.instance.teach, C.mint.tone(context)),
            skillGroup(context, 'I want to learn', 'Discover something new.',
                AppData.instance.learn, C.lavender.tone(context)),
            const SizedBox(height: 16),
            PrimaryButton('Done', () => Navigator.pop(context),
                icon: Icons.check_rounded)
          ]));
}
