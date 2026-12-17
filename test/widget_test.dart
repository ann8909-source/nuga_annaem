import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nuga_annaem/main.dart';
import 'package:nuga_annaem/store.dart';
import 'package:nuga_annaem/models.dart';
import 'package:nuga_annaem/services.dart';

void main() {
  testWidgets('dashboard and detail reflect the local roster', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ClassStore(await SharedPreferences.getInstance());
    await store.addStudents(parseRoster('1 김민지\n2 이서준', {}));
    await store.addSubmission('체험학습 동의서', SubmissionKind.consent, DateTime(2027, 3, 10), '');
    await tester.pumpWidget(SubmissionApp(store: store, photos: Photos(), reminders: Reminders()));
    await tester.pumpAndSettle();
    final title = find.text('체험학습 동의서');
    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('제출 확인'), findsOneWidget);
    expect(find.text('미제출 2명'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
