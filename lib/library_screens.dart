part of 'main.dart';

/// [type] matches the category tabs: 1 past paper, 2 notes, 3 lab.
class Resource {
  final String title, sub;
  final int type;
  final Color color;
  const Resource(this.title, this.sub, this.type, this.color);
}

const resources = [
  Resource('Data Structures', 'Midterm paper / BSIT, Sem 3', 1, C.mint),
  Resource('Mobile Computing', 'Lecture 06 notes / PDF', 2, C.lavender),
  Resource('Database Systems', 'SQL lab manual / PDF', 3, C.yellow),
  Resource(
      'Computer Networks', 'Final paper / BSIT, Sem 3', 1, Color(0xFFD5E2F6)),
];

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int tab = 0, category = 0;

  /// Explore shows every resource, Saved only the bookmarked ones.
  List<Resource> get shown => resources
      .where((r) =>
          (category == 0 || r.type == category) &&
          (tab == 0 || AppData.instance.bookmarks.contains(r.title)))
      .toList();

  Widget resource(String title, String sub, Color color, {bool mine = false}) =>
      SoftCard(
          padding: const EdgeInsets.all(12),
          onTap: () =>
              push(context, PdfViewerScreen(title: title, subtitle: sub)),
          child: Row(children: [
            StudyPhoto(
                title == 'Data Structures'
                    ? 'structures'
                    : title == 'Database Systems'
                        ? 'study'
                        : title == 'Computer Networks'
                            ? 'networks'
                            : 'mobile',
                height: 62,
                width: 62),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(sub,
                      style: const TextStyle(fontSize: 11, color: C.muted))
                ])),
            if (mine || AuthService.instance.can(Permission.deleteAnyResource))
              PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'Edit') {
                      push(context,
                          UploadResourceScreen(edit: true, title: title),
                          need: Permission.editOwnResource);
                    } else {
                      confirm(context, 'Delete resource?',
                          'This is a preview of the delete confirmation.');
                    }
                  },
                  itemBuilder: (_) => [
                        if (mine)
                          const PopupMenuItem(
                              value: 'Edit', child: Text('Edit')),
                        const PopupMenuItem(
                            value: 'Delete', child: Text('Delete'))
                      ])
            else
              IconButton(
                  onPressed: () => AppData.instance.toggleBookmark(title),
                  icon: Icon(
                      AppData.instance.bookmarks.contains(title)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 21))
          ]));
  @override
  Widget build(BuildContext context) => PageBody(wide: true, children: [
        Row(children: [
          const Spacer(),
          RoundIcon(Icons.add_rounded,
              onTap: () => push(context, const UploadResourceScreen(),
                  need: Permission.uploadResource))
        ]),
        const Heading('Academic Library', 'Find the material you need.'),
        SearchBox('Search subjects or resources',
            filter: () => sheet(context, const FilterPanel())),
        PillTabs(const ['Explore', 'Saved', 'My uploads'], tab,
            (i) => setState(() => tab = i)),
        if (tab == 0)
          const PhotoBanner(
              'Study smarter', 'Find useful notes from your peers.', 'study'),
        PillTabs(const ['All', 'Past papers', 'Notes', 'Labs'], category,
            (i) => setState(() => category = i)),
        SectionTitle(tab == 0
            ? 'Recently shared'
            : tab == 1
                ? 'Saved resources'
                : 'My uploads'),
        if (tab < 2) ...[
          for (final r in shown) resource(r.title, r.sub, r.color),
          if (shown.isEmpty)
            const SoftCard(child: Text('No saved resources here yet.'))
        ],
        if (tab == 2) ...[
          if (category == 0 || category == 1)
            resource('Data Structures', 'Midterm paper / My upload', C.mint,
                mine: true)
          else
            const SoftCard(child: Text('No sample uploads in this category.')),
          PrimaryButton(
              'Upload a resource',
              () => push(context, const UploadResourceScreen(),
                  need: Permission.uploadResource),
              icon: Icons.add_rounded)
        ]
      ]);
}

class UploadResourceScreen extends StatelessWidget {
  final bool edit;
  final String title;
  const UploadResourceScreen({super.key, this.edit = false, this.title = ''});
  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        Heading(edit ? 'Edit resource' : 'Upload resource',
            'Share permitted academic material.'),
        SoftCard(
            color: C.lavender,
            onTap: () =>
                demo(context, 'File picker placeholder — no file is selected.'),
            child: const Column(children: [
              RoundIcon(Icons.upload_file_rounded, size: 50),
              SizedBox(height: 8),
              Text('Choose a PDF file',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text('Tap to browse device storage',
                  style: TextStyle(fontSize: 12, color: C.muted))
            ])),
        LabelField('Title', 'Data Structures - Midterm',
            initial: edit ? title : null),
        const SelectField('Subject', [
          'Data Structures',
          'Mobile Computing',
          'Database Systems',
          'Computer Networks',
          'Calculus'
        ]),
        const SelectField('Program / semester', [
          'BSIT / Semester 3',
          'BSCS / Semester 3',
          'BSSE / Semester 3',
          'BSIT / Semester 4'
        ]),
        const SelectField(
            'Resource type', ['Past paper', 'Lecture notes', 'Lab manual']),
        const LabelField('Description', 'Previous midterm paper', lines: 2),
        PrimaryButton(
            edit ? 'Save changes' : 'Publish resource', () => demo(context),
            icon: Icons.check_rounded)
      ]);
}

class PdfViewerScreen extends StatelessWidget {
  final String title, subtitle;
  const PdfViewerScreen(
      {super.key,
      this.title = 'Data Structures',
      this.subtitle = 'Midterm paper / PDF'});
  @override
  Widget build(BuildContext context) => ScreenFrame(
          action: PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'Report') {
                  sheet(
                      context,
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Heading('Report resource'),
                            const LabelField('Reason', 'Explain the issue',
                                lines: 3),
                            PrimaryButton('Submit report', () {
                              Navigator.pop(context);
                              demo(context);
                            })
                          ]));
                } else {
                  AppData.instance.toggleBookmark(title);
                  demo(
                      context,
                      AppData.instance.bookmarks.contains(title)
                          ? 'Added to Saved.'
                          : 'Removed from Saved.');
                }
              },
              itemBuilder: (_) => const [
                    PopupMenuItem(value: 'Bookmark', child: Text('Bookmark')),
                    PopupMenuItem(
                        value: 'Report', child: Text('Report resource'))
                  ]),
          children: [
            Heading(title, subtitle),
            const SoftCard(
                color: C.mint,
                padding: EdgeInsets.all(12),
                child: InfoLine(
                    Icons.description_outlined, 'Shared by Huda T. / Sem 3')),
            SoftCard(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Text('SAMPLE DOCUMENT',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: C.muted)),
                  const SizedBox(height: 8),
                  Text(title.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  const Text('Study material / Preview',
                      style: TextStyle(fontSize: 11, color: C.muted)),
                  const Divider(height: 28),
                  for (final q in [
                    '1. Define the key concepts.',
                    '2. Explain each concept with an example.',
                    '3. Trace the given operations.',
                    '4. Compare the approaches discussed.'
                  ]) ...[
                    Align(
                        alignment: Alignment.centerLeft,
                        child: Text(q,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600))),
                    const SizedBox(height: 11),
                    Container(height: 1, color: C.line),
                    const SizedBox(height: 15),
                    Container(height: 1, color: C.line),
                    const SizedBox(height: 18)
                  ],
                  const Text('Illustrative page / not a real PDF',
                      style: TextStyle(color: C.muted, fontSize: 10))
                ])),
            const Center(
                child: Text('1 / 1', style: TextStyle(color: C.muted))),
            const SizedBox(height: 14),
            PrimaryButton('Download PDF',
                () => demo(context, 'Download button preview only.'),
                icon: Icons.download_rounded),
            const SizedBox(height: 8),
            SmallButton('Mark as helpful',
                () => demo(context, 'Helpful rating preview.'))
          ]);
}
