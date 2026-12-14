import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:permanecer/core/models.dart';
import 'package:permanecer/core/reminders.dart';
import 'package:permanecer/core/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Tipos, texto, hora y pausa sobreviven a guardado y respaldo', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = GardenStore(prefs);
    for (final kind in CharacterKind.values) {
      store.addCharacter(
        WisdomNode(
          rawStumble: 'Escuchar con atención',
          kind: kind,
          customKind: kind == CharacterKind.custom ? 'Mi práctica' : '',
          reminder: DailyReminder(
            text: 'Primero escucha',
            hour: 8,
            minute: 15,
            enabled: kind != CharacterKind.prayer,
          ),
        ),
      );
    }
    await store.flush();
    final restored = GardenStore(prefs)..load();
    expect(restored.loadFailed, false);
    expect(restored.character.length, CharacterKind.values.length);
    final prayer = restored.character.firstWhere(
      (n) => n.kind == CharacterKind.prayer,
    );
    expect(prayer.reminder!.enabled, false);
    expect(prayer.reminder!.minute, 15);
    expect(prayer.reminder!.text, 'Primero escucha');
    expect(restored.character.first.kindLabel, 'Mi práctica');
    restored.importJson(store.exportJson());
    await restored.flush();
    restored.dispose();
    store.dispose();
  });

  test(
    'Respaldo original sin tipos ni recordatorios sigue siendo compatible',
    () async {
      final store = GardenStore(await SharedPreferences.getInstance());
      final node = WisdomNode(rawStumble: 'Interrumpí').toJson()
        ..remove('kind')
        ..remove('customKind')
        ..remove('reminder');
      store.importJson(
        jsonEncode({
          'schema': 1,
          'character': [node],
          'heart': [],
          'devotions': [],
          'verses': {},
        }),
      );
      expect(store.character.single.kind, CharacterKind.correction);
      expect(store.character.single.reminder, isNull);
      await store.flush();
      store.dispose();
    },
  );

  test('Respaldo inválido no modifica el registro actual', () async {
    final store = GardenStore(await SharedPreferences.getInstance());
    store.addCharacter(
      WisdomNode(rawStumble: 'Mi frase', kind: CharacterKind.phrase),
    );
    final previous = store.exportJson();
    final badTime = jsonDecode(previous) as Map<String, dynamic>;
    badTime['character'][0]['reminder'] = {
      'text': 'Hola',
      'hour': 24,
      'minute': 0,
      'enabled': true,
    };
    expect(() => store.importJson(jsonEncode(badTime)), throwsFormatException);
    expect(store.exportJson(), previous);
    final badVerse = jsonDecode(previous) as Map<String, dynamic>;
    badVerse['verses'] = {'Juan 99:1': 1};
    expect(() => store.importJson(jsonEncode(badVerse)), throwsFormatException);
    expect(store.exportJson(), previous);
    await store.flush();
    store.dispose();
  });

  test('A las ocho ya pasadas programa mañana en la zona local', () {
    tzdata.initializeTimeZones();
    final zone = tz.getLocation('America/Bogota');
    final before = nextReminder(
      zone,
      8,
      0,
      now: tz.TZDateTime(zone, 2026, 12, 1, 7, 59),
    );
    final after = nextReminder(
      zone,
      8,
      0,
      now: tz.TZDateTime(zone, 2026, 12, 1, 8),
    );
    expect(before.day, 1);
    expect(before.hour, 8);
    expect(after.day, 2);
    expect(after.hour, 8);
  });

  test(
    'Desinstanciar con un guardado pendiente no notifica al store eliminado',
    () async {
      final store = GardenStore(await SharedPreferences.getInstance());
      store.addCharacter(WisdomNode(rawStumble: 'Mi proceso'));
      store.dispose();
      await store.flush();
    },
  );
}
