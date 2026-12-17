import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nuga_annaem/models.dart';
import 'package:nuga_annaem/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('roster parser supports copied table and names; rejects duplicates', () {
    final parsed = parseRoster('1 김민지\n3\t박하늘\n이서준\n5,김기쁨', {});
    expect(parsed.map((s) => s.number), [1,3,2,5]);
    expect(() => parseRoster('1 가\n1 나', {}), throwsFormatException);
    expect(() => parseRoster('2 나', {2}), throwsFormatException);
  });
  test('student check, counts, persistence, editing and deletion', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = ClassStore(prefs);
    await store.renameClass('1학년 3반');
    await store.addStudents(parseRoster('1 김민지\n2 이서준', {}));
    final item = await store.addSubmission('현장체험학습 동의서', SubmissionKind.consent, DateTime(2027, 3, 19), '메모');
    await store.setDone(item.id, store.students.first.id, true);
    final task = store.byId(item.id)!;
    expect(task.count(store.students), 1);
    expect(task.missing(store.students).single.name, '이서준');
    expect(task.rate(store.students), .5);
    expect(store.totalMissing, 1);
    expect(task.message(store.students, store.className), contains('2번 이서준'));
    expect(task.message(store.students, store.className), isNot(contains('김민지')));
    final reopened = ClassStore(prefs);
    expect(reopened.className, '1학년 3반');
    expect(reopened.byId(item.id)!.done, task.done);
    await reopened.editStudent(reopened.students.first, 4, '김새이름');
    expect(reopened.byId(item.id)!.count(reopened.students), 1);
    await reopened.setAll(item.id, true);
    expect(reopened.byId(item.id)!.complete(reopened.students), isTrue);
    await reopened.deleteStudent(reopened.students.first.id);
    expect(reopened.byId(item.id)!.done.length, 1);
    await reopened.setAll(item.id, false);
    expect(reopened.totalMissing, 1);
    await reopened.deleteSubmission(item.id);
    expect(reopened.submissions, isEmpty);
    await reopened.reset();
    expect(ClassStore(prefs).students, isEmpty);
  });
  test('no registered students is not a completed submission', () {
    final item = Submission(id: 1, title: '안내', kind: SubmissionKind.notice, due: DateTime(2027, 1, 1));
    expect(item.complete([]), false);
    expect(item.rate([]), 0);
  });
  test('day count uses calendar not time-of-day', () {
    expect(daysUntil(DateTime(2027, 3, 2), now: DateTime(2027, 3, 1, 23, 59)), 1);
    expect(daysUntil(DateTime(2027, 3, 1), now: DateTime(2027, 3, 1, 23, 59)), 0);
  });
}
