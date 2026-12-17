import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'services.dart';
import 'store.dart';

const ink = Color(0xFF362F24);
const yellow = Color(0xFFFFD34E);
const cream = Color(0xFFFFF9EC);
const green = Color(0xFF347C64);
const coral = Color(0xFFC65445);
const muted = Color(0xFF746959);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = ClassStore(await SharedPreferences.getInstance());
    final photos = Photos();
    final reminders = Reminders();
    runApp(SubmissionApp(store: store, photos: photos, reminders: reminders));
    // Native optional integrations are isolated from the main screen.
    try { await photos.recover(store); } catch (_) { /* no recovered photo */ }
    try { await reminders.initialize(); } catch (_) { /* retry when enabling */ }
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: SafeArea(child: Center(
      child: Padding(padding: EdgeInsets.all(24), child: Text('저장된 데이터를 열지 못했습니다. 데이터 보호를 위해 자동 초기화하지 않았습니다. 앱을 다시 실행해 주세요.')),
    )))));
  }
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: yellow, brightness: Brightness.light).copyWith(
    primary: const Color(0xFF755600), onPrimary: Colors.white, primaryContainer: yellow,
    onPrimaryContainer: ink, surface: cream, onSurface: ink, error: coral,
    secondary: green, secondaryContainer: const Color(0xFFE2F3E9));
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: ink, surfaceTintColor: Colors.transparent, centerTitle: false),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: yellow, height: 73),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: yellow, foregroundColor: ink, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), side: const BorderSide(color: Color(0xFFE1D5BF)))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE7DFD0))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFAF8500), width: 2))),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
  );
}

class SubmissionApp extends StatelessWidget {
  final ClassStore store;
  final Reminders reminders;
  final Photos photos;
  const SubmissionApp({super.key, required this.store, required this.reminders, required this.photos});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '제출 관리', debugShowCheckedModeBanner: false, theme: appTheme(),
    locale: const Locale('ko', 'KR'), supportedLocales: const [Locale('ko', 'KR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Home(store: store, reminders: reminders, photos: photos),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.color = Colors.white, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(23), border: Border.all(color: const Color(0xFFEDE3D1)), boxShadow: const [BoxShadow(color: Color(0x080B0800), offset: Offset(0, 3), blurRadius: 10)]),
    child: child,
  );
}
Widget heading(String text, {double size = 21}) => Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: ink));
Widget small(String text, {Color color = muted}) => Text(text, style: TextStyle(fontSize: 13, color: color, height: 1.45));
void toast(BuildContext context, String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
Future<bool> confirm(BuildContext context, String title, String message, {String action = '삭제'}) async => await showDialog<bool>(
  context: context, builder: (c) => AlertDialog(title: Text(title), content: Text(message), actions: [
    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
    FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
  ]),
) ?? false;

class Home extends StatefulWidget {
  final ClassStore store;
  final Reminders reminders;
  final Photos photos;
  const Home({super.key, required this.store, required this.reminders, required this.photos});
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  int tab = 0;
  String filter = '전체';
  String search = '';
  ClassStore get store => widget.store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (context, _) {
    final students = store.students;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          if (tab == 0) ...[ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset('assets/icon.png', width: 36, height: 36)), const SizedBox(width: 10)],
          heading(['제출 관리', '학생 명단', '설정'][tab], size: 24),
        ]),
        actions: [if (tab == 0) Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: small(dateLabel(DateTime.now()))))],
      ),
      body: SafeArea(top: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 850), child: Column(children: [
        if (store.saveError != null) MaterialBanner(content: Text(store.saveError!), actions: [TextButton(onPressed: store.retrySave, child: const Text('다시 저장'))]),
        Expanded(child: switch (tab) {
          0 => _dashboard(students), 1 => _roster(students), _ => _settings(),
        }),
      ])))),
      floatingActionButton: tab == 2 ? null : FloatingActionButton.extended(
        backgroundColor: yellow, foregroundColor: ink,
        onPressed: () => tab == 0 ? _addSubmission() : _addRoster(),
        icon: const Icon(Icons.add_rounded), label: Text(tab == 0 ? '제출물 추가' : '학생 등록')),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (n) => setState(() { tab = n; search = ''; }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment_rounded), label: '제출물'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: '학생'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: '설정'),
        ]),
    );
  });

  Widget _dashboard(List<Student> students) {
    final all = store.submissions;
    final items = all.where((s) {
      final complete = s.complete(students);
      return (filter == '전체' || (filter == '미완료' && !complete) ||
        (filter == '완료' && complete) || (filter == '기한 지남' && !complete && daysUntil(s.due) < 0))
        && (search.isEmpty || s.title.contains(search) || s.kind.label.contains(search));
    }).toList();
    final open = all.where((s) => !s.complete(students)).length;
    return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 105), children: [
      Panel(color: const Color(0xFFFFE38B), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            small(store.className.isEmpty ? '우리 반' : store.className, color: const Color(0xFF69531E)),
            const SizedBox(height: 5), heading('오늘도 꼼꼼하게!', size: 25),
            small(students.isEmpty ? '학생을 등록하고 제출 관리를 시작해요.' : '총 ${students.length}명의 학생을 관리 중이에요.', color: ink),
          ])),
          const Text('🐥', style: TextStyle(fontSize: 48)),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          _metric('미완료 제출물', '$open개'), const SizedBox(width: 9),
          _metric('미제출 건수', '${store.totalMissing}건'), const SizedBox(width: 9),
          _metric('전체 제출률', students.isEmpty || all.isEmpty ? '—' : '${(store.overallRate * 100).round()}%'),
        ]),
        const SizedBox(height: 12), LinearProgressIndicator(value: store.overallRate, minHeight: 9, borderRadius: BorderRadius.circular(9), color: green, backgroundColor: const Color(0xFFF4C85D)),
      ])),
      if (students.isEmpty) ...[
        const SizedBox(height: 14),
        OutlinedButton.icon(onPressed: () => setState(() { tab = 1; search = ''; }), icon: const Icon(Icons.person_add_alt_1), label: const Text('먼저 학생 명단 등록하기')),
      ],
      const SizedBox(height: 23),
      Row(children: [heading('제출물'), const SizedBox(width: 7), small('${all.length}개')]),
      const SizedBox(height: 12),
      TextField(key: const ValueKey('submission_search'), decoration: const InputDecoration(hintText: '제출물 이름 검색', prefixIcon: Icon(Icons.search)), onChanged: (s) => setState(() => search = s.trim())),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 5, children: ['전체', '미완료', '완료', '기한 지남'].map((f) => ChoiceChip(label: Text(f), selected: filter == f, selectedColor: yellow, showCheckmark: false, onSelected: (_) => setState(() => filter = f))).toList()),
      const SizedBox(height: 12),
      if (items.isEmpty) Panel(child: Column(children: [
        const Icon(Icons.inbox_outlined, color: muted, size: 40), const SizedBox(height: 10),
        heading(all.isEmpty ? '첫 제출물을 등록해 주세요' : '조건에 맞는 제출물이 없어요', size: 17),
        small(all.isEmpty ? '동의서, 과제, 가정통신문을 한 곳에서 관리할 수 있어요.' : '검색어나 필터를 바꿔 보세요.'),
      ])),
      for (final item in items) Padding(padding: const EdgeInsets.only(bottom: 11), child: InkWell(
        borderRadius: BorderRadius.circular(23),
        onTap: () => _open(item.id),
        child: Panel(child: SubmissionCard(item: item, students: students)),
      )),
    ]);
  }
  Widget _metric(String label, String value) => Expanded(child: Container(
    decoration: BoxDecoration(color: const Color(0xFFFFF9E5), borderRadius: BorderRadius.circular(15)), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 11, color: muted)), const SizedBox(height: 5), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink))]),
  ));
  Future<void> _open(int id) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => Detail(store: store, id: id, reminders: widget.reminders, photos: widget.photos)));
  }
  Future<void> _addSubmission() async {
    final value = await showSubmissionForm(context);
    if (value == null || !mounted) return;
    final item = await store.addSubmission(value.title, value.kind, value.due, value.note);
    if (mounted) { setState(() { filter = '전체'; search = ''; }); await _open(item.id); }
  }

  Widget _roster(List<Student> students) {
    final visible = students.where((s) => s.name.contains(search) || s.number.toString().contains(search)).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 105), children: [
      Panel(color: const Color(0xFFFFE38B), child: Row(children: [
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFF5D0), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.groups_rounded, size: 32)),
        const SizedBox(width: 15), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(store.className.isEmpty ? '우리 반 학생' : store.className), small('등록 학생 ${students.length}명'),
        ])),
        IconButton(tooltip: '학급 이름 설정', onPressed: _className, icon: const Icon(Icons.edit_outlined)),
      ])),
      const SizedBox(height: 15),
      TextField(key: const ValueKey('roster_search'), onChanged: (s) => setState(() => search = s.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '번호 또는 이름 검색')),
      const SizedBox(height: 15),
      if (visible.isEmpty) Panel(child: Column(children: [const Icon(Icons.person_add_alt_1, size: 38, color: muted), const SizedBox(height: 8), heading(students.isEmpty ? '학생을 등록해 보세요' : '검색 결과가 없어요', size: 17), small('한 명씩 등록하거나 학급 명단을 붙여 넣을 수 있어요.')])),
      for (final student in visible) Padding(padding: const EdgeInsets.only(bottom: 9), child: Panel(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(backgroundColor: const Color(0xFFFFEDB2), foregroundColor: ink, child: Text('${student.number}', style: const TextStyle(fontWeight: FontWeight.bold))),
        title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: small('미제출 ${store.submissions.where((s) => !s.done.contains(student.id)).length}건'),
        trailing: PopupMenuButton<String>(tooltip: '학생 관리', onSelected: (v) => v == 'edit' ? _editStudent(student) : _deleteStudent(student), itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('수정')), PopupMenuItem(value: 'delete', child: Text('삭제'))]),
        onTap: () => _studentDetail(student),
      ))),
    ]);
  }
  Future<void> _addRoster() async {
    final result = await showDialog<List<({int number, String name})>>(context: context, builder: (_) => RosterDialog(occupied: store.students.map((s) => s.number).toSet()));
    if (result == null || !mounted) return;
    try { await store.addStudents(result); if (mounted) toast(context, '${result.length}명을 등록했어요.'); }
    catch (e) { if (mounted) toast(context, e.toString()); }
  }
  Future<void> _editStudent(Student student) async {
    final result = await showDialog<List<({int number, String name})>>(context: context, builder: (_) => RosterDialog(occupied: store.students.where((s) => s.id != student.id).map((s) => s.number).toSet(), initial: '${student.number} ${student.name}', single: true));
    if (result == null || !mounted) return;
    try { await store.editStudent(student, result.single.number, result.single.name); }
    catch (e) { if (mounted) toast(context, e.toString()); }
  }
  Future<void> _deleteStudent(Student student) async {
    if (await confirm(context, '학생을 삭제할까요?', '${student.label}의 모든 제출 기록도 삭제됩니다.')) {
      await store.deleteStudent(student.id);
    }
  }
  Future<void> _studentDetail(Student s) async {
    final missing = store.submissions.where((item) => !item.done.contains(s.id)).toList();
    await showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: Text('${s.label} · 미제출 ${missing.length}건'),
      content: SizedBox(width: 450, child: missing.isEmpty ? const Text('미제출 기록이 없어요!') : SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final item in missing) ListTile(contentPadding: EdgeInsets.zero, title: Text(item.title), subtitle: small(dateLabel(item.due)), trailing: const Icon(Icons.chevron_right), onTap: () { Navigator.pop(c); _open(item.id); }),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('닫기'))],
    ));
  }
  Future<void> _className() async {
    final value = await showDialog<String>(context: context, builder: (_) => TextEntryDialog(title: '학급 이름', label: '예: 1학년 3반', initial: store.className));
    if (value != null) await store.renameClass(value);
  }
  Widget _settings() => ListView(padding: const EdgeInsets.all(18), children: [
    Panel(child: Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset('assets/icon.png', width: 65, height: 65)), const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading('제출 관리'), small('가정통신문 및 제출물 관리 · v1.0.0')])),
    ])),
    const SizedBox(height: 14),
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      heading('학급 설정', size: 18), ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.school_outlined), title: const Text('학급 이름'), subtitle: small(store.className.isEmpty ? '설정되지 않음' : store.className), trailing: const Icon(Icons.chevron_right), onTap: _className),
      const Divider(), heading('알림', size: 18),
      small('각 제출물에서 마감 알림을 켤 수 있습니다. 당일 오전 8시를 기준으로 예약되며 기기 설정에 따라 늦어질 수 있어요.'),
    ])),
    const SizedBox(height: 14),
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      heading('개인정보와 데이터', size: 18), const SizedBox(height: 8),
      small('학생 명단과 제출 기록은 기기 내부에 저장됩니다. 별도 서버나 계정은 사용하지 않습니다. 촬영 사진은 앱 전용 저장소에 보관합니다. 앱 삭제나 기기 변경 시 데이터가 사라질 수 있습니다. iOS 시스템 백업 설정에 따라 기기 백업에 포함될 수 있습니다.'),
      const SizedBox(height: 10),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.delete_forever_outlined, color: coral), title: const Text('모든 데이터 삭제', style: TextStyle(color: coral)), trailing: const Icon(Icons.chevron_right), onTap: _reset),
    ])),
  ]);
  Future<void> _reset() async {
    if (!await confirm(context, '모든 기록을 삭제할까요?', '학생, 제출물, 첨부 사진, 예약 알림까지 모두 삭제하며 복구할 수 없습니다.', action: '전체 삭제')) return;
    try {
      await widget.reminders.cancelAll();
      await widget.photos.clear();
      await store.reset();
      if (mounted) toast(context, store.saveError ?? '모든 데이터를 삭제했어요.');
    } catch (_) { if (mounted) toast(context, '전체 삭제가 완료되지 않았습니다. 다시 시도해 주세요.'); }
  }
}

class SubmissionCard extends StatelessWidget {
  final Submission item;
  final List<Student> students;
  const SubmissionCard({super.key, required this.item, required this.students});
  @override
  Widget build(BuildContext context) {
    final complete = item.complete(students);
    final days = daysUntil(item.due);
    final state = complete ? '완료' : days < 0 ? '${-days}일 지남' : days == 0 ? '오늘 마감' : 'D-$days';
    final color = complete ? green : days <= 0 ? coral : const Color(0xFF956B00);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFFF2C9), borderRadius: BorderRadius.circular(13)), child: Icon(kindIcon(item.kind), size: 23, color: ink)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [small(item.kind.label), Text(item.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis)])),
        Container(decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(11)), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), child: Text(state, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))),
      ]),
      const SizedBox(height: 12),
      Row(children: [small('마감 ${dateLabel(item.due)}'), if (item.reminder) ...[const SizedBox(width: 5), const Icon(Icons.notifications_active_outlined, size: 15, color: muted)], const Spacer(), Text(students.isEmpty ? '학생 미등록' : '미제출 ${item.missing(students).length}명', style: TextStyle(fontWeight: FontWeight.bold, color: complete ? green : coral))]),
      const SizedBox(height: 9),
      LinearProgressIndicator(value: item.rate(students), minHeight: 9, borderRadius: BorderRadius.circular(9), backgroundColor: const Color(0xFFF0ECE4), color: complete ? green : const Color(0xFFE6B92D)),
      const SizedBox(height: 6),
      Row(children: [small('제출 ${item.count(students)} / ${students.length}명'), const Spacer(), small(students.isEmpty ? '—' : '${(item.rate(students) * 100).round()}%')]),
    ]);
  }
}
IconData kindIcon(SubmissionKind kind) => switch (kind) {
  SubmissionKind.notice => Icons.markunread_mailbox_outlined,
  SubmissionKind.consent => Icons.fact_check_outlined,
  SubmissionKind.homework => Icons.edit_note_rounded,
  SubmissionKind.other => Icons.folder_outlined,
};

class Detail extends StatefulWidget {
  final ClassStore store;
  final int id;
  final Reminders reminders;
  final Photos photos;
  const Detail({super.key, required this.store, required this.id, required this.reminders, required this.photos});
  @override
  State<Detail> createState() => _DetailState();
}
class _DetailState extends State<Detail> {
  String filter = '전체';
  String search = '';
  bool busy = false;
  ClassStore get store => widget.store;
  Future<void> _action(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try { await action(); } catch (e) {
      if (mounted) toast(context, e is StateError ? e.message : '처리하지 못했습니다. 권한이나 기기 설정을 확인해 주세요.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (context, _) {
    final item = store.byId(widget.id);
    if (item == null) return Scaffold(appBar: AppBar(title: const Text('제출물')), body: const Center(child: Text('제출물이 삭제되었습니다.')));
    final students = store.students;
    final visible = students.where((s) => (filter == '전체' || (filter == '제출' && item.done.contains(s.id)) || (filter == '미제출' && !item.done.contains(s.id))) && (s.name.contains(search) || s.number.toString().contains(search))).toList();
    return Scaffold(appBar: AppBar(title: heading('제출 확인', size: 22), actions: [
      IconButton(tooltip: '제출물 수정', onPressed: busy ? null : () => _edit(item), icon: const Icon(Icons.edit_outlined)),
      IconButton(tooltip: '제출물 삭제', onPressed: busy ? null : () => _delete(item), icon: const Icon(Icons.delete_outline)),
    ]),
      body: SafeArea(top: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 850), child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 26), children: [
          if (store.saveError != null) MaterialBanner(content: Text(store.saveError!), actions: [TextButton(onPressed: store.retrySave, child: const Text('다시 저장'))]),
          Panel(color: const Color(0xFFFFE9A8), child: SubmissionCard(item: item, students: students)),
          const SizedBox(height: 12),
          Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (item.note.isNotEmpty) ...[heading('메모', size: 16), const SizedBox(height: 6), Text(item.note), const Divider()],
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('마감 알림'), subtitle: small('마감일 오전 8시 전후'), value: item.reminder, onChanged: busy ? null : (v) => _action(() async {
              if (v) {
                final ok = await widget.reminders.enable(item);
                if (!ok) { if (context.mounted) toast(context, '알림 권한을 허용해 주세요.'); return; }
              } else { await widget.reminders.cancel(item.id); }
              final latest = store.byId(item.id);
              if (latest != null) await store.updateSubmission(latest.copyWith(reminder: v));
            })),
            const Divider(),
            Row(children: [Expanded(child: heading('가정통신문 사진', size: 16)), IconButton(tooltip: '카메라 촬영', onPressed: busy ? null : () => _action(() => widget.photos.capture(store, item.id)), icon: const Icon(Icons.photo_camera_outlined)), if (item.photo != null) IconButton(tooltip: '사진 삭제', onPressed: busy ? null : () => _action(() async {
              if (!await confirm(context, '사진을 삭제할까요?', '앱에 저장된 첨부 사진이 삭제됩니다.')) return;
              await widget.photos.delete(item.photo);
              final latest = store.byId(item.id);
              if (latest != null) await store.updateSubmission(latest.copyWith(clearPhoto: true));
            }), icon: const Icon(Icons.delete_outline))]),
            if (item.photo != null) FutureBuilder<File>(key: ValueKey(item.photo), future: widget.photos.file(item.photo!), builder: (_, snapshot) {
              if (!snapshot.hasData) return small('사진을 불러오는 중');
              return ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.file(snapshot.data!, height: 170, width: double.infinity, fit: BoxFit.contain, errorBuilder: (_, __, ___) => small('사진 파일을 찾을 수 없습니다.')));
            }) else small('안내문 원본을 촬영해 보관할 수 있어요.'),
          ])),
          const SizedBox(height: 18), Row(children: [heading('학생별 제출 확인'), const Spacer(), small('${students.length}명')]),
          const SizedBox(height: 10),
          TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '번호 또는 이름 검색'), onChanged: (v) => setState(() => search = v.trim())),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: ['전체', '미제출', '제출'].map((f) => ChoiceChip(selectedColor: yellow, showCheckmark: false, label: Text(f), selected: f == filter, onSelected: (_) => setState(() => filter = f))).toList()),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: students.isEmpty || busy ? null : () => _bulk(item, true), icon: const Icon(Icons.done_all), label: const Text('전체 제출')),
            OutlinedButton.icon(onPressed: students.isEmpty || busy ? null : () => _bulk(item, false), icon: const Icon(Icons.remove_done), label: const Text('전체 해제')),
          ]),
          const SizedBox(height: 10),
          if (visible.isEmpty) Panel(child: Text(students.isEmpty ? '학생 탭에서 명단을 먼저 등록해 주세요.' : '해당하는 학생이 없어요.')),
          for (final s in visible) Padding(padding: const EdgeInsets.only(bottom: 7), child: Panel(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), color: item.done.contains(s.id) ? const Color(0xFFF2FAF5) : Colors.white, child: Row(children: [
            Expanded(child: CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              value: item.done.contains(s.id), onChanged: busy ? null : (v) { if (v != null) store.setDone(item.id, s.id, v); },
              title: Text(s.label, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: small(item.done.contains(s.id) ? '제출 완료' : '미제출', color: item.done.contains(s.id) ? green : coral),
              activeColor: green,
            )),
            if (!item.done.contains(s.id)) IconButton(tooltip: '개별 안내 메시지', icon: const Icon(Icons.chat_bubble_outline, color: muted), onPressed: () => _message(item, individual: s)),
          ]))),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: item.missing(students).isEmpty ? null : () => _message(item), icon: const Icon(Icons.copy_rounded), label: Text('미제출 안내 메시지 · ${item.missing(students).length}명')),
        ],
      )))),
    );
  });
  Future<void> _bulk(Submission item, bool done) async {
    final ok = await confirm(context, done ? '전체 제출로 변경할까요?' : '전체 제출을 해제할까요?', '현재 검색 및 필터와 관계없이 모든 학생에게 적용됩니다.', action: done ? '전체 제출' : '전체 해제');
    if (ok) await store.setAll(item.id, done);
  }
  Future<void> _message(Submission item, {Student? individual}) async {
    final message = item.message(store.students, store.className, individual: individual);
    await showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: Text(individual == null ? '미제출 안내 메시지' : '개별 안내 메시지'),
      content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        SelectableText(message), const SizedBox(height: 12),
        small(individual == null ? '학생 이름이 포함되어 있습니다. 학급 전체 채팅방 등 공개된 곳에 보내지 않도록 주의하세요.' : '학생 또는 보호자에게 개별적으로 전달해 주세요.'),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('닫기')),
        FilledButton.icon(onPressed: () async {
          await Clipboard.setData(ClipboardData(text: message));
          if (c.mounted) Navigator.pop(c);
          if (mounted) toast(context, '메시지를 복사했어요.');
        }, icon: const Icon(Icons.copy), label: const Text('복사'))],
    ));
  }
  Future<void> _edit(Submission original) async {
    final value = await showSubmissionForm(context, original);
    if (value == null || !mounted) return;
    await _action(() async {
      final latest = store.byId(original.id);
      if (latest == null) return;
      var item = latest.copyWith(title: value.title, kind: value.kind, due: value.due, note: value.note);
      if (latest.reminder && dayOnly(latest.due) != dayOnly(value.due)) {
        await widget.reminders.cancel(item.id);
        item = item.copyWith(reminder: false);
        try { if (await widget.reminders.enable(item)) item = item.copyWith(reminder: true); }
        catch (_) { if (mounted) toast(context, '변경된 마감일의 알림을 예약하지 못했습니다.'); }
      }
      await store.updateSubmission(item);
    });
  }
  Future<void> _delete(Submission item) async {
    if (!await confirm(context, '제출물을 삭제할까요?', '제출 여부와 사진, 예약 알림도 함께 삭제됩니다.')) return;
    await _action(() async {
      if (item.reminder) await widget.reminders.cancel(item.id);
      await widget.photos.delete(item.photo);
      await store.deleteSubmission(item.id);
      if (mounted) Navigator.pop(context);
    });
  }
}

typedef SubmissionFormValue = ({String title, SubmissionKind kind, DateTime due, String note});
Future<SubmissionFormValue?> showSubmissionForm(BuildContext context, [Submission? item]) =>
  showDialog<SubmissionFormValue>(context: context, builder: (_) => SubmissionForm(item: item));

class SubmissionForm extends StatefulWidget {
  final Submission? item;
  const SubmissionForm({super.key, this.item});
  @override
  State<SubmissionForm> createState() => _SubmissionFormState();
}
class _SubmissionFormState extends State<SubmissionForm> {
  final key = GlobalKey<FormState>();
  late final TextEditingController title = TextEditingController(text: widget.item?.title ?? '');
  late final TextEditingController note = TextEditingController(text: widget.item?.note ?? '');
  late SubmissionKind kind = widget.item?.kind ?? SubmissionKind.notice;
  late DateTime due = widget.item?.due ?? dayOnly(DateTime.now().add(const Duration(days: 7)));
  @override
  void dispose() { title.dispose(); note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? '새 제출물' : '제출물 수정'),
    content: SizedBox(width: 460, child: SingleChildScrollView(child: Form(key: key, child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: title, autofocus: true, maxLength: 100, decoration: const InputDecoration(labelText: '제출물 이름', hintText: '예: 체험학습 동의서'), validator: (v) => v == null || v.trim().isEmpty ? '이름을 입력하세요.' : null),
      const SizedBox(height: 12),
      DropdownButtonFormField<SubmissionKind>(initialValue: kind, decoration: const InputDecoration(labelText: '종류'), items: SubmissionKind.values.map((k) => DropdownMenuItem(value: k, child: Text(k.label))).toList(), onChanged: (v) { if (v != null) setState(() => kind = v); }),
      const SizedBox(height: 12),
      OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 54)), onPressed: () async {
        final chosen = await showDatePicker(context: context, initialDate: due, firstDate: DateTime(2000), lastDate: DateTime(2100));
        if (chosen != null && mounted) setState(() => due = chosen);
      }, icon: const Icon(Icons.calendar_month_outlined), label: Text('마감일  ${dateLabel(due)}')),
      const SizedBox(height: 12),
      TextFormField(controller: note, minLines: 2, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(labelText: '메모 (선택)', hintText: '제출 방법 등')),
    ])))),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
      FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(context, (title: title.text.trim(), kind: kind, due: due, note: note.text.trim())); }, child: const Text('저장'))],
  );
}

class RosterDialog extends StatefulWidget {
  final Set<int> occupied;
  final String initial;
  final bool single;
  const RosterDialog({super.key, required this.occupied, this.initial = '', this.single = false});
  @override
  State<RosterDialog> createState() => _RosterDialogState();
}
class _RosterDialogState extends State<RosterDialog> {
  late final TextEditingController controller = TextEditingController(text: widget.initial);
  String? error;
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: Text(widget.single ? '학생 수정' : '학생 등록'),
    content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      small(widget.single ? '번호와 이름을 입력하세요.' : '명단을 한 줄에 한 명씩 붙여 넣으세요. 번호 없이 이름만 입력하면 빈 번호부터 자동 배정됩니다.'),
      const SizedBox(height: 12),
      TextField(controller: controller, autofocus: true, minLines: widget.single ? 1 : 5, maxLines: widget.single ? 1 : 9, decoration: InputDecoration(hintText: widget.single ? '1 김민지' : '1 김민지\n2 이서준\n3 박하늘', errorText: error)),
    ]))),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')), FilledButton(onPressed: () {
      try {
        final result = parseRoster(controller.text, widget.occupied);
        if (result.isEmpty || (widget.single && result.length != 1)) throw const FormatException('학생 정보를 확인해 주세요.');
        Navigator.pop(context, result);
      } on FormatException catch (e) { setState(() => error = e.message); }
    }, child: Text(widget.single ? '저장' : '등록'))],
  );
}

class TextEntryDialog extends StatefulWidget {
  final String title;
  final String label;
  final String initial;
  const TextEntryDialog({super.key, required this.title, required this.label, required this.initial});
  @override
  State<TextEntryDialog> createState() => _TextEntryDialogState();
}
class _TextEntryDialogState extends State<TextEntryDialog> {
  late final controller = TextEditingController(text: widget.initial);
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: Text(widget.title),
    content: TextField(controller: controller, autofocus: true, maxLength: 40, decoration: InputDecoration(labelText: widget.label)),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')), FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('저장'))],
  );
}
