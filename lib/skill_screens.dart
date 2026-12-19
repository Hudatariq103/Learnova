part of 'main.dart';

class Peer {
  final String name, initials, program, teach, learn;
  final Color color;
  const Peer(this.name, this.initials, this.program, this.teach, this.learn,
      this.color);
}

const peers = [
  Peer('Ayesha Khan', 'AK', 'BSIT / Semester 5', 'Figma', 'Flutter', C.mint),
  Peer('Omar Khan', 'OK', 'BSIT / Semester 4', 'Python', 'UI Design',
      C.lavender),
  Peer('Sara Malik', 'SM', 'BSCS / Semester 5', 'Data Analysis',
      'Web Development', C.yellow)
];

class DiscoverSkillsScreen extends StatefulWidget {
  const DiscoverSkillsScreen({super.key});
  @override
  State<DiscoverSkillsScreen> createState() => _DiscoverSkillsScreenState();
}

class _DiscoverSkillsScreenState extends State<DiscoverSkillsScreen> {
  int tab = 0;
  Widget peer(Peer p) => SoftCard(
      color: p.color,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(p.initials, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(p.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 18)),
                Text(p.program,
                    style: const TextStyle(color: C.muted, fontSize: 11))
              ])),
          RoundIcon(Icons.arrow_outward_rounded,
              size: 32,
              onTap: () => push(context, StudentDetailsScreen(peer: p)))
        ]),
        const SizedBox(height: 14),
        Wrap(
            spacing: 7,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Teaches', style: TextStyle(fontSize: 11)),
              Tag(p.teach, color: Colors.white)
            ]),
        const SizedBox(height: 7),
        Wrap(
            spacing: 7,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Wants to learn', style: TextStyle(fontSize: 11)),
              Tag(p.learn, color: C.yellow)
            ]),
        const SizedBox(height: 12),
        if (tab == 2)
          Row(children: [
            Expanded(child: SmallButton('Accept', () => demo(context))),
            const SizedBox(width: 8),
            Expanded(child: SmallButton('Decline', () => demo(context)))
          ])
        else
          SizedBox(
              width: double.infinity,
              child: SmallButton(tab == 1 ? 'Book a session' : 'Connect', () {
                if (tab == 1) {
                  push(context, const BookSessionScreen(),
                      need: Permission.bookSession);
                } else {
                  push(context, StudentDetailsScreen(peer: p));
                }
              }))
      ]));
  @override
  Widget build(BuildContext context) => PageBody(wide: true, children: [
        Row(children: [
          const Spacer(),
          RoundIcon(Icons.tune_rounded,
              onTap: () => push(context, const ManageSkillsScreen(),
                  need: Permission.manageSkills))
        ]),
        const Heading('Skill Swap', 'Discover peers and exchange knowledge.'),
        const SearchBox('Search a skill or student'),
        PillTabs(const ['Discover', 'Connections', 'Requests'], tab,
            (i) => setState(() => tab = i)),
        if (tab == 0)
          const PhotoBanner('Better together',
              'Teach what you know. Learn something new.', 'swap'),
        SectionTitle(tab == 0
            ? 'Recommended for you'
            : tab == 1
                ? 'Your connections'
                : 'Incoming requests'),
        if (tab == 0)
          ...peers.map(peer)
        else if (tab == 1)
          peer(peers.first)
        else
          peer(peers[1]),
        const SizedBox(height: 5),
        PrimaryButton(
            'Manage my skills',
            () => push(context, const ManageSkillsScreen(),
                need: Permission.manageSkills),
            icon: Icons.edit_outlined)
      ]);
}

class StudentDetailsScreen extends StatelessWidget {
  final Peer peer;
  const StudentDetailsScreen(
      {super.key,
      this.peer = const Peer('Ayesha Khan', 'AK', 'BSIT / Semester 5', 'Figma',
          'Flutter', C.mint)});
  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        const Heading('Student profile'),
        SoftCard(
            color: C.lavender,
            child: Column(children: [
              Avatar(peer.initials, color: Colors.white, size: 82),
              const SizedBox(height: 12),
              Text(peer.name,
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w800)),
              Text(peer.program,
                  style: const TextStyle(color: C.muted, fontSize: 13))
            ])),
        const Row(children: [
          Expanded(
              child: SoftCard(
                  color: C.mint,
                  child: Column(children: [
                    Icon(Icons.star_outline_rounded),
                    Text('4.8 / 5',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w800)),
                    Text('Peer rating', style: TextStyle(fontSize: 11))
                  ]))),
          SizedBox(width: 10),
          Expanded(
              child: SoftCard(
                  color: C.yellow,
                  child: Column(children: [
                    Icon(Icons.calendar_today_outlined),
                    Text('8',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w800)),
                    Text('Sessions completed', style: TextStyle(fontSize: 11))
                  ])))
        ]),
        const SectionTitle('About'),
        const Text(
            'I enjoy learning and helping other students build better projects.'),
        const SectionTitle('Skills I teach'),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [Tag(peer.teach, color: C.mint)]),
        const SectionTitle('Skills I want to learn'),
        Wrap(spacing: 8, children: [Tag(peer.learn)]),
        const SizedBox(height: 30),
        PrimaryButton('Send connection request',
            () => demo(context, 'Connection request preview.'),
            icon: Icons.person_add_alt_1_rounded)
      ]);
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
            Text(sub, style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 12),
            if (skills.isEmpty) const Text('No skills added yet.'),
            for (final s in skills) ...[
              Container(
                  padding: const EdgeInsets.fromLTRB(14, 0, 3, 0),
                  decoration: BoxDecoration(
                      color: Colors.white,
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
                AppData.instance.teach, C.mint),
            skillGroup(context, 'I want to learn', 'Discover something new.',
                AppData.instance.learn, C.lavender),
            const SizedBox(height: 16),
            PrimaryButton('Done', () => Navigator.pop(context),
                icon: Icons.check_rounded)
          ]));
}
