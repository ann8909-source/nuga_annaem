import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';
import 'store.dart';

class Reminders {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> initialize() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone));
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
    _ready = true;
  }
  Future<bool> enable(Submission item) async {
    await initialize();
    final date = tz.TZDateTime(tz.local, item.due.year, item.due.month, item.due.day, 8);
    if (!date.isAfter(tz.TZDateTime.now(tz.local))) {
      throw StateError('마감일 오전 8시가 이미 지났습니다. 마감일을 변경해 주세요.');
    }
    final pending = await _plugin.pendingNotificationRequests();
    if (pending.length >= 60 && !pending.any((n) => n.id == item.id)) {
      throw StateError('최대 60개의 알림을 예약할 수 있습니다.');
    }
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final granted = Platform.isAndroid ? await android?.requestNotificationsPermission() : await ios?.requestPermissions(alert: true, sound: true);
    if (granted != true) return false;
    await _plugin.zonedSchedule(item.id, '오늘은 제출물 마감일이에요!', '제출 관리 앱에서 제출 현황을 확인해 주세요.',
      date, const NotificationDetails(
        android: AndroidNotificationDetails('submission_deadline', '제출물 마감 알림', channelDescription: '마감 당일 제출 현황 확인 알림', importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
    return true;
  }
  Future<void> cancel(int id) async { await initialize(); await _plugin.cancel(id); }
  Future<void> cancelAll() async { await initialize(); await _plugin.cancelAll(); }
}

class Photos {
  final ImagePicker _picker = ImagePicker();
  static const _pendingKey = 'pending_camera_submission_id';
  Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/submission_photos');
    await dir.create(recursive: true);
    return dir;
  }
  Future<File> file(String name) async {
    if (!RegExp(r'^photo_\d+_\d+\.jpg$').hasMatch(name)) throw const FormatException('잘못된 사진 경로');
    return File('${(await _dir()).path}/$name');
  }
  Future<void> delete(String? name) async {
    if (name == null) return;
    final f = await file(name);
    if (await f.exists()) await f.delete();
  }
  Future<void> _save(ClassStore store, int id, XFile source) async {
    final item = store.byId(id);
    if (item == null) return;
    final name = 'photo_${id}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await source.saveTo((await file(name)).path);
    await store.updateSubmission(item.copyWith(photo: name));
    if (store.saveError == null) await delete(item.photo);
  }
  Future<void> capture(ClassStore store, int id) async {
    await store.prefs.setInt(_pendingKey, id);
    try {
      final image = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1800, imageQuality: 85, requestFullMetadata: false);
      if (image != null) await _save(store, id, image);
    } finally {
      await store.prefs.remove(_pendingKey);
    }
  }
  Future<void> recover(ClassStore store) async {
    if (!Platform.isAndroid) return;
    final id = store.prefs.getInt(_pendingKey);
    try {
      final result = await _picker.retrieveLostData();
      if (id != null && result.files != null && result.files!.isNotEmpty) {
        await _save(store, id, result.files!.first);
      }
    } finally { await store.prefs.remove(_pendingKey); }
  }
  Future<void> clear() async {
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
