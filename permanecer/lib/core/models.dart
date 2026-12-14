import 'package:uuid/uuid.dart';

String newId() => const Uuid().v4();
String now() => DateTime.now().toIso8601String();

enum EventKind {
  fall,
  sustained,
  reflection,
  damage,
  repair,
  word,
  fruit,
  prune,
  reopen,
  principle,
}

extension EventLabel on EventKind {
  String get label => switch (this) {
    EventKind.fall => 'Fallé',
    EventKind.sustained => 'Respondí mejor',
    EventKind.reflection => 'Reflexión',
    EventKind.damage => 'Daño reconocido',
    EventKind.repair => 'Reparación',
    EventKind.word => 'La Palabra',
    EventKind.fruit => 'Fruto reconocido',
    EventKind.prune => 'Poda',
    EventKind.reopen => 'Retomar el proceso',
    EventKind.principle => 'Enseñanza',
  };
}

enum HeartKind { transform, cultivate, discern }

extension HeartLabel on HeartKind {
  String get label => switch (this) {
    HeartKind.transform => 'Por transformar',
    HeartKind.cultivate => 'Por cultivar',
    HeartKind.discern => 'Por comprender',
  };
}

class Entry {
  final String id, date, text, reference;
  final EventKind kind;
  Entry({
    String? id,
    String? date,
    required this.kind,
    this.text = '',
    this.reference = '',
  }) : id = id ?? newId(),
       date = date ?? now();
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'kind': kind.name,
    'text': text,
    'reference': reference,
  };
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
    id: j['id'] as String,
    date: j['date'] as String,
    kind: EventKind.values.byName(j['kind'] as String),
    text: j['text'] as String? ?? '',
    reference: j['reference'] as String? ?? '',
  );
}

enum CharacterKind {
  correction,
  reflection,
  phrase,
  purpose,
  gratitude,
  prayer,
  scripture,
  custom,
}

extension CharacterKindLabel on CharacterKind {
  String get label => switch (this) {
    CharacterKind.correction => 'Error por corregir',
    CharacterKind.reflection => 'Reflexión',
    CharacterKind.phrase => 'Frase para recordar',
    CharacterKind.purpose => 'Propósito',
    CharacterKind.gratitude => 'Gratitud',
    CharacterKind.prayer => 'Oración',
    CharacterKind.scripture => 'Pasaje bíblico',
    CharacterKind.custom => 'Personalizado',
  };
}

class DailyReminder {
  final String text;
  final int hour, minute;
  final bool enabled;
  DailyReminder({
    required this.text,
    this.hour = 8,
    this.minute = 0,
    this.enabled = true,
  }) {
    if (text.trim().isEmpty ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw const FormatException('Recordatorio inválido');
    }
  }
  Map<String, dynamic> toJson() => {
    'text': text,
    'hour': hour,
    'minute': minute,
    'enabled': enabled,
  };
  factory DailyReminder.fromJson(Map<String, dynamic> j) => DailyReminder(
    text: j['text'] as String,
    hour: j['hour'] as int,
    minute: j['minute'] as int,
    enabled: j['enabled'] as bool,
  );
}

class WisdomNode {
  final String id, createdAt;
  String rawStumble;
  String rule;
  CharacterKind kind;
  String customKind;
  DailyReminder? reminder;
  String get kindLabel =>
      kind == CharacterKind.custom ? customKind : kind.label;
  final List<Entry> events;
  WisdomNode({
    String? id,
    String? createdAt,
    required this.rawStumble,
    this.rule = '',
    this.kind = CharacterKind.correction,
    this.customKind = '',
    this.reminder,
    List<Entry>? events,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? now(),
       events = events ?? [];
  String get title => rule.trim().isEmpty ? rawStumble : rule;
  bool get isCooling => kind == CharacterKind.correction && rule.trim().isEmpty;
  int get falls => events.where((e) => e.kind == EventKind.fall).length;
  int get timesSustained =>
      events.where((e) => e.kind == EventKind.sustained).length;
  bool get hasFruit => events.any((e) => e.kind == EventKind.fruit);
  bool get isPruned {
    for (final e in events.reversed) {
      if (e.kind == EventKind.prune) return true;
      if (e.kind == EventKind.reopen || e.kind == EventKind.fall) return false;
    }
    return false;
  }

  bool get isCracked {
    for (final e in events.reversed) {
      if (e.kind == EventKind.fall) return true;
      if (e.kind == EventKind.sustained ||
          e.kind == EventKind.prune ||
          e.kind == EventKind.fruit) {
        return false;
      }
    }
    return false;
  }

  String get status => isPruned
      ? 'Poda'
      : isCracked
      ? 'En lucha'
      : hasFruit
      ? 'Fruto reconocido'
      : isCooling
      ? 'Por reflexionar'
      : timesSustained > 0
      ? 'En crecimiento'
      : kind == CharacterKind.correction
      ? 'En formación'
      : 'En mi camino';
  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt,
    'rawStumble': rawStumble,
    'rule': rule,
    'kind': kind.name,
    'customKind': customKind,
    'reminder': reminder?.toJson(),
    'events': events.map((e) => e.toJson()).toList(),
  };
  factory WisdomNode.fromJson(Map<String, dynamic> j) => WisdomNode(
    id: j['id'] as String,
    createdAt: j['createdAt'] as String,
    rawStumble: j['rawStumble'] as String,
    rule: j['rule'] as String? ?? '',
    kind: CharacterKind.values.byName(j['kind'] as String? ?? 'correction'),
    customKind: j['customKind'] as String? ?? '',
    reminder: j['reminder'] == null
        ? null
        : DailyReminder.fromJson(
            Map<String, dynamic>.from(j['reminder'] as Map),
          ),
    events: readEntries(j['events']),
  );
}

List<Entry> readEntries(dynamic value) => (value as List? ?? [])
    .map((e) => Entry.fromJson(Map<String, dynamic>.from(e as Map)))
    .toList();

class HeartNode {
  final String id, createdAt;
  String title;
  HeartKind kind;
  final List<String> linkedIds;
  final List<String> relatedHeartIds;
  final List<Entry> events;
  HeartNode({
    String? id,
    String? createdAt,
    required this.title,
    required this.kind,
    List<String>? linkedIds,
    List<String>? relatedHeartIds,
    List<Entry>? events,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? now(),
       linkedIds = linkedIds ?? [],
       relatedHeartIds = relatedHeartIds ?? [],
       events = events ?? [];
  bool get isPruned {
    for (final e in events.reversed) {
      if (e.kind == EventKind.prune) return true;
      if (e.kind == EventKind.reopen) return false;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt,
    'title': title,
    'kind': kind.name,
    'linkedIds': linkedIds,
    'relatedHeartIds': relatedHeartIds,
    'events': events.map((e) => e.toJson()).toList(),
  };
  factory HeartNode.fromJson(Map<String, dynamic> j) => HeartNode(
    id: j['id'] as String,
    createdAt: j['createdAt'] as String,
    title: j['title'] as String,
    kind: HeartKind.values.byName(j['kind'] as String),
    linkedIds: List<String>.from(j['linkedIds'] as List? ?? []),
    relatedHeartIds: List<String>.from(j['relatedHeartIds'] as List? ?? []),
    events: readEntries(j['events']),
  );
}

class Devotion {
  final String id, date, text, reference;
  final String kind;
  Devotion({
    String? id,
    String? date,
    required this.text,
    this.reference = '',
    this.kind = 'Meditación',
  }) : id = id ?? newId(),
       date = date ?? now();
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'text': text,
    'reference': reference,
    'kind': kind,
  };
  factory Devotion.fromJson(Map<String, dynamic> j) => Devotion(
    id: j['id'] as String,
    date: j['date'] as String,
    text: j['text'] as String,
    reference: j['reference'] as String? ?? '',
    kind: j['kind'] as String? ?? 'Meditación',
  );
}
