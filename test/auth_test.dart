import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SHA-256', () {
    String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    test('matches the standard test values', () {
      expect(hex(sha256Bytes(utf8.encode(''))), 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
      expect(hex(sha256Bytes(utf8.encode('abc'))), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    });
  });

  group('Format checks', () {
    test('full name', () {
      expect(Validators.fullName('Huda Tariq'), isNull);
      expect(Validators.fullName('M. Ali'), isNull);
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('Al'), isNotNull);
      expect(Validators.fullName('Huda123'), isNotNull);
    });
    test('email', () {
      expect(Validators.email('student@university.edu'), isNull);
      expect(Validators.email('a.b@students.au.edu.pk'), isNull);
      expect(Validators.email('  Student@Uni.EDU  '), isNull);
      expect(Validators.email('student@gmail.com'), isNotNull); // not university
      expect(Validators.email('student@uni'), isNotNull);
      expect(Validators.email('stu..dent@uni.edu'), isNotNull);
      expect(Validators.email(''), isNotNull);
    });
    test('registration number', () {
      expect(Validators.registrationNumber('231561'), isNull);
      expect(Validators.registrationNumber('2502125'), isNull);
      expect(Validators.registrationNumber('12345'), isNotNull);
      expect(Validators.registrationNumber('123456789'), isNotNull);
      expect(Validators.registrationNumber('23A561'), isNotNull);
    });
    test('new password', () {
      expect(Validators.newPassword('Secure#2026'), isNull);
      expect(Validators.newPassword('Sh#1'), isNotNull); // too short
      expect(Validators.newPassword('secure#2026'), isNotNull); // no capital
      expect(Validators.newPassword('SECURE#2026'), isNotNull); // no small
      expect(Validators.newPassword('Secure#abcd'), isNotNull); // no number
      expect(Validators.newPassword('Secure2026'), isNotNull); // no symbol
      expect(Validators.newPassword('Secure #2026'), isNotNull); // space
      expect(Validators.newPassword('Afiaa#2026x', email: 'afiaa@uni.edu'), isNotNull); // contains email name
    });
    test('confirm password', () {
      expect(Validators.confirmPassword('Abc#1234', 'Abc#1234'), isNull);
      expect(Validators.confirmPassword('Abc#1235', 'Abc#1234'), isNotNull);
    });
  });

  group('AuthService', () {
    final auth = AuthService.instance;
    Future<void> register() => auth.signUp(
        fullName: 'Afiaa Khan', email: 'afiaa@uni.edu', regNo: '231561', program: 'BSCS / Semester 5', password: 'Secure#2026');

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      auth.resetForTest(clearStorage: true);
    });

    test('sign up signs the user in and hides the password', () async {
      await register();
      expect(auth.isSignedIn, isTrue);
      expect(auth.currentUser!.initials, 'AK');
      expect(auth.debugStoredAccounts().contains('Secure#2026'), isFalse);
    });

    test('duplicate email and registration number are refused', () async {
      await register();
      await auth.signOut();
      await expectLater(register(), throwsA(isA<AuthException>().having((e) => e.field, 'field', 'email')));
      await expectLater(
          auth.signUp(fullName: 'Other Person', email: 'other@uni.edu', regNo: '231561', program: 'BSIT / Semester 3', password: 'Other#2026'),
          throwsA(isA<AuthException>().having((e) => e.field, 'field', 'regNo')));
    });

    test('sign in: wrong password refused, right one accepted, email not case sensitive', () async {
      await register();
      await auth.signOut();
      await expectLater(auth.signIn(email: 'afiaa@uni.edu', password: 'Wrong#2026'), throwsA(isA<AuthException>()));
      await expectLater(auth.signIn(email: 'nobody@uni.edu', password: 'Secure#2026'), throwsA(isA<AuthException>()));
      final user = await auth.signIn(email: ' AFIAA@uni.edu ', password: 'Secure#2026');
      expect(user.fullName, 'Afiaa Khan');
    });

    test('account locks after too many wrong passwords', () async {
      await register();
      await auth.signOut();
      for (var i = 0; i < AuthService.maxFailedAttempts; i++) {
        await expectLater(auth.signIn(email: 'afiaa@uni.edu', password: 'Wrong#2026'), throwsA(isA<AuthException>()));
      }
      // even the correct password is refused while locked
      await expectLater(auth.signIn(email: 'afiaa@uni.edu', password: 'Secure#2026'),
          throwsA(isA<AuthException>().having((e) => e.message, 'message', contains('Too many'))));
    });

    test('saved session is restored when the service reloads', () async {
      await register();
      auth.resetForTest(); // reload; stored data is kept
      final user = await auth.restoreSession();
      expect(user?.email, 'afiaa@uni.edu');
    });

    test('authorization: students cannot delete others\' resources; signed-out users can do nothing', () async {
      expect(auth.can(Permission.useApp), isFalse);
      await register();
      expect(auth.can(Permission.uploadResource), isTrue);
      expect(auth.can(Permission.deleteAnyResource), isFalse);
      await auth.signOut();
      expect(auth.can(Permission.uploadResource), isFalse);
    });

    test('profile update keeps format checks', () async {
      await register();
      await auth.updateProfile(fullName: 'Afiaa  Ahmed', program: 'BSCS / Semester 5');
      expect(auth.currentUser!.fullName, 'Afiaa Ahmed');
      await expectLater(auth.updateProfile(fullName: 'X1', program: 'BSCS / Semester 5'), throwsA(isA<AuthException>()));
    });
  });
}
