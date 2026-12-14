import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permanecer/core/models.dart';
import 'package:permanecer/core/store.dart';
import 'package:permanecer/data/bible.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Una caída no borra el fruto y puede reabrir una poda', () {
    final node = WisdomNode(rawStumble: 'Respondí con dureza');
    expect(node.isCooling, isTrue);
    node.events.add(Entry(kind: EventKind.fruit, text: 'Escuché con amor'));
    node.events.add(
      Entry(kind: EventKind.prune, text: 'Abandonar las excusas'),
    );
    expect(node.isPruned, isTrue);
    node.events.add(Entry(kind: EventKind.fall));
    expect(node.isPruned, isFalse);
    expect(node.isCracked, isTrue);
    expect(node.hasFruit, isTrue);
    node.events.add(Entry(kind: EventKind.sustained));
    expect(node.isCracked, isFalse);
    expect(node.falls, 1);
    expect(node.timesSustained, 1);
  });

  test(
    'Persistencia, conexiones, lectura y devoción sobreviven a recarga',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final s = GardenStore(prefs);
      final n = WisdomNode(rawStumble: 'Interrumpí', rule: 'Escuchar primero');
      s.addCharacter(n);
      s.addEvent(n, Entry(kind: EventKind.fall));
      final h = HeartNode(
        title: 'Necesidad de aprobación',
        kind: HeartKind.discern,
        linkedIds: [n.id],
      );
      s.addHeart(h);
      s.addHeartEvent(
        h,
        Entry(kind: EventKind.word, reference: 'Gálatas 1:10'),
      );
      s.mark('Juan 15:5', 2);
      s.markChapter('Juan', 15, 27);
      s.addDevotion(Devotion(text: 'Una oración'));
      await s.flush();
      final restored = GardenStore(prefs)..load();
      expect(restored.character.single.falls, 1);
      expect(restored.heart.single.linkedIds.single, n.id);
      expect(restored.verses['Juan 15:5'], 2);
      expect(restored.verses.length, 27);
      expect(restored.devotions.single.text, 'Una oración');
      final previous = restored.exportJson();
      expect(() => restored.importJson('{"schema":0}'), throwsFormatException);
      expect(restored.exportJson(), previous);
      restored.deleteCharacter(restored.character.single);
      expect(restored.heart.single.linkedIds, isEmpty);
      await restored.flush();
      restored.dispose();
      s.dispose();
    },
  );

  test('Índice completo de referencias KJV', () {
    expect(bible.length, 66);
    expect(bible.values.expand((c) => c).length, 1189);
    expect(bible.values.expand((c) => c).fold<int>(0, (a, b) => a + b), 31102);
    expect(bible['Salmos']![118], 176);
  });
}
