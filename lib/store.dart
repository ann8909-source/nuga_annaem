import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class ClassStore extends ChangeNotifier {
  static const storageKey = 'submission_data_v1';
  final SharedPreferences prefs;
  String className = '';
  List<Student> _students = [];
  List<Submission> _submissions = [];
  int _nextId = 1;
  String? saveError;
  Future<void> _queue = Future.value();
  ClassStore(this.prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    className = data['className'] as String? ?? '';
    _students = (data['students'] as List? ?? []).map((x) => Student.fromJson(Map<String, dynamic>.from(x as Map))).toList();
    _submissions = (data['submissions'] as List? ?? []).map((x) => Submission.fromJson(Map<String, dynamic>.from(x as Map))).toList();
    _nextId = data['nextId'] as int? ?? 1;
    for (final id in [..._students.map((s) => s.id), ..._submissions.map((s) => s.id)]) {
      if (id >= _nextId) _nextId = id + 1;
    }
  }
  List<Student> get students => List.unmodifiable([..._students]..sort((a,b) => a.number.compareTo(b.number)));
  List<Submission> get submissions => List.unmodifiable([..._submissions]..sort((a,b) {
    final dueOrder = a.due.compareTo(b.due);
    return dueOrder == 0 ? b.id.compareTo(a.id) : dueOrder;
  }));
  Submission? byId(int id) {
    for (final s in _submissions) { if (s.id == id) return s; }
    return null;
  }
  int get totalMissing => submissions.fold(0, (n, s) => n + s.missing(students).length);
  double get overallRate => students.isEmpty || submissions.isEmpty ? 0 : 1 - totalMissing / (students.length * submissions.length);
  String _encoded() => jsonEncode({'className': className, 'nextId': _nextId,
    'students': _students.map((s) => s.toJson()).toList(),
    'submissions': _submissions.map((s) => s.toJson()).toList()});
  Future<void> _save() {
    final snapshot = _encoded();
    notifyListeners();
    _queue = _queue.then((_) async {
      try {
        final ok = await prefs.setString(storageKey, snapshot);
        if (!ok) throw StateError('저장 실패');
        if (saveError != null) { saveError = null; notifyListeners(); }
      } catch (_) {
        saveError = '기기에 저장하지 못했습니다. 앱을 종료하기 전에 다시 저장해 주세요.';
        notifyListeners();
      }
    });
    return _queue;
  }
  Future<void> retrySave() => _save();
  Future<void> renameClass(String value) {
    className = value.trim();
    return _save();
  }
  Future<void> addStudents(List<({int number, String name})> entries) {
    final used = _students.map((s) => s.number).toSet();
    for (final item in entries) {
      if (item.number < 1 || item.number > 999 || item.name.trim().isEmpty || item.name.length > 60 || !used.add(item.number)) {
        throw const FormatException('학생의 번호와 이름 또는 중복 번호를 확인해 주세요.');
      }
    }
    for (final item in entries) {
      _students.add(Student(id: _nextId++, number: item.number, name: item.name.trim()));
    }
    return _save();
  }
  Future<void> editStudent(Student student, int number, String name) {
    if (number < 1 || number > 999 || name.trim().isEmpty || name.length > 60 || _students.any((s) => s.id != student.id && s.number == number)) {
      throw const FormatException('학생의 번호와 이름 또는 중복 번호를 확인해 주세요.');
    }
    _students = _students.map((s) => s.id == student.id ? Student(id: s.id, number: number, name: name.trim()) : s).toList();
    return _save();
  }
  Future<void> deleteStudent(int id) {
    _students.removeWhere((s) => s.id == id);
    _submissions = _submissions.map((s) => s.copyWith(done: {...s.done}..remove(id))).toList();
    return _save();
  }
  Future<Submission> addSubmission(String title, SubmissionKind kind, DateTime due, String note) async {
    final item = Submission(id: _nextId++, title: title.trim(), kind: kind, due: dayOnly(due), note: note.trim());
    _submissions.add(item);
    await _save();
    return item;
  }
  Future<void> updateSubmission(Submission item) {
    _submissions = _submissions.map((s) => s.id == item.id ? item : s).toList();
    return _save();
  }
  Future<void> setDone(int id, int studentId, bool value) async {
    final item = byId(id);
    if (item == null || !_students.any((s) => s.id == studentId)) return;
    final done = {...item.done};
    if (value) { done.add(studentId); } else { done.remove(studentId); }
    await updateSubmission(item.copyWith(done: done));
  }
  Future<void> setAll(int id, bool value) async {
    final item = byId(id);
    if (item == null) return;
    await updateSubmission(item.copyWith(done: value ? _students.map((s) => s.id).toSet() : {}));
  }
  Future<void> deleteSubmission(int id) {
    _submissions.removeWhere((s) => s.id == id);
    return _save();
  }
  Future<void> reset() {
    _students = []; _submissions = []; className = '';
    // Keep IDs monotonic so a stale notification/photo cannot target a new item.
    return _save();
  }
}
