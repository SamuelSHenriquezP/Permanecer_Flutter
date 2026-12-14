import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

tz.TZDateTime nextReminder(
  tz.Location location,
  int hour,
  int minute, {
  DateTime? now,
}) {
  final current = tz.TZDateTime.from(now ?? DateTime.now(), location);
  var next = tz.TZDateTime(
    location,
    current.year,
    current.month,
    current.day,
    hour,
    minute,
  );
  if (!next.isAfter(current)) {
    next = tz.TZDateTime(
      location,
      current.year,
      current.month,
      current.day + 1,
      hour,
      minute,
    );
  }
  return next;
}

class ReminderService {
  final plugin = FlutterLocalNotificationsPlugin();
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool _ready = false;
  String? launchNodeId;
  ValueChanged<String>? onOpen;
  Future<void> _syncQueue = Future.value();

  Future<void> initialize() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = response.payload;
        if (id != null) onOpen?.call(id);
      },
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      launchNodeId = launch?.notificationResponse?.payload;
    }
    _ready = true;
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;
    await initialize();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<void> sync(List<WisdomNode> nodes) async {
    final snapshot = nodes.map((n) => WisdomNode.fromJson(n.toJson())).toList();
    final task = _syncQueue.then((_) => _sync(snapshot));
    _syncQueue = task.catchError((_) {});
    await task;
  }

  Future<void> _sync(List<WisdomNode> nodes) async {
    if (!supported) return;
    await initialize();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    // Assign ids in a stable order, including paused nodes, and remove stale alarms.
    final sorted = [...nodes]..sort((a, b) => a.id.compareTo(b.id));
    await plugin.cancelAllPendingNotifications();
    var id = 0;
    for (final node in sorted) {
      id++;
      final reminder = node.reminder;
      if (reminder == null || !reminder.enabled) continue;
      await plugin.zonedSchedule(
        id: id,
        title: 'Permanecer · ${node.kindLabel}',
        body: reminder.text,
        payload: node.id,
        scheduledDate: nextReminder(tz.local, reminder.hour, reminder.minute),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_character',
            'Recordatorios diarios',
            channelDescription:
                'Las frases y propósitos que elegiste recordar.',
            importance: Importance.defaultImportance,
            styleInformation: BigTextStyleInformation(reminder.text),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
    if (nodes.any((n) => n.reminder?.enabled ?? false)) {
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await android?.areNotificationsEnabled() == false) {
        throw StateError('Permiso de notificaciones desactivado.');
      }
    }
  }
}
