import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/main.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

Future<void> fill(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    testAuth = MockFirebaseAuth();
    testDb = FakeFirebaseFirestore();
    AuthService.instance.resetForTest();
    AppData.instance.clear();
  });

  testWidgets('Sign up, use tabs, sign out, then sign in again', (tester) async {
    await tester.pumpWidget(const LearnovaApp());
    expect(find.text('Learnova'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Learn together.\nGrow together.'), findsOneWidget);

    await tapVisible(tester, find.text('Get started'));

    // Empty form: format checks must block the sign up.
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Create account'));
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Your learning hub'), findsNothing);

    // Fields: 0 name, 1 email, 2 reg no, 3 password, 4 confirm
    await fill(tester, 0, 'Afiaa Khan');
    await fill(tester, 1, 'afiaa@uni.edu.pk');
    await fill(tester, 2, '231561');
    await fill(tester, 3, 'Secure#2026');
    await fill(tester, 4, 'Secure#2026');
    await tapVisible(tester, find.byType(Checkbox));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Create account'));
    expect(find.text('Your learning hub'), findsOneWidget);
    expect(find.text('Hello, Afiaa!'), findsOneWidget);

    for (final entry in {'Library': 'Academic Library', 'Swap': 'Skill Swap', 'Sessions': 'My Sessions', 'Profile': 'My Profile'}.entries) {
      await tester.tap(find.text(entry.key).last);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsWidgets);
    }
    expect(find.text('Afiaa Khan'), findsOneWidget);

    // Sign out -> back to welcome
    await tapVisible(tester, find.text('Sign out'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Sign out'));
    expect(find.text('Learn together.\nGrow together.'), findsOneWidget);
    expect(AuthService.instance.isSignedIn, isFalse);

    // Wrong password is refused (the fake is told to refuse this one)
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null, {#password: 'Wrong#2026'}))
        .on(testAuth!)
        .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
    await tapVisible(tester, find.text('Already have an account? Sign in'));
    await fill(tester, 0, 'afiaa@uni.edu.pk');
    await fill(tester, 1, 'Wrong#2026');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Sign in'));
    expect(find.text('Incorrect email or password.'), findsOneWidget);

    // Correct password works
    await fill(tester, 1, 'Secure#2026');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Sign in'));
    expect(find.text('Your learning hub'), findsOneWidget);
  });

  testWidgets('Secondary UI pages render', (tester) async {
    final pages = <Widget>[
      const LoginScreen(), const SignUpScreen(), const UploadResourceScreen(),
      PdfViewerScreen(samples.first), const StudentDetailsScreen(), const ManageSkillsScreen(),
      const BookSessionScreen(), const AchievementsScreen(),
    ];
    for (final page in pages) {
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: page.runtimeType.toString());
    }
  });

  testWidgets('Protected page shows sign-in message when signed out', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RequireAuth(child: Text('secret'))));
    await tester.pumpAndSettle();
    expect(find.text('secret'), findsNothing);
    expect(find.text('Please sign in'), findsOneWidget);
  });
}
