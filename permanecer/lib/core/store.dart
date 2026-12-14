import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import '../data/bible.dart';
import 'reminders.dart';

class GardenStore extends ChangeNotifier {
  static const key = 'permanecer.v1';
  final SharedPreferences prefs;
  final ReminderService? reminders;
  GardenStore(this.prefs, {this.reminders});
  String? reminderError;
  final List<WisdomNode> character = [];
  final List<HeartNode> heart = [];
  final List<Devotion> devotions = [];
  final Map<String, int> verses = {}; // 1 = leído; 2 = impactó
  String? storageError;
  Future<void> _queue = Future.value();
  bool loadFailed = false;
  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void load() {
    final raw = prefs.getString(key);
    if (raw == null) return;
    try {
      _restore(raw);
    } catch (_) {
      loadFailed = true;
      storageError =
          'No se pudo leer el registro guardado. No se sobrescribirá automáticamente.';
    }
  }

  String exportJson() => jsonEncode({
    'schema': 1,
    'character': character.map((n) => n.toJson()).toList(),
    'heart': heart.map((n) => n.toJson()).toList(),
    'devotions': devotions.map((d) => d.toJson()).toList(),
    'verses': verses,
  });
  void _restore(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['schema'] != 1) {
      throw const FormatException('Versión de respaldo no compatible');
    }
    final c = (j['character'] as List)
        .map((e) => WisdomNode.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final h = (j['heart'] as List)
        .map((e) => HeartNode.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final d = (j['devotions'] as List)
        .map((e) => Devotion.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final v = Map<String, int>.from(j['verses'] as Map);
    if (v.values.any((x) => x != 1 && x != 2)) {
      throw const FormatException('Marca bíblica inválida');
    }
    if (c.map((x) => x.id).toSet().length != c.length ||
        h.map((x) => x.id).toSet().length != h.length ||
        d.map((x) => x.id).toSet().length != d.length) {
      throw const FormatException('Identificadores duplicados');
    }
    final characterIds = c.map((n) => n.id).toSet();
    final heartIds = h.map((n) => n.id).toSet();
    void validateRecord(String id, String text, Iterable<Entry> events) {
      if (id.trim().isEmpty ||
          text.trim().isEmpty ||
          events.map((e) => e.id).toSet().length != events.length ||
          events.any((e) => e.id.trim().isEmpty)) {
        throw const FormatException('Registro vacío o duplicado');
      }
    }

    for (final n in c) {
      validateRecord(n.id, n.rawStumble, n.events);
      if (n.kind == CharacterKind.custom && n.customKind.trim().isEmpty) {
        throw const FormatException('Falta el tipo personalizado');
      }
    }
    for (final n in h) {
      validateRecord(n.id, n.title, n.events);
      if (n.linkedIds.any((id) => !characterIds.contains(id)) ||
          n.relatedHeartIds.any((id) => id == n.id || !heartIds.contains(id))) {
        throw const FormatException('Conexión inválida');
      }
    }
    for (final n in d) {
      validateRecord(n.id, n.text, const []);
    }
    for (final ref in v.keys) {
      final match = RegExp(r'^(.+) (\d+):(\d+)$').firstMatch(ref);
      final chapters = match == null ? null : bible[match.group(1)];
      final chapter = match == null ? 0 : int.parse(match.group(2)!);
      final verse = match == null ? 0 : int.parse(match.group(3)!);
      if (chapters == null ||
          chapter < 1 ||
          chapter > chapters.length ||
          verse < 1 ||
          verse > chapters[chapter - 1]) {
        throw const FormatException('Referencia bíblica inválida');
      }
    }
    // Parse dates before replacing the live data.
    for (final n in c) {
      DateTime.parse(n.createdAt);
      for (final e in n.events) {
        DateTime.parse(e.date);
      }
    }
    for (final n in h) {
      DateTime.parse(n.createdAt);
      for (final e in n.events) {
        DateTime.parse(e.date);
      }
    }
    for (final n in d) {
      DateTime.parse(n.date);
    }
    character
      ..clear()
      ..addAll(c);
    heart
      ..clear()
      ..addAll(h);
    devotions
      ..clear()
      ..addAll(d);
    verses
      ..clear()
      ..addAll(v);
  }

  void importJson(String raw) {
    _restore(raw);
    loadFailed = false;
    changed();
  }

  void changed() {
    _notify();
    if (loadFailed) return;
    final snapshot = exportJson();
    final nodes = character
        .map((n) => WisdomNode.fromJson(n.toJson()))
        .toList();
    _queue = _queue.then((_) async {
      try {
        if (!await prefs.setString(key, snapshot)) {
          throw StateError('save failed');
        }
        if (storageError != null) {
          storageError = null;
          _notify();
        }
      } catch (_) {
        storageError =
            'No se pudo guardar. Conserva un respaldo y vuelve a intentar.';
        _notify();
      }
      await syncReminders(nodes: nodes);
    });
  }

  Future<void> syncReminders({List<WisdomNode>? nodes}) async {
    if (loadFailed || reminders == null) return;
    try {
      await reminders!.sync(nodes ?? character);
      reminderError = null;
    } catch (_) {
      reminderError =
          'No se pudieron activar los avisos. Revisa el permiso de notificaciones y vuelve a intentar.';
    }
    _notify();
  }

  Future<void> flush() => _queue;
  WisdomNode? characterById(String id) {
    for (final n in character) {
      if (n.id == id) return n;
    }
    return null;
  }

  HeartNode? heartById(String id) {
    for (final n in heart) {
      if (n.id == id) return n;
    }
    return null;
  }

  void addCharacter(WisdomNode n) {
    character.insert(0, n);
    changed();
  }

  void addHeart(HeartNode n) {
    heart.insert(0, n);
    changed();
  }

  void addEvent(WisdomNode n, Entry e) {
    n.events.add(e);
    changed();
  }

  void addHeartEvent(HeartNode n, Entry e) {
    n.events.add(e);
    changed();
  }

  void addDevotion(Devotion d) {
    devotions.insert(0, d);
    changed();
  }

  void mark(String k, int v) {
    if (v == 0) {
      verses.remove(k);
    } else {
      verses[k] = v;
    }
    changed();
  }

  void markChapter(String book, int chapter, int count) {
    for (var i = 1; i <= count; i++) {
      verses.putIfAbsent('$book $chapter:$i', () => 1);
    }
    changed();
  }

  void deleteCharacter(WisdomNode n) {
    character.remove(n);
    for (final h in heart) {
      h.linkedIds.remove(n.id);
    }
    changed();
  }

  void deleteHeart(HeartNode n) {
    heart.remove(n);
    for (final h in heart) {
      h.relatedHeartIds.remove(n.id);
    }
    changed();
  }

  void demo() {
    if (character.isNotEmpty ||
        heart.isNotEmpty ||
        devotions.isNotEmpty ||
        verses.isNotEmpty) {
      return;
    }
    String days(int d) =>
        DateTime.now().subtract(Duration(days: d)).toIso8601String();
    final a = WisdomNode(
      rawStumble: 'Interrumpí sin escuchar.',
      rule: 'Escuchar completo antes de hablar',
      createdAt: days(0),
    );
    final b = WisdomNode(
      rawStumble: 'Me justifiqué al recibir una corrección.',
      rule: 'Reconocer el fallo sin excusas',
      createdAt: days(6),
      events: [
        Entry(kind: EventKind.sustained, date: days(4)),
        Entry(kind: EventKind.fall, date: days(2)),
      ],
    );
    final c = WisdomNode(
      rawStumble: 'Respondí con dureza.',
      rule: 'Bajar el tono y esperar 3 segundos',
      createdAt: days(16),
      events: [
        Entry(kind: EventKind.fall, date: days(14)),
        Entry(kind: EventKind.sustained, date: days(7)),
      ],
    );
    character.addAll([a, b, c]);
    verses['Juan 15:4'] = 2;
    verses['Juan 15:5'] = 2;
    devotions.add(
      Devotion(
        kind: 'Análisis',
        reference: 'Juan 15:4-5',
        text:
            'Permanecer implica constancia diaria; separado de Él nada puedo hacer por mis fuerzas.',
      ),
    );
    changed();
  }
}
