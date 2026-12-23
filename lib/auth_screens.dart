part of 'main.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? timer;
  bool _moving = false;
  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) next();
    });
  }

  /// Checks for a saved, unexpired session. Signed in -> dashboard,
  /// otherwise -> welcome screen.
  Future<void> next() async {
    if (_moving) return;
    _moving = true;
    timer?.cancel();
    final user = await AuthService.instance.restoreSession();
    if (!mounted) return;
    if (user != null) {
      home(context);
    } else {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()));
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Stack(children: [
        Positioned(
            top: -100,
            left: -110,
            child: Container(
                width: 270,
                height: 270,
                decoration: BoxDecoration(
                    color: C.mint.tone(context), shape: BoxShape.circle))),
        Positioned(
            bottom: -125,
            right: -75,
            child: Container(
                width: 290,
                height: 290,
                decoration: BoxDecoration(
                    color: C.lavender.tone(context), shape: BoxShape.circle))),
        Positioned(
            bottom: -95,
            left: -65,
            child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                    color: C.lavender.tone(context).withAlpha(90), shape: BoxShape.circle))),
        Center(
            child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Logo(size: 110),
          const SizedBox(height: 10),
          const Text('Learnova',
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2)),
          Text('Learn. Share. Grow.',
              style: TextStyle(color: C.muted.tone(context), fontSize: 16)),
          const SizedBox(height: 70),
          SizedBox(
              width: 60,
              child: LinearProgressIndicator(
                  minHeight: 4,
                  color: C.purple.tone(context),
                  backgroundColor: C.lavender.tone(context),
                  borderRadius: BorderRadius.circular(10))),
          const SizedBox(height: 12),
          TextButton(onPressed: next, child: const Text('Continue'))
        ])))
      ]));
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
          body: SafeArea(
              child: PageBody(children: [
        const SizedBox(height: 8),
        Stack(children: [
          const StudyPhoto('welcome', height: 350),
          Positioned(
              top: 14, left: 14, child: Tag('Learnova', color: C.panel.tone(context))),
          Positioned(
              bottom: 14,
              left: 14,
              child: Tag('Your campus library', color: C.lavender.tone(context)))
        ]),
        const SizedBox(height: 28),
        const Text('Learn together.\nGrow together.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                height: 1.06,
                letterSpacing: -1.4)),
        const SizedBox(height: 14),
        Text(
            'Your campus library and a community of peers, all in one place.',
            textAlign: TextAlign.center,
            style: TextStyle(color: C.muted.tone(context), fontSize: 15, height: 1.5)),
        const SizedBox(height: 34),
        PrimaryButton('Get started', () => push(context, const SignUpScreen())),
        TextButton(
            onPressed: () => push(context, const LoginScreen()),
            child: const Text('Already have an account? Sign in'))
      ])));
}

class _Books extends StatelessWidget {
  const _Books();
  Widget book(double w, Color color) => Container(
      width: w,
      height: 36,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.all(6),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
      child: Container(
          decoration: BoxDecoration(
              color: C.panel, borderRadius: BorderRadius.circular(4)),
          child: Center(
              child: Container(height: 2, width: w - 30, color: C.line))));
  @override
  Widget build(BuildContext context) => Column(children: [
        book(155, C.green),
        book(138, C.accent),
        book(168, C.green)
      ]);
}

// ============================ LOGIN ========================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;
  AutovalidateMode _mode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_loading) return; // stops double taps
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    // 1) format checks on the screen
    if (!_form.currentState!.validate()) {
      setState(() => _mode = AutovalidateMode.onUserInteraction);
      return;
    }
    // 2) business logic in the service
    setState(() => _loading = true);
    try {
      final user = await AuthService.instance
          .signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      home(context);
      demo(context, 'Welcome back, ${user.firstName}!');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        const Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Heading('Welcome back!')),
          SizedBox(width: 12),
          StudyPhoto('login', height: 112, width: 112)
        ]),
        Text('Sign in to continue your learning journey.',
            style: TextStyle(color: C.muted.tone(context), fontSize: 13)),
        const SizedBox(height: 14),
        Form(
            key: _form,
            autovalidateMode: _mode,
            child: AutofillGroup(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  LabelField('University email', 'student@university.edu',
                      icon: Icons.mail_outline_rounded,
                      keyboard: TextInputType.emailAddress,
                      controller: _email,
                      validator: Validators.email,
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.email],
                      formatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(100)
                      ],
                      enabled: !_loading),
                  LabelField('Password', 'Enter password',
                      icon: Icons.lock_outline_rounded,
                      password: true,
                      controller: _password,
                      validator: Validators.loginPassword,
                      action: TextInputAction.done,
                      autofill: const [AutofillHints.password],
                      formatters: [LengthLimitingTextInputFormatter(64)],
                      onSubmitted: (_) => _signIn(),
                      enabled: !_loading),
                ]))),
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: _loading
                    ? null
                    : () => sheet(
                        context, ResetPasswordPanel(initialEmail: _email.text)),
                child: const Text('Forgot password?'))),
        ErrorBanner(_error),
        PrimaryButton('Sign in', _signIn, loading: _loading),
        TextButton(
            onPressed: _loading
                ? null
                : () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                        builder: (_) => const SignUpScreen())),
            child: const Text('New to Learnova? Create account')),
        const SizedBox(height: 24),
        SoftCard(
            color: C.mint.tone(context),
            child: InfoLine(Icons.shield_outlined,
                'Use your verified university email to access the community.')),
        Text(
            'After too many wrong passwords, sign in is paused for a while.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: C.muted.tone(context))),
      ]);
}

class ResetPasswordPanel extends StatefulWidget {
  final String initialEmail;
  const ResetPasswordPanel({super.key, this.initialEmail = ''});
  @override
  State<ResetPasswordPanel> createState() => _ResetPasswordPanelState();
}

class _ResetPasswordPanelState extends State<ResetPasswordPanel> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  bool _loading = false;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final msg = await AuthService.instance.requestPasswordReset(_email.text);
      if (!mounted) return;
      Navigator.pop(context);
      demo(context, msg);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      demo(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
      key: _form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Reset password', 'Enter your university email.'),
        LabelField('University email', 'student@university.edu',
            keyboard: TextInputType.emailAddress,
            controller: _email,
            validator: Validators.email,
            formatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            onSubmitted: (_) => _send()),
        PrimaryButton('Send reset link', _send, loading: _loading),
        const SizedBox(height: 8),
        Text(
            'Check your inbox and spam folder for the link.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: C.muted.tone(context))),
      ]));
}

// ============================ SIGN UP ======================================

const programOptions = [
  'BSIT / Semester 3',
  'BSCS / Semester 3',
  'BSSE / Semester 3',
  'BSIT / Semester 4',
  'BSCS / Semester 5'
];

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _regNo = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _program = programOptions.first;
  bool _agreed = false;
  bool _loading = false;
  String? _error;
  AutovalidateMode _mode = AutovalidateMode.disabled;

  @override
  void dispose() {
    for (final c in [_name, _email, _regNo, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final formOk = _form.currentState!.validate();
    if (!_agreed)
      setState(() =>
          _error = 'Please confirm that you are a student of this university.');
    if (!formOk || !_agreed) {
      setState(() => _mode = AutovalidateMode.onUserInteraction);
      return;
    }
    setState(() => _loading = true);
    try {
      final user = await AuthService.instance.signUp(
          fullName: _name.text,
          email: _email.text,
          regNo: _regNo.text,
          program: _program,
          password: _password.text);
      if (!mounted) return;
      home(context);
      demo(context, 'Account created. Welcome, ${user.firstName}!');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(children: [
        const Heading(
            'Create account', 'Join your university learning community.'),
        Form(
            key: _form,
            autovalidateMode: _mode,
            child: AutofillGroup(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  LabelField('Full name', 'Huda Tariq',
                      controller: _name,
                      validator: Validators.fullName,
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.name],
                      formatters: [LengthLimitingTextInputFormatter(50)],
                      enabled: !_loading),
                  LabelField('University email', 'student@university.edu',
                      keyboard: TextInputType.emailAddress,
                      controller: _email,
                      validator: Validators.email,
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.email],
                      formatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(100)
                      ],
                      enabled: !_loading),
                  LabelField('Registration number', '2502125',
                      keyboard: TextInputType.number,
                      controller: _regNo,
                      validator: Validators.registrationNumber,
                      action: TextInputAction.next,
                      formatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8)
                      ],
                      enabled: !_loading),
                  SelectField('Program / semester', programOptions,
                      initial: _program,
                      validator: Validators.program, onChanged: (v) {
                    if (v != null) _program = v;
                  }),
                  LabelField('Password', 'Create password',
                      password: true,
                      controller: _password,
                      validator: (v) =>
                          Validators.newPassword(v, email: _email.text),
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.newPassword],
                      formatters: [LengthLimitingTextInputFormatter(64)],
                      onChanged: (_) => setState(() {}),
                      enabled: !_loading),
                  PasswordRules(password: _password.text),
                  LabelField('Confirm password', 'Type the password again',
                      password: true,
                      controller: _confirm,
                      validator: (v) =>
                          Validators.confirmPassword(v, _password.text),
                      action: TextInputAction.done,
                      formatters: [LengthLimitingTextInputFormatter(64)],
                      onSubmitted: (_) => _create(),
                      enabled: !_loading),
                ]))),
        CheckboxListTile(
            value: _agreed,
            onChanged:
                _loading ? null : (v) => setState(() => _agreed = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: const Text(
                'I am a current student and will only share permitted material.',
                style: TextStyle(fontSize: 12.5))),
        const SizedBox(height: 4),
        ErrorBanner(_error),
        PrimaryButton('Create account', _create, loading: _loading),
        const SizedBox(height: 10),
        Text(
            'Email verification will be added when Firebase is connected.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: C.muted.tone(context))),
        TextButton(
            onPressed: _loading
                ? null
                : () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen())),
            child: const Text('Already registered? Sign in')),
      ]);
}

/// Live checklist under the password box: each rule turns green when met.
class PasswordRules extends StatelessWidget {
  final String password;
  const PasswordRules({super.key, required this.password});
  @override
  Widget build(BuildContext context) {
    final rules = <String, bool>{
      '8+ characters': password.length >= 8,
      'A-Z': RegExp(r'[A-Z]').hasMatch(password),
      'a-z': RegExp(r'[a-z]').hasMatch(password),
      '0-9': RegExp(r'[0-9]').hasMatch(password),
      'Symbol': RegExp(r'[^A-Za-z0-9\s]').hasMatch(password),
    };
    return Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final r in rules.entries)
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                    color: r.value ? C.mint.tone(context) : C.panel.tone(context),
                    borderRadius: BorderRadius.circular(30)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                      r.value
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 14,
                      color: r.value ? C.green.tone(context) : C.muted.tone(context)),
                  const SizedBox(width: 4),
                  Text(r.key,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w600)),
                ])),
        ]));
  }
}
