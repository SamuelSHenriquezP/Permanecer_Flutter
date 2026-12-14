import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permanecer/core/models.dart';
import 'package:permanecer/core/reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');
  final calls = <MethodCall>[];
  bool allowed = true;
  setUp(() {
    calls.clear();
    allowed = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezone, (_) async => 'America/Bogota');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'initialize' => true,
            'getNotificationAppLaunchDetails' => {
              'notificationLaunchedApp': false,
            },
            'requestNotificationsPermission' ||
            'areNotificationsEnabled' => allowed,
            _ => null,
          };
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezone, null);
  });

  test(
    'Inicio no solicita permisos; activar solicita permiso y programa aviso diario',
    () async {
      final service = ReminderService();
      await service.initialize();
      expect(
        calls.where((c) => c.method == 'requestNotificationsPermission'),
        isEmpty,
      );
      expect(await service.requestPermission(), true);
      final active = WisdomNode(
        rawStumble: 'Frase',
        kind: CharacterKind.phrase,
        reminder: DailyReminder(text: 'Escuchar con amor'),
      );
      final paused = WisdomNode(
        rawStumble: 'Pausa',
        reminder: DailyReminder(text: 'Otra frase', enabled: false),
      );
      await service.sync([active, paused]);
      final scheduled = calls
          .where((c) => c.method == 'zonedSchedule')
          .toList();
      expect(scheduled.length, 1);
      final data = scheduled.single.arguments as Map;
      expect(data['body'], 'Escuchar con amor');
      expect(data['payload'], active.id);
      expect(data['timeZoneName'], 'America/Bogota');
      expect(data['scheduledDateTime'], contains('08:00:00'));
      calls.clear();
      await service.sync([]);
      expect(
        calls.any((c) => c.method == 'cancelAllPendingNotifications'),
        true,
      );
      expect(calls.any((c) => c.method == 'zonedSchedule'), false);
    },
  );

  test('Permiso denegado se comunica sin perder el recordatorio', () async {
    allowed = false;
    final service = ReminderService();
    expect(await service.requestPermission(), false);
    final node = WisdomNode(
      rawStumble: 'Frase',
      reminder: DailyReminder(text: 'Recordar'),
    );
    await expectLater(service.sync([node]), throwsStateError);
    expect(node.reminder!.enabled, true);
  });

  test(
    'Escritorio no solicita permisos ni simula alarmas del teléfono',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final service = ReminderService();
      expect(await service.requestPermission(), false);
      await service.sync([]);
      expect(calls, isEmpty);
    },
  );
}
