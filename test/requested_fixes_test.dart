import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/main.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

void main() {
  test('long invalid names return promptly, familiar names stay valid', () {
    final sw = Stopwatch()..start();
    expect(Validators.fullName('${List.filled(48, 'A').join()}12'), isNotNull);
    expect(sw.elapsedMilliseconds, lessThan(1000));
    for (final name in ['Huda Tariq', 'M. Ali', "Anne-Marie O'Neil"]) {
      expect(Validators.fullName(name), isNull);
    }
  });

  test('paper metadata, paired program/semester filters and search', () {
    expect(academicPapers.length, 10);
    expect(academicPapers.every((r) => r.hasFile && r.type == 1), isTrue);
    final paper = academicPapers.firstWhere((r) =>
        r.title == 'Probability and Statistics');
    expect(const ResourceFilter(program: 'BSIT', semester: 'Semester 7')
        .matches(paper, 'statistics'), isTrue);
    expect(const ResourceFilter(program: 'BSCS', semester: 'Semester 7')
        .matches(paper, 'statistics'), isFalse);
    expect(const ResourceFilter(type: 2).matches(paper, ''), isFalse);
    expect(const ResourceFilter().matches(paper, 'not here'), isFalse);
  });

  test('bio, real students, requests and feedback are persisted', () async {
    final store = FakeFirebaseFirestore();
    testDb = store;
    testAuth = MockFirebaseAuth();
    final auth = AuthService.instance;
    final d = AppData.instance;
    auth.resetForTest();
    d.clear();

    Future<void> sync() => Future<void>.delayed(const Duration(milliseconds: 10));
    final first = await auth.signUp(fullName: 'First Student',
        email: 'first@uni.edu', regNo: '1234567',
        program: 'BSIT / Semester 3', password: 'Secure#2026');
    await auth.updateProfile(fullName: first.fullName,
        program: first.program, bio: 'I teach Flutter.');
    expect((await store.doc('users/${first.id}').get()).data()?['bio'],
        'I teach Flutter.');
    expect(d.points, 0);
    expect(d.ratingFor(first.id), 'Not rated yet');
    await auth.signOut();

    final second = await auth.signUp(fullName: 'Second Student',
        email: 'second@uni.edu', regNo: '1234568',
        program: 'BSIT / Semester 3', password: 'Secure#2026');
    await sync();
    final peer = d.peers.singleWhere((p) => p.id == first.id);
    expect(peer.bio, 'I teach Flutter.');
    await d.connect(peer);
    await sync();
    final outgoing = d.connectionWith(first.id)!;
    expect(outgoing.status, 'pending');
    await expectLater(d.respond(outgoing, true), throwsStateError);
    await d.requestSession(peer, 'Flutter', 'Library', false,
        DateTime.now().add(const Duration(days: 1)), 60);
    await sync();
    final sent = d.sharedSessions.single;
    await expectLater(d.changeSession(sent, 1), throwsStateError);
    await auth.signOut();

    await auth.signIn(email: 'first@uni.edu', password: 'Secure#2026');
    await sync();
    expect(auth.currentUser!.bio, 'I teach Flutter.');
    final incoming = d.connectionWith(second.id)!;
    expect(incoming.recipient, first.id);
    await d.respond(incoming, true);
    final session = d.sharedSessions.single;
    expect(session.partner, second.fullName);
    await d.changeSession(session, 1);
    await sync();
    await d.changeSession(d.sharedSessions.single, 2);
    await sync();
    final completed = d.sharedSessions.single;
    expect(d.points, 50);
    await expectLater(d.reviewSession(completed, 0, ''), throwsStateError);
    await d.reviewSession(completed, 5, 'Very helpful');
    await sync();
    expect(d.ratingFor(second.id), '5.0 / 5');
    final saved = (await store.doc('sessions/${completed.id}').get()).data()!;
    expect(saved['reviews'][first.id]['comment'], 'Very helpful');
    await expectLater(d.reviewSession(completed, 4, 'Again'), throwsStateError);
    await auth.signOut();
  });
}
