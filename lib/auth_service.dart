part of 'main.dart';

// ---------------------------------------------------------------------------
// AUTHENTICATION  = "Who are you?"   -> sign up, sign in, session, sign out
// AUTHORIZATION   = "What may you do?" -> roles + permissions + guarded routes
//
// Firebase Authentication checks the email and password and keeps the user
// signed in. The profile (name, reg no, program, role) is the Firestore
// document users/<uid>. The screens only call the methods of AuthService.
// ---------------------------------------------------------------------------

/// Firebase services. Tests put fakes in [testAuth] and [testDb].
FirebaseAuth? testAuth;
FirebaseFirestore? testDb;
FirebaseAuth get fireAuth => testAuth ?? FirebaseAuth.instance;
FirebaseFirestore get db => testDb ?? FirebaseFirestore.instance;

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

/// Which role is allowed to do what. A moderator is made by changing the
/// "role" field of a user to "moderator" in the Firebase console.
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
  final String bio;
  final UserRole role;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.regNo,
    required this.program,
    this.bio = '',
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

  AppUser copyWith({String? fullName, String? program, String? bio}) => AppUser(
        id: id,
        fullName: fullName ?? this.fullName,
        email: email,
        regNo: regNo,
        program: program ?? this.program,
        bio: bio ?? this.bio,
        role: role,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'regNo': regNo,
        'program': program,
        'bio': bio,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(String id, Map<String, dynamic> j) => AppUser(
        id: id,
        fullName: j['fullName'] as String,
        email: j['email'] as String,
        regNo: j['regNo'] as String,
        program: j['program'] as String,
        bio: j['bio'] as String? ?? '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'],
            orElse: () => UserRole.student),
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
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

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  AppUser? _user;

  bool get isSignedIn => _user != null && fireAuth.currentUser != null;

  AppUser? get currentUser => isSignedIn ? _user : null;

  /// AUTHORIZATION check: may the signed-in user do [p]?
  bool can(Permission p) {
    final user = currentUser;
    if (user == null) return false;
    return rolePermissions[user.role]?.contains(p) ?? false;
  }

  /// Called by the splash screen: if Firebase still has a signed-in user,
  /// load the profile so they go straight to the dashboard.
  Future<AppUser?> restoreSession() async {
    final u =
        fireAuth.currentUser ?? await fireAuth.authStateChanges().first;
    if (u != null && _user == null) {
      try {
        await _open(u.uid);
      } catch (_) {
        await fireAuth.signOut(); // offline or no profile: sign in again
      }
    }
    return currentUser;
  }

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String regNo,
    required String program,
    required String password,
  }) async {
    final name = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final mail = email.trim().toLowerCase();
    final reg = regNo.trim();

    // Run the format checks again here: the service must never trust the UI.
    _check(Validators.fullName(name), 'name');
    _check(Validators.email(mail), 'email');
    _check(Validators.registrationNumber(reg), 'regNo');
    _check(Validators.program(program), 'program');
    _check(Validators.newPassword(password, email: mail), 'password');

    return _guard(() async {
      final account = (await fireAuth.createUserWithEmailAndPassword(
              email: mail, password: password))
          .user!;
      final user = AppUser(
          id: account.uid,
          fullName: name,
          email: mail,
          regNo: reg,
          program: program,
          createdAt: DateTime.now());
      try {
        final taken = await db
            .collection('users')
            .where('regNo', isEqualTo: reg)
            .limit(1)
            .get();
        if (taken.docs.isNotEmpty) {
          throw const AuthException(
              'This registration number is already registered.',
              field: 'regNo');
        }
        await db.doc('users/${user.id}').set(user.toJson());
      } catch (_) {
        await account.delete(); // no half-made accounts
        rethrow;
      }
      return _open(user.id, user);
    });
  }

  Future<AppUser> signIn(
      {required String email, required String password}) async {
    final mail = email.trim().toLowerCase();
    _check(Validators.email(mail), 'email');
    _check(Validators.loginPassword(password), 'password');
    return _guard(() async {
      final account = await fireAuth.signInWithEmailAndPassword(
          email: mail, password: password);
      return _open(account.user!.uid);
    });
  }

  Future<void> signOut() async {
    AppData.instance.clear();
    await fireAuth.signOut();
    _user = null;
    notifyListeners();
  }

  Future<void> updateProfile(
      {required String fullName, required String program, String? bio}) async {
    final user = currentUser;
    if (user == null) {
      throw const AuthException(
          'Your session has ended. Please sign in again.');
    }
    final name = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
    _check(Validators.fullName(name), 'name');
    _check(Validators.program(program), 'program');
    await _guard(() => db
        .doc('users/${user.id}')
        .update({'fullName': name, 'program': program, if (bio != null) 'bio': bio.trim()}));
    _user = user.copyWith(fullName: name, program: program, bio: bio?.trim());
    notifyListeners();
  }

  /// Firebase emails a reset link. The reply is the same whether or not the
  /// account exists, so it cannot be used to find accounts.
  Future<String> requestPasswordReset(String email) async {
    final mail = email.trim().toLowerCase();
    _check(Validators.email(mail), 'email');
    try {
      await fireAuth.sendPasswordResetEmail(email: mail);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') throw AuthException(_message(e.code));
    }
    return 'If an account exists for this email, a reset link has been sent.';
  }

  // Internals ----------------------------------------------------------------

  void _check(String? error, String field) {
    if (error != null) throw AuthException(error, field: field);
  }

  /// Loads the profile (unless [user] is given) and the user's data.
  Future<AppUser> _open(String uid, [AppUser? user]) async {
    final doc = await db.doc('users/$uid').get();
    if (user == null && doc.data()?['fullName'] == null) {
      await fireAuth.signOut();
      throw const AuthException('Your profile was not found.');
    }
    user ??= AppUser.fromJson(uid, doc.data()!);
    AppData.instance.load(uid, doc.data() ?? {});
    _user = user;
    notifyListeners();
    return user;
  }

  /// Runs [f] and turns Firebase errors into messages for the screen.
  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code),
          field: e.code == 'email-already-in-use' ? 'email' : null);
    } on FirebaseException {
      throw const AuthException(
          'Could not reach the server. Please check your internet connection.');
    }
  }

  static String _message(String code) => switch (code) {
        'email-already-in-use' =>
          'An account with this email already exists. Please sign in.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' =>
          'Incorrect email or password.',
        'too-many-requests' =>
          'Too many failed attempts. Please try again later.',
        'network-request-failed' => 'No internet connection. Please try again.',
        'weak-password' => 'Please choose a stronger password.',
        'operation-not-allowed' =>
          'Email sign in is not turned on in Firebase yet.',
        _ => 'Something went wrong. Please try again.',
      };

  /// Only for tests: forget the signed-in user, like restarting the app.
  @visibleForTesting
  void resetForTest() => _user = null;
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
