part of 'main.dart';

/// One learning session. [status]: 0 = pending, 1 = upcoming, 2 = completed.
class Session {
  final String partner, skill, place;
  final bool online;
  final DateTime start;
  final int minutes;
  int status;
  final String id, requesterId, recipientId;
  final Map<String, dynamic> reviews;
  bool get shared => id.isNotEmpty;
  String otherId(String me) => requesterId == me ? recipientId : requesterId;
  Session(this.partner, this.skill, this.place, this.online, this.start,
      this.minutes, this.status, {this.id = '', this.requesterId = '',
      this.recipientId = '', this.reviews = const {}});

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

class Connection {
  final String id, requester, recipient, status;
  Connection(this.id, Map<String, dynamic> j)
      : requester = j['requesterId'], recipient = j['recipientId'],
        status = j['status'];
  String other(String me) => requester == me ? recipient : requester;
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
  List<Peer> peers = [];
  List<Connection> connections = [];
  List<Session> sharedSessions = [];
  List<Map<String, dynamic>> ratings = [];
  bool peersLoading = true;
  String? syncError;

  Connection? connectionWith(String peerId) =>
      connections.where((c) => c.other(userId) == peerId).firstOrNull;
  int completedWith(String peerId) => sharedSessions.where((s) =>
      s.status == 2 && s.otherId(userId) == peerId).length;
  List<Session> get completed => sharedSessions.where((s) => s.status == 2).toList();
  List<Resource> get ownUploads => uploads.where((r) => r.owner == userId).toList();
  int get helpfulCount => ownUploads.fold<int>(0, (n, r) => n + helpfulFor(r).where((id) => id != userId).length);
  int get points => completed.length * 50 + ownUploads.length * 20 + helpfulCount * 5;
  int get milestone => (points ~/ 200 + 1) * 200;
  double get progress => (points % 200) / 200;
  String ratingFor(String id) {
    final received = ratings.where((r) => r['targetId'] == id).toList();
    if (received.isEmpty) return 'Not rated yet';
    final total = received.fold<int>(0, (n, r) => n + (r['stars'] as int));
    return '${(total / received.length).toStringAsFixed(1)} / 5';
  }
  void _onSyncError(Object e) {
    syncError = 'Could not sync requests or students. Check connection and Firestore rules.';
    peersLoading = false;
    notifyListeners();
  }

  Future<void> connect(Peer p) async {
    if (p.id == userId || p.id.isEmpty) throw StateError('Choose another student.');
    final pair = [userId, p.id]..sort();
    final ref = db.collection('connections').doc(pair.join('__'));
    await db.runTransaction((tx) async {
      final old = await tx.get(ref);
      if (old.exists && old.data()?['status'] != 'declined') {
        throw StateError('A connection already exists.');
      }
      tx.set(ref, {'requesterId': userId, 'recipientId': p.id,
        'participants': pair, 'status': 'pending'});
    });
  }
  Future<void> respond(Connection c, bool accept) async {
    if (c.recipient != userId || c.status != 'pending') throw StateError('Only the recipient can respond.');
    await db.doc('connections/${c.id}').update({'status': accept ? 'accepted' : 'declined'});
  }
  Future<void> requestSession(Peer p, String skill, String place, bool online,
      DateTime start, int minutes, {Session? old}) async {
    if (p.id == userId || p.id.isEmpty) throw StateError('Choose another student.');
    final name = AuthService.instance.currentUser?.fullName;
    if (name == null) throw StateError('Please sign in.');
    final fields = {'skill': skill, 'place': place, 'online': online,
      'start': start.toIso8601String(), 'minutes': minutes, 'status': 0};
    if (old != null) {
      if (!old.shared || old.requesterId != userId || old.recipientId != p.id || old.status >= 2) {
        throw StateError('Only the requester may reschedule.');
      }
      await db.doc('sessions/${old.id}').update(fields);
    } else {
      await db.collection('sessions').add({...fields, 'requesterId': userId,
        'recipientId': p.id, 'participants': [userId, p.id],
        'requesterName': name, 'recipientName': p.name, 'reviews': <String, dynamic>{}});
    }
  }
  Future<void> changeSession(Session s, int status) async {
    if (!s.shared || (s.requesterId != userId && s.recipientId != userId)) throw StateError('Not a shared session with you.');
    if (status == 1 && (s.recipientId != userId || s.status != 0)) {
      throw StateError('Only your partner can accept.');
    }
    if (status == 2 && s.status != 1) throw StateError('Session is not accepted.');
    if (![1, 2, 3].contains(status) || (status == 3 && s.status >= 2)) throw StateError('Invalid session action.');
    await db.doc('sessions/${s.id}').update({'status': status});
  }
  Future<void> reviewSession(Session s, int stars, String comment) async {
    if (!s.shared || (s.requesterId != userId && s.recipientId != userId) ||
        s.status != 2 || stars < 1 || stars > 5 ||
        comment.trim().isEmpty || comment.trim().length > 1000) {
      throw StateError('Select stars and enter feedback for a completed session.');
    }
    final uid = userId;
    final target = s.otherId(uid);
    final ref = db.doc('sessions/${s.id}');
    final rating = db.doc('sessionRatings/${s.id}_$uid');
    await db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data()!;
      if (current['status'] != 2 || (current['reviews'] as Map).containsKey(uid)) {
        throw StateError('Feedback already submitted.');
      }
      tx.update(ref, {'reviews.$uid': {'stars': stars, 'comment': comment.trim()}});
      tx.set(rating, {'sessionId': s.id, 'authorId': uid, 'targetId': target, 'stars': stars});
    });
  }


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
      db.collection('users').snapshots().listen((q) {
        peers = [for (final doc in q.docs)
          if (doc.id != userId && doc.data()['role'] == 'student' && doc.data()['fullName'] is String)
            Peer.fromJson(doc.id, doc.data())];
        peersLoading = false;
        notifyListeners();
      }, onError: _onSyncError),
      db.collection('connections').where('participants', arrayContains: userId)
          .snapshots().listen((q) {
        connections = [for (final doc in q.docs) Connection(doc.id, doc.data())];
        notifyListeners();
      }, onError: _onSyncError),
      db.collection('sessions').where('participants', arrayContains: userId)
          .snapshots().listen((q) {
        sharedSessions = [for (final doc in q.docs) _shared(doc.id, doc.data())];
        notifyListeners();
      }, onError: _onSyncError),
      db.collection('sessionRatings').snapshots().listen((q) {
        ratings = [for (final doc in q.docs) doc.data()];
        notifyListeners();
      }, onError: _onSyncError),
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

  Session _shared(String id, Map<String, dynamic> j) => Session(
    j['requesterId'] == userId ? j['recipientName'] : j['requesterName'],
    j['skill'], j['place'], j['online'], DateTime.parse(j['start']),
    j['minutes'], j['status'], id: id, requesterId: j['requesterId'],
    recipientId: j['recipientId'], reviews: Map<String, dynamic>.from(j['reviews'] ?? {}));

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
    peers = [];
    connections = [];
    sharedSessions = [];
    ratings = [];
    peersLoading = true;
    syncError = null;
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
      [...sessions, ...sharedSessions].where((s) => s.status == status).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Session? get nextSession =>
      sessionsWith(1).where((s) => s.start.isAfter(DateTime.now())).firstOrNull;

  /// Uploads first, then the sample resources.
  List<Resource> get resources => [...uploads, ...academicPapers, ...samples];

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
    if (r.asset.isNotEmpty) {
      final bytes = await rootBundle.load(r.asset);
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    }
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
