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

  List<dynamic> toJson() =>
      [partner, skill, place, online, start.toIso8601String(), minutes, status];
  factory Session.fromJson(List<dynamic> j) =>
      Session(j[0], j[1], j[2], j[3], DateTime.parse(j[4]), j[5], j[6]);
}

/// Skills, sessions and bookmarks of the signed-in user.
/// Change a list, then call [save]: it stores the data on this device and
/// refreshes the screens.
class AppData extends ChangeNotifier {
  AppData._();
  static final AppData instance = AppData._();

  List<String> teach = [], learn = [], bookmarks = [];
  List<Session> sessions = [];
  late SharedPreferences _prefs;
  String _key = '';

  /// Called after sign in. Every account has its own saved data.
  void load(SharedPreferences prefs, String userId) {
    _prefs = prefs;
    _key = 'learnova.data.$userId';
    final Map<String, dynamic> j = jsonDecode(prefs.getString(_key) ?? '{}');
    teach = List<String>.from(j['teach'] ?? []);
    learn = List<String>.from(j['learn'] ?? []);
    bookmarks = List<String>.from(j['bookmarks'] ?? []);
    sessions = [for (final s in j['sessions'] ?? []) Session.fromJson(s)];
    notifyListeners();
  }

  void save() {
    _prefs.setString(
        _key,
        jsonEncode({
          'teach': teach,
          'learn': learn,
          'bookmarks': bookmarks,
          'sessions': sessions
        }));
    notifyListeners();
  }

  void toggleBookmark(String title) {
    if (!bookmarks.remove(title)) bookmarks.add(title);
    save();
  }

  /// Sessions with this [status], earliest first.
  List<Session> sessionsWith(int status) =>
      sessions.where((s) => s.status == status).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Session? get nextSession =>
      sessionsWith(1).where((s) => s.start.isAfter(DateTime.now())).firstOrNull;
}
