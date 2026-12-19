part of 'main.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});
  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  int tab = 1;
  void feedback() => sheet(context, const FeedbackPanel());
  void detail() => sheet(
      context,
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Heading(
            tab == 0
                ? 'Python basics'
                : tab == 1
                    ? 'Flutter basics'
                    : 'Figma essentials',
            'Sample learning session'),
        const InfoLine(Icons.person_outline, 'Ayesha Khan'),
        const InfoLine(Icons.calendar_today_outlined, 'Thursday, 10 December'),
        const InfoLine(Icons.access_time_rounded, '11:00 AM - 12:00 PM'),
        const InfoLine(Icons.location_on_outlined, 'University Library'),
        const SizedBox(height: 12),
        PrimaryButton('Close', () => Navigator.pop(context))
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
                ? 'Your next session'
                : 'Learning history'),
        SoftCard(
            color: tab == 0
                ? C.yellow
                : tab == 1
                    ? C.mint
                    : C.lavender,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                      Text(
                          tab == 0
                              ? 'Python basics'
                              : tab == 1
                                  ? 'Flutter basics'
                                  : 'Figma essentials',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(tab == 0 ? 'With Omar Khan' : 'With Ayesha Khan',
                          style: const TextStyle(fontSize: 12, color: C.muted))
                    ])),
                RoundIcon(Icons.more_horiz_rounded, size: 34, onTap: detail)
              ]),
              const SizedBox(height: 12),
              Tag(
                  tab == 0
                      ? 'Pending'
                      : tab == 1
                          ? 'Accepted'
                          : 'Completed',
                  color: Colors.white),
              const SizedBox(height: 14),
              InfoLine(Icons.calendar_today_outlined,
                  tab == 2 ? 'Monday, 7 December' : 'Thursday, 10 December'),
              const InfoLine(Icons.access_time_rounded, '11:00 AM - 12:00 PM'),
              const InfoLine(Icons.location_on_outlined, 'University Library'),
              const SizedBox(height: 8),
              if (tab == 0) ...[
                Row(children: [
                  Expanded(child: SmallButton('Accept', () => demo(context))),
                  const SizedBox(width: 8),
                  Expanded(child: SmallButton('Decline', () => demo(context)))
                ]),
                TextButton(
                    onPressed: () => confirm(context, 'Delete pending request?',
                        'This demonstrates the delete action for an eligible request.'),
                    child: const Text('Delete my pending request'))
              ] else if (tab == 1) ...[
                Row(children: [
                  Expanded(
                      child: SmallButton(
                          'Reschedule',
                          () => push(
                              context, const BookSessionScreen(edit: true),
                              need: Permission.bookSession))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: SmallButton(
                          'Cancel',
                          () => confirm(context, 'Cancel session?',
                              'This is only a preview of the cancellation dialog.')))
                ]),
                Center(
                    child: TextButton(
                        onPressed: () => demo(context),
                        child: const Text('Mark as complete')))
              ] else
                SizedBox(
                    width: double.infinity,
                    child: SmallButton('Give feedback', feedback))
            ])),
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
  final bool edit;
  const BookSessionScreen({super.key, this.edit = false});
  @override
  State<BookSessionScreen> createState() => _BookSessionScreenState();
}

class _BookSessionScreenState extends State<BookSessionScreen> {
  int mode = 0;
  DateTime? date;
  TimeOfDay? time;
  Future<void> pickDate() async {
    final now = DateTime.now();
    final v = await showDatePicker(
        context: context,
        initialDate: date ?? now,
        firstDate: now,
        lastDate: DateTime(now.year + 2));
    if (v != null && mounted) setState(() => date = v);
  }

  Future<void> pickTime() async {
    final v = await showTimePicker(
        context: context,
        initialTime: time ?? const TimeOfDay(hour: 11, minute: 0));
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
        Heading(widget.edit ? 'Reschedule session' : 'Book a session',
            'Choose a time that works for both of you.'),
        const SelectField(
            'Learning partner', ['Ayesha Khan', 'Omar Khan', 'Sara Malik']),
        const SelectField('Skill', [
          'Flutter basics',
          'Figma essentials',
          'Python basics',
          'Data Analysis'
        ]),
        picker(
            'Date',
            date == null
                ? 'Choose a date'
                : MaterialLocalizations.of(context).formatMediumDate(date!),
            Icons.calendar_today_outlined,
            pickDate),
        picker('Time', time == null ? '11:00 AM' : time!.format(context),
            Icons.access_time_rounded, pickTime),
        const SelectField('Duration',
            ['60 minutes', '30 minutes', '45 minutes', '90 minutes']),
        const Text('Meeting mode',
            style: TextStyle(
                fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 7),
        PillTabs(const ['In person', 'Online'], mode,
            (i) => setState(() => mode = i)),
        LabelField(mode == 0 ? 'Meeting location' : 'Meeting link',
            mode == 0 ? 'University Library' : 'https://meeting-link.example',
            key: ValueKey(mode)),
        const SizedBox(height: 8),
        PrimaryButton(
            widget.edit ? 'Save changes' : 'Send request', () => demo(context))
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
