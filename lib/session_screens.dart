part of 'main.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});
  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  int tab = 1;
  void feedback() => sheet(context, const FeedbackPanel());
  void detail(Session s) => sheet(
      context,
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Heading(s.skill, 'Learning session'),
        InfoLine(Icons.person_outline, s.partner),
        ...info(s),
        const SizedBox(height: 12),
        PrimaryButton('Close', () => Navigator.pop(context))
      ]));
  List<Widget> info(Session s) => [
        InfoLine(Icons.calendar_today_outlined, s.date(context)),
        InfoLine(Icons.access_time_rounded, s.time(context)),
        InfoLine(
            s.online ? Icons.link_rounded : Icons.location_on_outlined, s.place)
      ];

  void setStatus(Session s, int status) {
    s.status = status;
    AppData.instance.save();
  }

  void remove(Session s) {
    AppData.instance.sessions.remove(s);
    AppData.instance.save();
  }

  Widget card(Session s) => SoftCard(
      color: [C.yellow, C.mint, C.lavender][tab],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (tab == 1) ...[
          const StudyPhoto('session', height: 145),
          const SizedBox(height: 12)
        ],
        Row(children: [
          const RoundIcon(Icons.calendar_month_outlined, size: 44),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(s.skill,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                Text('With ${s.partner}',
                    style: const TextStyle(fontSize: 12, color: C.muted))
              ])),
          RoundIcon(Icons.more_horiz_rounded, size: 34, onTap: () => detail(s))
        ]),
        const SizedBox(height: 12),
        Tag(['Pending', 'Accepted', 'Completed'][tab], color: Colors.white),
        const SizedBox(height: 14),
        ...info(s),
        const SizedBox(height: 8),
        if (s.online && s.place.startsWith('https://') && tab < 2)
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                  width: double.infinity,
                  child: SmallButton(
                      'Join meeting', () => launchUrl(Uri.parse(s.place))))),
        if (tab == 0) ...[
          Row(children: [
            Expanded(child: SmallButton('Accept', () => setStatus(s, 1))),
            const SizedBox(width: 8),
            Expanded(child: SmallButton('Decline', () => remove(s)))
          ]),
          TextButton(
              onPressed: () => confirm(context, 'Delete pending request?',
                  'This request will be removed.', () => remove(s)),
              child: const Text('Delete my pending request'))
        ] else if (tab == 1) ...[
          Row(children: [
            Expanded(
                child: SmallButton(
                    'Reschedule',
                    () => push(context, BookSessionScreen(session: s),
                        need: Permission.bookSession))),
            const SizedBox(width: 8),
            Expanded(
                child: SmallButton(
                    'Cancel',
                    () => confirm(context, 'Cancel session?',
                        'This session will be removed.', () => remove(s))))
          ]),
          Center(
              child: TextButton(
                  onPressed: () => setStatus(s, 2),
                  child: const Text('Mark as complete')))
        ] else
          SizedBox(
              width: double.infinity,
              child: SmallButton('Give feedback', feedback))
      ]));

  @override
  Widget build(BuildContext context) => PageBody(wide: true, children: [
        Row(children: [
          const Spacer(),
          RoundIcon(Icons.add_rounded,
              onTap: () => push(context, const BookSessionScreen(),
                  need: Permission.bookSession))
        ]),
        const Heading('My Sessions', 'Plan and manage your learning.'),
        PillTabs(const ['Pending', 'Upcoming', 'Completed'], tab,
            (i) => setState(() => tab = i)),
        SectionTitle(tab == 0
            ? 'Session requests'
            : tab == 1
                ? 'Your upcoming sessions'
                : 'Learning history'),
        for (final s in AppData.instance.sessionsWith(tab)) card(s),
        if (AppData.instance.sessionsWith(tab).isEmpty)
          const SoftCard(child: Text('No sessions here yet.')),
        const SizedBox(height: 4),
        SoftCard(
            color: C.lavender,
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('After your session',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text(
                      'Mark it complete and leave feedback for your learning partner.',
                      style: TextStyle(color: C.muted, fontSize: 13))
                ])),
        const SizedBox(height: 16),
        PrimaryButton(
            'Request a session',
            () => push(context, const BookSessionScreen(),
                need: Permission.bookSession),
            icon: Icons.add_rounded)
      ]);
}

class BookSessionScreen extends StatefulWidget {
  /// The session to reschedule, or null to book a new one.
  final Session? session;
  const BookSessionScreen({super.key, this.session});
  @override
  State<BookSessionScreen> createState() => _BookSessionScreenState();
}

class _BookSessionScreenState extends State<BookSessionScreen> {
  late final old = widget.session;
  late String partner = old?.partner ?? peers.first.name;
  late String skill = old?.skill ?? 'Flutter basics';
  late final place = TextEditingController(text: old?.place);
  late bool online = old?.online ?? false;
  bool makingMeet = false;
  late int minutes = old?.minutes ?? 60;
  late DateTime? date = old?.start;
  late TimeOfDay time = old == null
      ? const TimeOfDay(hour: 11, minute: 0)
      : TimeOfDay.fromDateTime(old!.start);

  /// The chosen start time, or null (with a message) if it is not valid.
  DateTime? start() {
    final d = date;
    if (d == null) {
      demo(context, 'Please choose a date.');
      return null;
    }
    final s = DateTime(d.year, d.month, d.day, time.hour, time.minute);
    if (s.isBefore(DateTime.now())) {
      demo(context, 'Please choose a time in the future.');
      return null;
    }
    return s;
  }

  /// Asks Google Calendar for a new event with a Meet link.
  Future<void> createMeet() async {
    final s = start();
    if (s == null || makingMeet) return;
    setState(() => makingMeet = true);
    try {
      place.text =
          await MeetService.createMeeting('$skill with $partner', s, minutes);
      if (mounted)
        demo(context, 'Meet link created and added to your calendar.');
    } on MeetException catch (e) {
      if (mounted) demo(context, e.message);
    }
    if (mounted) setState(() => makingMeet = false);
  }

  void submit() {
    final s = start();
    if (s == null) return;
    final p = place.text.trim();
    if (p.isEmpty)
      return demo(
          context, 'Please enter the meeting ${online ? 'link' : 'location'}.');
    if (online && !p.startsWith('https://'))
      return demo(context, 'The meeting link must start with https://');
    AppData.instance.sessions
      ..remove(old)
      ..add(Session(partner, skill, p, online, s, minutes, old?.status ?? 0));
    AppData.instance.save();
    Navigator.pop(context);
    demo(context,
        old == null ? 'Request added to Pending.' : 'Session updated.');
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final v = await showDatePicker(
        context: context,
        initialDate: date != null && date!.isAfter(now) ? date : now,
        firstDate: now,
        lastDate: DateTime(now.year + 2));
    if (v != null && mounted) setState(() => date = v);
  }

  Future<void> pickTime() async {
    final v = await showTimePicker(context: context, initialTime: time);
    if (v != null && mounted) setState(() => time = v);
  }

  Widget picker(
          String label, String value, IconData icon, VoidCallback onTap) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            SoftCard(
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                onTap: onTap,
                child: Row(children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(value)),
                  const Icon(Icons.chevron_right_rounded, size: 18)
                ]))
          ]));
  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        Heading(old != null ? 'Reschedule session' : 'Book a session',
            'Choose a time that works for both of you.'),
        SelectField('Learning partner', [for (final p in peers) p.name],
            initial: partner, onChanged: (v) => partner = v!),
        SelectField(
            'Skill',
            const [
              'Flutter basics',
              'Figma essentials',
              'Python basics',
              'Data Analysis'
            ],
            initial: skill,
            onChanged: (v) => skill = v!),
        picker(
            'Date',
            date == null
                ? 'Choose a date'
                : MaterialLocalizations.of(context).formatMediumDate(date!),
            Icons.calendar_today_outlined,
            pickDate),
        picker(
            'Time', time.format(context), Icons.access_time_rounded, pickTime),
        SelectField('Duration',
            const ['60 minutes', '30 minutes', '45 minutes', '90 minutes'],
            initial: '$minutes minutes',
            onChanged: (v) => minutes = int.parse(v!.split(' ').first)),
        const Text('Meeting mode',
            style: TextStyle(
                fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 7),
        PillTabs(
            const ['In person', 'Online'],
            online ? 1 : 0,
            (i) => setState(() {
                  if (online != (i == 1)) place.clear();
                  online = i == 1;
                })),
        LabelField(online ? 'Meeting link' : 'Meeting location',
            online ? 'https://meet.google.com/...' : 'University Library',
            controller: place),
        if (online)
          SmallButton(
              makingMeet ? 'Creating link...' : 'Create Google Meet link',
              createMeet),
        const SizedBox(height: 8),
        PrimaryButton(old != null ? 'Save changes' : 'Send request', submit)
      ]);
}

class FeedbackPanel extends StatefulWidget {
  const FeedbackPanel({super.key});
  @override
  State<FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<FeedbackPanel> {
  int stars = 4;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Session feedback', 'How was your learning experience?'),
        Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
                5,
                (i) => IconButton(
                    onPressed: () => setState(() => stars = i + 1),
                    icon: Icon(
                        i < stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: C.purple,
                        size: 32)))),
        const LabelField('Feedback', 'Share your experience', lines: 3),
        PrimaryButton('Submit feedback', () {
          Navigator.pop(context);
        })
      ]);
}
