part of 'main.dart';

// ---------------------------------------------------------------------------
// AUTHENTICATION  = "Who are you?"   -> sign up, sign in, session, sign out
// AUTHORIZATION   = "What may you do?" -> roles + permissions + guarded routes
//
// This version keeps accounts in the app's memory (no extra packages and no
// server needed). Accounts last until the app is fully closed. Passwords are never stored: only a salted
// PBKDF2-SHA256 hash is saved. When Firebase is added later, only the inside
// of AuthService has to change; the screens call the same methods.
// ---------------------------------------------------------------------------

enum UserRole { student, moderator }

enum Permission {
  useApp,
  uploadResource,
  editOwnResource,
  deleteAnyResource,
  bookSession,
  manageSkills,
  reviewReports,
}

/// Which role is allowed to do what.
const Map<UserRole, Set<Permission>> rolePermissions = {
  UserRole.student: {
    Permission.useApp,
    Permission.uploadResource,
    Permission.editOwnResource,
    Permission.bookSession,
    Permission.manageSkills,
  },
  UserRole.moderator: {
    Permission.useApp,
    Permission.uploadResource,
    Permission.editOwnResource,
    Permission.deleteAnyResource,
    Permission.bookSession,
    Permission.manageSkills,
    Permission.reviewReports,
  },
};

class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String regNo;
  final String program;
  final UserRole role;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.regNo,
    required this.program,
    this.role = UserRole.student,
    required this.createdAt,
  });

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  AppUser copyWith({String? fullName, String? program}) => AppUser(
        id: id,
        fullName: fullName ?? this.fullName,
        email: email,
        regNo: regNo,
        program: program ?? this.program,
        role: role,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'regNo': regNo,
        'program': program,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        fullName: j['fullName'] as String,
        email: j['email'] as String,
        regNo: j['regNo'] as String,
        program: j['program'] as String,
        role: UserRole.values.firstWhere((r) => r.name == j['role'],
            orElse: () => UserRole.student),
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// What is saved for each account. The plain password is never kept.
class _StoredAccount {
  AppUser user;
  final String salt;
  final String passwordHash;
  int failedAttempts;
  DateTime? lockedUntil;

  _StoredAccount(
      {required this.user,
      required this.salt,
      required this.passwordHash,
      this.failedAttempts = 0,
      this.lockedUntil});

  Map<String, dynamic> toJson() => {
        'user': user.toJson(),
        'salt': salt,
        'hash': passwordHash,
        'failed': failedAttempts,
        'lockedUntil': lockedUntil?.toIso8601String(),
      };

  factory _StoredAccount.fromJson(Map<String, dynamic> j) => _StoredAccount(
        user: AppUser.fromJson(Map<String, dynamic>.from(j['user'] as Map)),
        salt: j['salt'] as String,
        passwordHash: j['hash'] as String,
        failedAttempts: (j['failed'] as num?)?.toInt() ?? 0,
        lockedUntil: j['lockedUntil'] == null
            ? null
            : DateTime.tryParse(j['lockedUntil'] as String),
      );
}

class _Session {
  final String userId;
  final String token;
  final DateTime expiresAt;
  const _Session(this.userId, this.token, this.expiresAt);

  bool get isExpired => !DateTime.now().isBefore(expiresAt);

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'token': token,
        'expiresAt': expiresAt.toIso8601String()
      };

  static _Session? fromJson(Map<String, dynamic> j) {
    final expires = DateTime.tryParse(j['expiresAt'] as String? ?? '');
    if (expires == null || j['userId'] == null || j['token'] == null)
      return null;
    return _Session(j['userId'] as String, j['token'] as String, expires);
  }
}

/// Error with a message that is safe to show on screen.
/// [field] tells the form which box to highlight (e.g. 'email').
class AuthException implements Exception {
  final String message;
  final String? field;
  const AuthException(this.message, {this.field});
  @override
  String toString() => message;
}

/// Simple key-value storage kept in memory. It has the same methods as
/// SharedPreferences, so it can be swapped for real storage later.
class _MemoryStore {
  _MemoryStore._();
  static final _MemoryStore instance = _MemoryStore._();
  final Map<String, String> _data = {};
  String? getString(String key) => _data[key];
  Future<bool> setString(String key, String value) async {
    _data[key] = value;
    return true;
  }

  Future<bool> remove(String key) async {
    _data.remove(key);
    return true;
  }
}

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  // Business rules -----------------------------------------------------------
  static const int maxFailedAttempts = 5;
  static const Duration lockDuration = Duration(minutes: 5);
  static const Duration sessionLength = Duration(days: 7);
  static const int _hashIterations = 2000;

  static const String _accountsKey = 'learnova.accounts.v1';
  static const String _sessionKey = 'learnova.session.v1';

  final Map<String, _StoredAccount> _accounts = {}; // key = lower-case email
  final Random _random = Random.secure();
  _MemoryStore? _prefs;
  Future<void>? _loading;
  _Session? _session;
  AppUser? _user;

  // Session state ------------------------------------------------------------

  /// True only while a session exists and has not expired.
  bool get isSignedIn {
    final s = _session;
    if (s == null || _user == null) return false;
    if (s.isExpired) {
      _expireSession();
      return false;
    }
    return true;
  }

  AppUser? get currentUser => isSignedIn ? _user : null;

  /// AUTHORIZATION check: may the signed-in user do [p]?
  bool can(Permission p) {
    final user = currentUser;
    if (user == null) return false;
    return rolePermissions[user.role]?.contains(p) ?? false;
  }

  /// Called by the splash screen: loads saved accounts and an earlier
  /// session, so a signed-in user goes straight to the dashboard.
  Future<AppUser?> restoreSession() async {
    await _ensureLoaded();
    return currentUser;
  }

  // Sign up ------------------------------------------------------------------

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String regNo,
    required String program,
    required String password,
  }) async {
    await _ensureLoaded();
    final name = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final mail = email.trim().toLowerCase();
    final reg = regNo.trim();

    // Run the format checks again here: the service must never trust the UI.
    _check(Validators.fullName(name), 'name');
    _check(Validators.email(mail), 'email');
    _check(Validators.registrationNumber(reg), 'regNo');
    _check(Validators.program(program), 'program');
    _check(Validators.newPassword(password, email: mail), 'password');

    if (_accounts.containsKey(mail)) {
      throw const AuthException(
          'An account with this email already exists. Please sign in.',
          field: 'email');
    }
    if (_accounts.values.any((a) => a.user.regNo == reg)) {
      throw const AuthException(
          'This registration number is already registered.',
          field: 'regNo');
    }

    final salt = _randomString(16);
    final user = AppUser(
      id: _randomString(12),
      fullName: name,
      email: mail,
      regNo: reg,
      program: program,
      createdAt: DateTime.now(),
    );
    _accounts[mail] = _StoredAccount(
        user: user, salt: salt, passwordHash: _hashPassword(password, salt));
    await _saveAccounts();
    await _startSession(user);
    return user;
  }

  // Sign in ------------------------------------------------------------------

  Future<AppUser> signIn(
      {required String email, required String password}) async {
    await _ensureLoaded();
    final mail = email.trim().toLowerCase();
    _check(Validators.email(mail), 'email');
    _check(Validators.loginPassword(password), 'password');

    const wrong = AuthException('Incorrect email or password.');
    final account = _accounts[mail];
    if (account == null) {
      // Do the same amount of work as a real check, so the response time
      // does not reveal whether the email is registered.
      _hashPassword(password, 'AAAAAAAAAAAAAAAAAAAAAA==');
      throw wrong;
    }

    final now = DateTime.now();
    final locked = account.lockedUntil;
    if (locked != null && now.isBefore(locked)) {
      throw AuthException(_lockMessage(locked.difference(now)));
    }

    if (!_safeEquals(
        _hashPassword(password, account.salt), account.passwordHash)) {
      account.failedAttempts++;
      if (account.failedAttempts >= maxFailedAttempts) {
        account.failedAttempts = 0;
        account.lockedUntil = now.add(lockDuration);
        await _saveAccounts();
        throw AuthException(_lockMessage(lockDuration));
      }
      await _saveAccounts();
      throw wrong;
    }

    account
      ..failedAttempts = 0
      ..lockedUntil = null;
    await _saveAccounts();
    await _startSession(account.user);
    return account.user;
  }

  // Sign out -----------------------------------------------------------------

  Future<void> signOut() async {
    await _ensureLoaded();
    _session = null;
    _user = null;
    await _prefs?.remove(_sessionKey);
    notifyListeners();
  }

  // Profile ------------------------------------------------------------------

  Future<void> updateProfile(
      {required String fullName, required String program}) async {
    final user = currentUser;
    if (user == null)
      throw const AuthException(
          'Your session has ended. Please sign in again.');
    final name = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
    _check(Validators.fullName(name), 'name');
    _check(Validators.program(program), 'program');
    final updated = user.copyWith(fullName: name, program: program);
    _accounts[user.email]?.user = updated;
    _user = updated;
    await _saveAccounts();
    notifyListeners();
  }

  /// No email server yet, so nothing is sent. The reply is the same whether
  /// or not the account exists, so it cannot be used to find accounts.
  Future<String> requestPasswordReset(String email) async {
    await _ensureLoaded();
    _check(Validators.email(email), 'email');
    return 'If an account exists for this email, a reset link will be sent.';
  }

  // Internals ----------------------------------------------------------------

  void _check(String? error, String field) {
    if (error != null) throw AuthException(error, field: field);
  }

  String _lockMessage(Duration left) {
    final minutes = (left.inSeconds / 60).ceil();
    return 'Too many failed attempts. Try again in $minutes minute${minutes == 1 ? '' : 's'}.';
  }

  Future<void> _ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    _prefs = _MemoryStore.instance;
    final rawAccounts = _prefs!.getString(_accountsKey);
    if (rawAccounts != null) {
      try {
        for (final item in jsonDecode(rawAccounts) as List) {
          final a =
              _StoredAccount.fromJson(Map<String, dynamic>.from(item as Map));
          _accounts[a.user.email] = a;
        }
      } catch (_) {
        _accounts.clear(); // corrupted data: start fresh rather than crash
      }
    }
    final rawSession = _prefs!.getString(_sessionKey);
    if (rawSession != null) {
      try {
        final s = _Session.fromJson(
            Map<String, dynamic>.from(jsonDecode(rawSession) as Map));
        _StoredAccount? owner;
        for (final a in _accounts.values) {
          if (s != null && a.user.id == s.userId) owner = a;
        }
        if (s != null && owner != null && !s.isExpired) {
          _session = s;
          _user = owner.user;
        } else {
          await _prefs!.remove(_sessionKey);
        }
      } catch (_) {
        await _prefs!.remove(_sessionKey);
      }
    }
  }

  Future<void> _saveAccounts() async {
    await _prefs?.setString(_accountsKey,
        jsonEncode(_accounts.values.map((a) => a.toJson()).toList()));
  }

  Future<void> _startSession(AppUser user) async {
    _user = user;
    _session =
        _Session(user.id, _randomString(32), DateTime.now().add(sessionLength));
    await _prefs?.setString(_sessionKey, jsonEncode(_session!.toJson()));
    notifyListeners();
  }

  void _expireSession() {
    _session = null;
    _user = null;
    _prefs?.remove(_sessionKey);
    // Tell listeners after the current frame, not in the middle of a build.
    Future.microtask(notifyListeners);
  }

  String _randomString(int bytes) =>
      base64UrlEncode(List<int>.generate(bytes, (_) => _random.nextInt(256)));

  /// PBKDF2 with HMAC-SHA256 (one 32-byte block). A salt makes the same
  /// password give a different hash for every user; many rounds make
  /// guessing slow.
  static String _hashPassword(String password, String salt) => base64Encode(
      pbkdf2Sha256(utf8.encode(password), utf8.encode(salt), _hashIterations));

  /// Compares every character, so timing does not show where they differ.
  static bool _safeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Only for tests: the saved accounts text.
  @visibleForTesting
  String debugStoredAccounts() =>
      _MemoryStore.instance.getString(_accountsKey) ?? '';

  /// Only for tests: forget what is loaded, like restarting the app.
  /// With [clearStorage] the saved accounts are deleted too.
  @visibleForTesting
  void resetForTest({bool clearStorage = false}) {
    if (clearStorage) _MemoryStore.instance._data.clear();
    _accounts.clear();
    _session = null;
    _user = null;
    _prefs = null;
    _loading = null;
  }
}

/// Wrap a screen with this to protect it. If nobody is signed in, or the
/// user lacks [permission], a message is shown instead of the screen.
class RequireAuth extends StatelessWidget {
  final Widget child;
  final Permission permission;
  const RequireAuth(
      {super.key, required this.child, this.permission = Permission.useApp});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AuthService.instance,
        builder: (context, _) {
          final auth = AuthService.instance;
          if (auth.can(permission)) return child;
          final signedIn = auth.isSignedIn;
          return Scaffold(
            body: SafeArea(
              child: PageBody(children: [
                const SizedBox(height: 60),
                const Center(
                    child: RoundIcon(Icons.lock_outline_rounded,
                        color: C.lavender, size: 70)),
                const SizedBox(height: 20),
                Heading(
                    signedIn ? 'Access denied' : 'Please sign in',
                    signedIn
                        ? 'Your account does not have permission to open this page.'
                        : 'Your session has ended. Sign in to continue.'),
                PrimaryButton(signedIn ? 'Go back' : 'Go to sign in', () {
                  if (signedIn) {
                    Navigator.maybePop(context);
                  } else {
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                            builder: (_) => const LoginScreen()),
                        (_) => false);
                  }
                }),
              ]),
            ),
          );
        },
      );
}
