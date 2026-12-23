part of 'main.dart';

/// One learning session. [status]: 0 = pending, 1 = upcoming, 2 = completed.
class Session {
  final String partner, skill, place;
  final bool online;
  final DateTime start;
  final int minutes;
  int status;
  Session(this.partner, this.skill, this.place, this.online, this.start,
      this.minutes, this.status);

  String date(BuildContext context) =>
      MaterialLocalizations.of(context).formatFullDate(start);
  String time(BuildContext context) {
    final end = start.add(Duration(minutes: minutes));
    return '${TimeOfDay.fromDateTime(start).format(context)} - ${TimeOfDay.fromDateTime(end).format(context)}';
  }

  Map<String, dynamic> toJson() => {
        'partner': partner,
        'skill': skill,
        'place': place,
        'online': online,
        'start': start.toIso8601String(),
        'minutes': minutes,
        'status': status
      };
  factory Session.fromJson(Map<String, dynamic> j) => Session(
      j['partner'],
      j['skill'],
      j['place'],
      j['online'],
      DateTime.parse(j['start']),
      j['minutes'],
      j['status']);
}

/// The signed-in user's skills, sessions and bookmarks (Firestore document
/// users/<uid>), and the shared library: collections "resources" (uploads),
/// "files" (their PDFs) and "feedback" (helpful marks and reports).
/// Change a list, then call [save]: it stores it and refreshes the screens.
class AppData extends ChangeNotifier {
  AppData._();
  static final AppData instance = AppData._();

  List<String> teach = [], learn = [], bookmarks = [];
  List<Session> sessions = [];
  String userId = '';

  /// Uploads of every student, newest first. [feedback] maps a resource id
  /// to {helpful: [user ids], reports: [{by, reason}]}.
  List<Resource> uploads = [];
  Map<String, Map<String, dynamic>> feedback = {};
  final _watching = <StreamSubscription>[];

  /// Called after sign in with the user's document [j]. The library is
  /// watched, so uploads from other students appear at once.
  void load(String userId, Map<String, dynamic> j) {
    clear();
    this.userId = userId;
    teach = List<String>.from(j['teach'] ?? []);
    learn = List<String>.from(j['learn'] ?? []);
    bookmarks = List<String>.from(j['bookmarks'] ?? []);
    sessions = [
      for (final s in j['sessions'] ?? [])
        Session.fromJson(Map<String, dynamic>.from(s))
    ];
    _watching.addAll([
      db.collection('resources').snapshots().listen((q) {
        uploads = [for (final d in q.docs) Resource.fromJson(d.id, d.data())]
          ..sort((a, b) => b.id.compareTo(a.id));
        notifyListeners();
      }),
      db.collection('feedback').snapshots().listen((q) {
        feedback = {for (final d in q.docs) d.id: d.data()};
        notifyListeners();
      }),
    ]);
    notifyListeners();
  }

  /// Called at sign out.
  void clear() {
    for (final w in _watching) {
      w.cancel();
    }
    _watching.clear();
    teach = [];
    learn = [];
    bookmarks = [];
    sessions = [];
    uploads = [];
    feedback = {};
    userId = '';
  }

  void save() {
    db.doc('users/$userId').set({
      'teach': teach,
      'learn': learn,
      'bookmarks': bookmarks,
      'sessions': [for (final s in sessions) s.toJson()]
    }, SetOptions(merge: true));
    notifyListeners();
  }

  void toggleBookmark(String id) {
    if (!bookmarks.remove(id)) bookmarks.add(id);
    save();
  }

  /// Sessions with this [status], earliest first.
  List<Session> sessionsWith(int status) =>
      sessions.where((s) => s.status == status).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Session? get nextSession =>
      sessionsWith(1).where((s) => s.start.isAfter(DateTime.now())).firstOrNull;

  /// Uploads first, then the sample resources.
  List<Resource> get resources => [...uploads, ...samples];

  /// Adds or changes [r]. [pdf] is a newly chosen file. False on failure.
  Future<bool> saveResource(Resource r, Uint8List? pdf) async {
    try {
      final batch = db.batch()..set(db.doc('resources/${r.id}'), r.toJson());
      if (pdf != null) batch.set(db.doc('files/${r.id}'), {'data': Blob(pdf)});
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  void deleteResource(Resource r) => (db.batch()
        ..delete(db.doc('resources/${r.id}'))
        ..delete(db.doc('files/${r.id}'))
        ..delete(db.doc('feedback/${r.id}')))
      .commit();

  /// The PDF of an upload, or null for a sample.
  Future<Uint8List?> fileOf(Resource r) async {
    if (r.owner.isEmpty) return null;
    final d = await db.doc('files/${r.id}').get();
    return (d.data()?['data'] as Blob?)?.bytes;
  }

  List helpfulFor(Resource r) => feedback[r.id]?['helpful'] ?? [];
  List reportsFor(Resource r) => feedback[r.id]?['reports'] ?? [];

  void toggleHelpful(Resource r) => db.doc('feedback/${r.id}').set({
        'helpful': helpfulFor(r).contains(userId)
            ? FieldValue.arrayRemove([userId])
            : FieldValue.arrayUnion([userId])
      }, SetOptions(merge: true));

  /// Saves a report. False if this user already reported [r].
  bool report(Resource r, String reason) {
    if (reportsFor(r).any((x) => x['by'] == userId)) return false;
    db.doc('feedback/${r.id}').set({
      'reports': FieldValue.arrayUnion([
        {'by': userId, 'reason': reason}
      ])
    }, SetOptions(merge: true));
    return true;
  }
}
