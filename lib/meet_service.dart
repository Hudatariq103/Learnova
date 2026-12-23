part of 'main.dart';

/// The web OAuth client id from Google Cloud Console > APIs & Services >
/// Credentials (project learnova-21487). Empty = Google Meet is turned off.
const googleClientId =
    '296108373802-tijrjclgsn77or83t1iredlh770bjum7.apps.googleusercontent.com';

/// Makes Google Meet links with the Google Calendar API: it adds an event to
/// the user's own Google Calendar and Google attaches a Meet link to it.
class MeetService {
  static const _scope = 'https://www.googleapis.com/auth/calendar.events';
  static String? _token;
  static DateTime _tokenEnds = DateTime(2000);

  /// Called once at start-up.
  static Future<void> init() async {
    if (googleClientId.isEmpty) return;
    try {
      await GoogleSignIn.instance.initialize(clientId: googleClientId);
    } catch (_) {} // offline: createMeeting will say so
  }

  /// Returns the Meet link of a new calendar event. Call it from a button
  /// tap: the first time, Google opens a window to ask for permission.
  static Future<String> createMeeting(
      String title, DateTime start, int minutes) async {
    if (googleClientId.isEmpty) {
      throw const MeetException('Google Meet is not set up yet.');
    }
    try {
      // Google's access token lasts one hour; ask again a bit before that.
      if (_token == null || DateTime.now().isAfter(_tokenEnds)) {
        _token = (await GoogleSignIn.instance.authorizationClient
                .authorizeScopes([_scope]))
            .accessToken;
        _tokenEnds = DateTime.now().add(const Duration(minutes: 50));
      }
      final res = await http.post(
          Uri.parse('https://www.googleapis.com/calendar/v3/calendars/primary'
              '/events?conferenceDataVersion=1'),
          headers: {
            'Authorization': 'Bearer $_token',
            'Content-Type': 'application/json'
          },
          body: jsonEncode({
            'summary': 'Learnova: $title',
            'start': {'dateTime': start.toUtc().toIso8601String()},
            'end': {
              'dateTime': start
                  .add(Duration(minutes: minutes))
                  .toUtc()
                  .toIso8601String()
            },
            'conferenceData': {
              'createRequest': {
                'requestId':
                    'learnova-${DateTime.now().microsecondsSinceEpoch}',
                'conferenceSolutionKey': {'type': 'hangoutsMeet'}
              }
            }
          }));
      if (res.statusCode == 401) _token = null; // expired: ask again next time
      final link = res.statusCode == 200
          ? jsonDecode(res.body)['hangoutLink'] as String?
          : null;
      if (link == null) {
        // Google explains the problem in error.message of its JSON reply.
        final reason = res.body.contains('"message"')
            ? ': ${jsonDecode(res.body)['error']?['message']}'
            : '';
        throw MeetException(
            'Google could not create the meeting (error ${res.statusCode})$reason');
      }
      return link;
    } on MeetException {
      rethrow;
    } on GoogleSignInException {
      throw const MeetException('Google permission was not given.');
    } catch (_) {
      throw const MeetException(
          'Could not reach Google. Check your internet connection.');
    }
  }
}

class MeetException implements Exception {
  final String message;
  const MeetException(this.message);
}
