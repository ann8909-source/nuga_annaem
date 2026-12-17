import 'package:flutter/foundation.dart';

DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
String dateLabel(DateTime date) => '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
String shortDate(DateTime date) => '${date.month}/${date.day}';
int daysUntil(DateTime date, {DateTime? now}) {
  final a = now ?? DateTime.now();
  return DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

@immutable
class Student {
  final int id;
  final int number;
  final String name;
  const Student({required this.id, required this.number, required this.name});
  String get label => '$number번 $name';
  Map<String, dynamic> toJson() => {'id': id, 'number': number, 'name': name};
  factory Student.fromJson(Map<String, dynamic> json) => Student(
    id: json['id'] as int, number: json['number'] as int, name: json['name'] as String);
}

enum SubmissionKind {
  notice('가정통신문'), consent('동의서'), homework('과제'), other('기타 제출물');
  final String label;
  const SubmissionKind(this.label);
}

@immutable
class Submission {
  final int id;
  final String title;
  final SubmissionKind kind;
  final DateTime due;
  final String note;
  final Set<int> done;
  final bool reminder;
  final String? photo;
  Submission({required this.id, required this.title, required this.kind,
    required this.due, this.note = '', Set<int> done = const {}, this.reminder = false, this.photo})
    : done = Set.unmodifiable(done);

  Submission copyWith({String? title, SubmissionKind? kind, DateTime? due,
    String? note, Set<int>? done, bool? reminder, String? photo, bool clearPhoto = false}) => Submission(
    id: id, title: title ?? this.title, kind: kind ?? this.kind,
    due: due ?? this.due, note: note ?? this.note, done: done ?? this.done,
    reminder: reminder ?? this.reminder, photo: clearPhoto ? null : photo ?? this.photo,
  );
  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'kind': kind.name, 'due': dateLabel(due).replaceAll('.', '-'),
    'note': note, 'done': done.toList(), 'reminder': reminder, 'photo': photo,
  };
  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
    id: json['id'] as int, title: json['title'] as String,
    kind: SubmissionKind.values.byName(json['kind'] as String),
    due: DateTime.parse(json['due'] as String), note: json['note'] as String? ?? '',
    done: Set<int>.from(json['done'] as List? ?? const []), reminder: json['reminder'] as bool? ?? false,
    photo: json['photo'] as String?,
  );
  int count(List<Student> students) => students.where((s) => done.contains(s.id)).length;
  List<Student> missing(List<Student> students) => students.where((s) => !done.contains(s.id)).toList();
  double rate(List<Student> students) => students.isEmpty ? 0 : count(students) / students.length;
  bool complete(List<Student> students) => students.isNotEmpty && count(students) == students.length;
  String message(List<Student> students, String className, {Student? individual}) {
    final pending = missing(students);
    if (individual != null) {
      if (!pending.any((s) => s.id == individual.id)) return '${individual.name} 학생은 이미 제출했습니다.';
      return '${individual.name} 학생, 안녕하세요.\n‘$title’ 제출 여부를 확인해 주세요.\n제출 기한: ${dateLabel(due)}\n아직 제출하지 않았다면 기한 내 제출 부탁드립니다. 감사합니다.';
    }
    if (pending.isEmpty) return students.isEmpty ? '등록된 학생이 없습니다.' : '모든 학생이 제출했습니다!';
    return '${className.isEmpty ? '' : '$className '}‘$title’ 제출 안내\n제출 기한: ${dateLabel(due)}\n미제출: ${pending.length}명\n${pending.map((s) => s.label).join(', ')}\n아직 제출하지 않은 학생은 확인 후 제출 부탁드립니다. 감사합니다.';
  }
}

/// Accepts "1 김민지", "1,김민지", TSV, or name-only lines.
List<({int number, String name})> parseRoster(String input, Set<int> occupied) {
  final used = {...occupied};
  final output = <({int number, String name})>[];
  for (final line in input.split(RegExp(r'\r?\n'))) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    final match = RegExp(r'^(\d+)\s*(?:번\s*|[,\t]\s*|\s+)(.+)$').firstMatch(trimmed);
    int number;
    String name;
    if (match != null) {
      number = int.parse(match.group(1)!);
      name = match.group(2)!.trim();
    } else {
      if (RegExp(r'^\d').hasMatch(trimmed)) throw FormatException('번호와 이름을 확인해 주세요: $trimmed');
      number = 1;
      while (used.contains(number)) { number++; }
      name = trimmed;
    }
    if (number < 1 || number > 999 || name.isEmpty || name.length > 60) {
      throw FormatException('잘못된 번호 또는 이름: $trimmed');
    }
    if (!used.add(number)) throw FormatException('$number번이 이미 등록되어 있습니다.');
    output.add((number: number, name: name));
  }
  return output;
}
