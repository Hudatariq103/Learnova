part of 'main.dart';

/// A library file. [type] matches the category tabs: 1 past paper, 2 notes,
/// 3 lab. Samples have no [owner] and no PDF; uploads are Firestore
/// documents resources/<id> with their PDF in files/<id>.
class Resource {
  final String id, title, sub, desc, owner, file, asset;
  final List<String> programs;
  bool get hasFile => owner.isNotEmpty || asset.isNotEmpty;
  final int type;
  Resource(this.id, this.title, this.sub, this.type,
      {this.desc = '', this.owner = '', this.file = '', this.asset = '', this.programs = const []});
  Map<String, dynamic> toJson() => {
        'title': title,
        'sub': sub,
        'type': type,
        'desc': desc,
        'owner': owner,
        'file': file
      };
  factory Resource.fromJson(String id, Map<String, dynamic> j) =>
      Resource(id, j['title'], j['sub'], j['type'],
          desc: j['desc'], owner: j['owner'], file: j['file']);
}

/// Sample resources. Their id is their title, so older bookmarks still work.
final samples = [
  Resource(
      'Data Structures', 'Data Structures', 'Midterm paper / BSIT, Sem 3', 1),
  Resource('Mobile Computing', 'Mobile Computing', 'Lecture 06 notes / PDF', 2),
  Resource('Database Systems', 'Database Systems', 'SQL lab manual / PDF', 3),
  Resource(
      'Computer Networks', 'Computer Networks', 'Final paper / BSIT, Sem 3', 1),
];

// Original examination PDFs, distributed as app assets because Firestore
// documents cannot store most of these files (1 MiB per document).
final academicPapers = [
  Resource('paper_aict_lab', 'AICT Lab', 'Final lab exam · Fall 2025 / BSIT / Semester 1', 1,
      desc: 'CS-181L', file: 'AICT.pdf', asset: 'assets/papers/semester_1/aict_lab.pdf', programs: ['BSIT / Semester 1']),
  Resource('paper_applied_physics', 'Applied Physics', 'Final paper · Fall 2025 / BSIT / Semester 1', 1,
      desc: 'PH-111', file: 'applied physics.pdf', asset: 'assets/papers/semester_1/applied_physics.pdf', programs: ['BSIT / Semester 1']),
  Resource('paper_fehm_ul_quran_1', 'Fehm-ul-Quran 1', 'Final paper · Fall 2025 / BSIT / Semester 1; BSCS / Semester 1', 1,
      desc: 'FQ-100', file: 'Fehm ul Quran.pdf', asset: 'assets/papers/semester_1/fehm_ul_quran_1.pdf', programs: ['BSIT / Semester 1', 'BSCS / Semester 1']),
  Resource('paper_functional_english', 'Functional English', 'Final paper · Fall 2025 / BSIT / Semester 1', 1,
      desc: 'EL-170', file: 'Functional English.pdf', asset: 'assets/papers/semester_1/functional_english.pdf', programs: ['BSIT / Semester 1']),
  Resource('paper_pakistan_studies', 'Pakistan Studies', 'Final paper · Fall 2025 / BSIT / Semester 1', 1,
      desc: 'HU-115', file: 'Pakistan Studies.pdf', asset: 'assets/papers/semester_1/pakistan_studies.pdf', programs: ['BSIT / Semester 1']),
  Resource('paper_information_security', 'Information Security', 'Final paper · Fall 2024 / BSCS / Semester 3', 1,
      desc: 'CS-215', file: 'Information Security.pdf', asset: 'assets/papers/semester_3/information_security.pdf', programs: ['BSCS / Semester 3']),
  Resource('paper_mobile_computing', 'Mobile Computing', 'Midterm paper · Fall 2024 / BSCS / Semester 3', 1,
      desc: 'CS-281', file: 'Mobile computing (2).pdf', asset: 'assets/papers/semester_3/mobile_computing.pdf', programs: ['BSCS / Semester 3']),
  Resource('paper_probability_and_statistics', 'Probability and Statistics', 'Midterm paper · Fall 2026 / BSCS / Semester 3; BSIT / Semester 3; BSIT / Semester 7', 1,
      desc: 'SD-301', file: 'Probability and Statistics.pdf', asset: 'assets/papers/semesters_3_7/probability_and_statistics.pdf', programs: ['BSCS / Semester 3', 'BSIT / Semester 3', 'BSIT / Semester 7']),
  Resource('paper_civics_and_community_engagement', 'Civics and Community Engagement', 'Midterm paper · Spring 2025 / BSCS / Semester 4', 1,
      desc: 'HU-406', file: 'Civics and Community Engagment.pdf', asset: 'assets/papers/semester_4/civics_and_community_engagement.pdf', programs: ['BSCS / Semester 4']),
  Resource('paper_visual_programming_lab', 'Visual Programming Lab', 'Final lab exam · Spring 2025 / BSCS / Semester 4', 1,
      desc: 'CS-382', file: 'Visual Programming Lab.pdf', asset: 'assets/papers/semester_4/visual_programming_lab.pdf', programs: ['BSCS / Semester 4']),
];

const resourceTypes = ['Past paper', 'Lecture notes', 'Lab manual', 'Assignment'];
final programs = [for (final p in ['BSIT', 'BSCS', 'BSSE']) for (int i = 1; i <= 8; i++) '$p / Semester $i'];

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int tab = 0, category = 0;
  String query = '';
  ResourceFilter filter = const ResourceFilter();

  /// Explore shows everything, Saved the bookmarks, My uploads your files.
  List<Resource> get shown {
    final d = AppData.instance;
    return d.resources
        .where((r) =>
            (category == 0 || r.type == category) &&
            filter.matches(r, query) &&
            (tab == 0 ||
                (tab == 1 ? d.bookmarks.contains(r.id) : r.owner == d.userId)))
        .toList();
  }

  Widget resource(Resource r) {
    final mine = r.owner.isNotEmpty && r.owner == AppData.instance.userId;
    final canDelete = r.owner.isNotEmpty &&
        (mine || AuthService.instance.can(Permission.deleteAnyResource));
    return SoftCard(
        padding: const EdgeInsets.all(12),
        onTap: () => push(context, PdfViewerScreen(r)),
        child: Row(children: [
          SubjectArt(r.title, variant: r.type),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(resourceTypes[r.type - 1].toUpperCase(),
                    style: TextStyle(fontSize: 10, letterSpacing: 1.1,
                        color: r.type == 1 ? C.gold.tone(context) : C.green.tone(context), fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(r.title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(r.hasFile ? r.sub : '${r.sub} · Sample preview',
                    style: TextStyle(fontSize: 11, color: C.muted.tone(context)))
              ])),
          if (canDelete)
            PopupMenuButton<String>(
                onSelected: (v) => v == 'Edit'
                    ? push(context, UploadResourceScreen(old: r),
                        need: Permission.editOwnResource)
                    : confirm(context, 'Delete resource?',
                        '"${r.title}" will be removed from the library.', () {
                        AppData.instance.deleteResource(r);
                        demo(context, 'Resource deleted.');
                      }),
                itemBuilder: (_) => [
                      if (mine)
                        const PopupMenuItem(value: 'Edit', child: Text('Edit')),
                      const PopupMenuItem(
                          value: 'Delete', child: Text('Delete'))
                    ])
          else
            IconButton(
                onPressed: () => AppData.instance.toggleBookmark(r.id),
                icon: Icon(
                    AppData.instance.bookmarks.contains(r.id)
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 21))
        ]));
  }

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
            onChanged: (v) => setState(() => query = v),
            filter: () => sheet(context, FilterPanel(initial: filter.copyWith(type: category),
                onApply: (v) => setState(() { filter = v.copyWith(type: 0); category = v.type; })))),
        PillTabs(const ['Explore', 'Saved', 'My uploads'], tab,
            (i) => setState(() => tab = i)),
        if (tab == 0)
          const PhotoBanner(
              'Study smarter', 'Find useful notes from your peers.', 'study'),
        PillTabs(const ['All', 'Past papers', 'Notes', 'Labs', 'Assignments'], category,
            (i) => setState(() => category = i)),
        SectionTitle(
            const ['Recently shared', 'Saved resources', 'My uploads'][tab]),
        for (final r in shown) resource(r),
        if (shown.isEmpty)
          SoftCard(
              child: Text(tab == 2
                  ? 'You have not uploaded anything here yet.'
                  : 'No resources here yet.')),
        if (tab == 2)
          PrimaryButton(
              'Upload a resource',
              () => push(context, const UploadResourceScreen(),
                  need: Permission.uploadResource),
              icon: Icons.add_rounded)
      ]);
}

class UploadResourceScreen extends StatefulWidget {
  /// The upload to edit, or null for a new one.
  final Resource? old;
  const UploadResourceScreen({super.key, this.old});
  @override
  State<UploadResourceScreen> createState() => _UploadResourceScreenState();
}

class _UploadResourceScreenState extends State<UploadResourceScreen> {
  final form = GlobalKey<FormState>();
  late final old = widget.old;
  late final title = TextEditingController(text: old?.title);
  late final desc = TextEditingController(text: old?.desc);
  late int type = old?.type ?? 1;
  late String program = old == null
      ? 'BSIT / Semester 3'
      : old!.sub.substring(old!.sub.indexOf(' / ') + 3);
  late String file = old?.file ?? '';
  Uint8List? pdf;
  bool saving = false;

  Future<void> pickPdf() async {
    final picked = await FilePicker.pickFiles(
        type: FileType.custom, allowedExtensions: ['pdf']);
    if (picked.isEmpty) return;
    final bytes = await picked.first.readAsBytes();
    if (!mounted) return;
    // A Firestore document holds at most 1 MB, so files must stay smaller.
    if (bytes.length > 900 * 1024) {
      return demo(context, 'Please choose a PDF smaller than 900 KB.');
    }
    setState(() {
      file = picked.first.name;
      pdf = bytes;
    });
  }

  Future<void> submit() async {
    if (saving || !form.currentState!.validate()) return;
    if (file.isEmpty) return demo(context, 'Please choose a PDF file.');
    setState(() => saving = true);
    final r = Resource(old?.id ?? 'u${DateTime.now().millisecondsSinceEpoch}',
        title.text.trim(), '${resourceTypes[type - 1]} / $program', type,
        desc: desc.text.trim(),
        owner: old?.owner ?? AppData.instance.userId,
        file: file);
    final saved = await AppData.instance.saveResource(r, pdf);
    if (!mounted) return;
    setState(() => saving = false);
    if (!saved) {
      return demo(context, 'Could not save. Check your internet connection.');
    }
    Navigator.pop(context);
    demo(context, old == null ? 'Resource published.' : 'Changes saved.');
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        Heading(old == null ? 'Upload resource' : 'Edit resource',
            'Share permitted academic material.'),
        SoftCard(
            color: C.lavender.tone(context),
            onTap: pickPdf,
            child: Column(children: [
              const RoundIcon(Icons.upload_file_rounded, size: 50),
              const SizedBox(height: 8),
              Text(file.isEmpty ? 'Choose a PDF file' : file,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              Text(file.isEmpty ? 'Up to 900 KB' : 'Tap to choose another file',
                  style: TextStyle(fontSize: 12, color: C.muted.tone(context)))
            ])),
        Form(
            key: form,
            child: LabelField('Title', 'Data Structures - Midterm',
                controller: title,
                validator: (v) => v!.trim().length < 3
                    ? 'Please enter a title (at least 3 letters).'
                    : null)),
        SelectField('Program / semester', [...{program, ...programs}],
            initial: program, onChanged: (v) => program = v!),
        SelectField('Resource type', resourceTypes,
            initial: resourceTypes[type - 1],
            onChanged: (v) => type = resourceTypes.indexOf(v!) + 1),
        LabelField('Description (optional)', 'Previous midterm paper',
            lines: 2, controller: desc),
        PrimaryButton(old == null ? 'Publish resource' : 'Save changes', submit,
            icon: Icons.check_rounded, loading: saving)
      ]);
}

class PdfViewerScreen extends StatefulWidget {
  final Resource r;
  const PdfViewerScreen(this.r, {super.key});
  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  Resource get r => widget.r;

  /// The PDF is fetched once, when the screen opens.
  late final Future<Uint8List?> file = AppData.instance.fileOf(r);

  void report(BuildContext context) {
    final reason = TextEditingController();
    sheet(
        context,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Heading('Report resource'),
          LabelField('Reason', 'Explain the issue',
              lines: 3, controller: reason),
          PrimaryButton('Submit report', () {
            if (reason.text.trim().length < 5) {
              return demo(context, 'Please explain the issue in a few words.');
            }
            Navigator.pop(context);
            demo(
                context,
                AppData.instance.report(r, reason.text.trim())
                    ? 'Report sent. Moderators will review it.'
                    : 'You have already reported this resource.');
          })
        ]));
  }

  Future<void> download(BuildContext context) async {
    final pdf = await file.catchError((_) => null);
    if (!context.mounted) return;
    if (pdf == null) return demo(context, 'There is no file to download.');
    await FilePicker.saveFile(
        fileName: r.file, bytes: pdf, mimeType: 'application/pdf');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: AppData.instance,
        builder: (context, _) {
          final d = AppData.instance;
          final saved = d.bookmarks.contains(r.id);
          final helpful = d.helpfulFor(r);
          final reports = d.reportsFor(r);
          return ScreenFrame(
              action: PopupMenuButton<String>(
                  onSelected: (v) =>
                      v == 'Report' ? report(context) : d.toggleBookmark(r.id),
                  itemBuilder: (_) => [
                        PopupMenuItem(
                            value: 'Bookmark',
                            child:
                                Text(saved ? 'Remove bookmark' : 'Bookmark')),
                        const PopupMenuItem(
                            value: 'Report', child: Text('Report resource'))
                      ]),
              children: [
                Align(alignment: Alignment.centerLeft, child: SubjectArt(r.title, variant: r.type, size: 84)),
                const SizedBox(height: 16),
                Heading(
                    r.title, r.desc.isEmpty ? r.sub : '${r.sub}\n${r.desc}'),
                SoftCard(
                    color: C.mint.tone(context),
                    padding: const EdgeInsets.all(12),
                    child: InfoLine(
                        Icons.description_outlined,
                        r.asset.isNotEmpty ? 'Air University past paper / ${r.file}' : r.owner.isEmpty
                            ? 'Sample preview'
                            : r.owner == d.userId
                                ? 'Your upload / ${r.file}'
                                : 'Shared by a classmate / ${r.file}')),
                if (AuthService.instance.can(Permission.reviewReports) &&
                    reports.isNotEmpty)
                  SoftCard(
                      color: C.yellow.tone(context),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${reports.length} report(s)',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            for (final x in reports) Text('- ${x['reason']}')
                          ])),
                if (!r.hasFile)
                  const SamplePage()
                else
                  FutureBuilder(
                      future: file,
                      builder: (context, s) => SizedBox(
                          height: 560,
                          child: s.hasData
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child:
                                      PdfViewer.data(s.data!, sourceName: r.id))
                              : Center(
                                  child: s.connectionState ==
                                          ConnectionState.waiting
                                      ? const CircularProgressIndicator()
                                      : const Text(
                                          'Could not load the file. Check your internet connection.')))),
                const SizedBox(height: 14),
                PrimaryButton('Download PDF', () => download(context),
                    icon: Icons.download_rounded),
                const SizedBox(height: 8),
                SmallButton(
                    '${helpful.contains(d.userId) ? 'Marked helpful' : 'Mark as helpful'} (${helpful.length})',
                    () => d.toggleHelpful(r))
              ]);
        });
  }
}

/// The illustrative page shown for sample resources, which have no PDF.
class SamplePage extends StatelessWidget {
  const SamplePage({super.key});
  @override
  Widget build(BuildContext context) => SoftCard(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        Text('SAMPLE DOCUMENT',
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.w600, color: C.muted.tone(context))),
        const SizedBox(height: 8),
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
          Container(height: 1, color: C.line.tone(context)),
          const SizedBox(height: 15),
          Container(height: 1, color: C.line.tone(context)),
          const SizedBox(height: 18)
        ],
        Text('Illustrative page / not a real PDF',
            style: TextStyle(color: C.muted.tone(context), fontSize: 10))
      ]));
}
