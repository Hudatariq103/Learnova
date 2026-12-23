import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/main.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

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


  group('AuthService (Firebase fakes)', () {
    final auth = AuthService.instance;
    late MockFirebaseAuth fake;
    late FakeFirebaseFirestore store;
    Future<AppUser> register({String email = 'afiaa@uni.edu', String regNo = '231561'}) => auth.signUp(
        fullName: 'Afiaa Khan', email: email, regNo: regNo, program: 'BSCS / Semester 5', password: 'Secure#2026');

    setUp(() {
      testAuth = fake = MockFirebaseAuth();
      testDb = store = FakeFirebaseFirestore();
      auth.resetForTest();
      AppData.instance.clear();
    });

    test('sign up signs the user in and saves the profile, not the password', () async {
      final user = await register();
      expect(auth.isSignedIn, isTrue);
      expect(auth.currentUser!.initials, 'AK');
      final doc = (await store.doc('users/${user.id}').get()).data()!;
      expect(doc['regNo'], '231561');
      expect(doc['role'], 'student');
      expect(doc.toString().contains('Secure#2026'), isFalse);
    });

    test('duplicate email and registration number are refused', () async {
      await register();
      await auth.signOut();
      await expectLater(register(email: 'other@uni.edu'),
          throwsA(isA<AuthException>().having((e) => e.field, 'field', 'regNo')));
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(fake)
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));
      await expectLater(register(regNo: '231562'),
          throwsA(isA<AuthException>().having((e) => e.field, 'field', 'email')));
    });

    test('sign in loads the profile; Firebase errors become clear messages', () async {
      await register();
      await auth.signOut();
      expect(auth.isSignedIn, isFalse);
      final user = await auth.signIn(email: ' AFIAA@uni.edu ', password: 'Secure#2026');
      expect(user.fullName, 'Afiaa Khan');
      await auth.signOut();
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null, {#password: 'Wrong#2026'}))
          .on(fake)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      await expectLater(auth.signIn(email: 'afiaa@uni.edu', password: 'Wrong#2026'),
          throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Incorrect email or password.')));
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null, {#password: 'Wrong#2027'}))
          .on(fake)
          .thenThrow(FirebaseAuthException(code: 'too-many-requests'));
      await expectLater(auth.signIn(email: 'afiaa@uni.edu', password: 'Wrong#2027'),
          throwsA(isA<AuthException>().having((e) => e.message, 'message', contains('Too many'))));
    });

    test('saved session is restored when the app restarts', () async {
      await register();
      auth.resetForTest(); // like restarting the app; Firebase keeps the user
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

    test('profile update keeps format checks and is saved', () async {
      final user = await register();
      await auth.updateProfile(fullName: 'Afiaa  Ahmed', program: 'BSCS / Semester 5');
      expect(auth.currentUser!.fullName, 'Afiaa Ahmed');
      expect((await store.doc('users/${user.id}').get()).data()!['fullName'], 'Afiaa Ahmed');
      await expectLater(auth.updateProfile(fullName: 'X1', program: 'BSCS / Semester 5'), throwsA(isA<AuthException>()));
    });

    test('skills, sessions and bookmarks are saved and come back after sign in', () async {
      await register();
      final d = AppData.instance;
      d.teach.add('Flutter');
      d.sessions.add(Session('Omar Khan', 'Python', 'Library', false, DateTime(2030, 1, 5, 10), 60, 1));
      d.toggleBookmark('Data Structures');
      await auth.signOut();
      expect(d.teach, isEmpty);
      await auth.signIn(email: 'afiaa@uni.edu', password: 'Secure#2026');
      expect(d.teach, ['Flutter']);
      expect(d.bookmarks, ['Data Structures']);
      expect(d.sessions.single.partner, 'Omar Khan');
      expect(d.nextSession?.skill, 'Python');
    });

    test('library: upload, file, helpful, report and delete use Firestore', () async {
      final user = await register();
      final d = AppData.instance;
      final r = Resource('u1', 'OOP Notes', 'Lecture notes / BSIT / Semester 4', 2, owner: user.id, file: 'oop.pdf');
      expect(await d.saveResource(r, Uint8List.fromList([1, 2, 3])), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(d.resources.first.title, 'OOP Notes');
      expect(await d.fileOf(r), [1, 2, 3]);
      expect(await d.fileOf(samples.first), isNull);

      d.toggleHelpful(r);
      await Future<void>.delayed(Duration.zero);
      expect(d.helpfulFor(r), [user.id]);
      expect(d.report(r, 'Wrong subject'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(d.report(r, 'Again'), isFalse);
      expect(d.reportsFor(r).single['reason'], 'Wrong subject');

      d.deleteResource(r);
      await Future<void>.delayed(Duration.zero);
      expect(d.uploads, isEmpty);
      expect(await d.fileOf(r), isNull);
      expect(d.helpfulFor(r), isEmpty);
    });
  });
}
