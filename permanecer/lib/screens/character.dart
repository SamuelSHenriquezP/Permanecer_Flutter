import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/botanical.dart';
import '../widgets/common.dart';
import 'character_editor.dart';

class CharacterScreen extends StatefulWidget {
  final GardenStore store;
  const CharacterScreen({super.key, required this.store});
  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen> {
  CharacterKind? kind;
  bool daily = false;

  void _quickLog(BuildContext context, WisdomNode node, EventKind k) {
    HapticFeedback.lightImpact();
    final e = Entry(kind: k);
    widget.store.addEvent(node, e);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          k == EventKind.sustained ? 'Respondí mejor' : 'Caída anotada',
        ),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            node.events.remove(e);
            widget.store.changed();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final nodes = store.character
        .where(
          (n) =>
              (kind == null || n.kind == kind) &&
              (!daily || n.reminder != null),
        )
        .toList();
    if (daily) {
      nodes.sort((a, b) {
        final active = (b.reminder!.enabled ? 1 : 0).compareTo(
          a.reminder!.enabled ? 1 : 0,
        );
        return active != 0
            ? active
            : (a.reminder!.hour * 60 + a.reminder!.minute).compareTo(
                b.reminder!.hour * 60 + b.reminder!.minute,
              );
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: AppTabs(
                  labels: const ['Línea de tiempo', 'Recordatorios'],
                  selected: daily ? 1 : 0,
                  onChanged: (i) => setState(() => daily = i == 1),
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: kind?.shortLabel ?? 'Todos',
                onSelected: (value) => setState(
                  () => kind = value.isEmpty
                      ? null
                      : CharacterKind.values.byName(value),
                ),
                icon: Badge(
                  isLabelVisible: kind != null,
                  backgroundColor: P.green,
                  child: const Icon(Icons.filter_list, size: 21),
                ),
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: '',
                    checked: kind == null,
                    child: const Text('Todos'),
                  ),
                  for (final k in [
                    CharacterKind.correction,
                    CharacterKind.phrase,
                  ])
                    CheckedPopupMenuItem(
                      value: k.name,
                      checked: kind == k,
                      child: Row(
                        children: [
                          Icon(k.icon, size: 16, color: k.accent),
                          const SizedBox(width: 8),
                          Text(k == CharacterKind.correction ? 'Errores' : 'Frases'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (kind != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
            child: Row(
              children: [
                Icon(kind!.icon, size: 14, color: kind!.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    kind == CharacterKind.correction
                        ? 'Mostrando: Errores'
                        : 'Mostrando: Frases',
                    style: TextStyle(
                      fontSize: 12,
                      color: kind!.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => kind = null),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
          ),
        if (store.reminderError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            child: Text(
              store.reminderError!,
              style: const TextStyle(color: P.clay, fontSize: 12),
            ),
          ),
        Expanded(
          child: nodes.isEmpty
              ? EmptyState(
                  icon: daily
                      ? Icons.notifications_none
                      : Icons.account_tree_outlined,
                  title: store.character.isEmpty
                      ? 'Empieza con algo concreto'
                      : daily
                      ? 'Sin recordatorios'
                      : 'Sin elementos en este filtro',
                  text: daily
                      ? 'Activa el recordatorio en un error o una frase para verlo aquí.'
                      : 'Anota un error con cómo evitarlo, o guarda una frase para recordar.',
                  onAdd: () => createCharacter(context, store),
                  action: 'Agregar',
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  onReorderStart: (_) => HapticFeedback.selectionClick(),
                  proxyDecorator: (child, index, animation) => AnimatedBuilder(
                    animation: animation,
                    builder: (context, _) {
                      final t = Curves.easeOutCubic.transform(animation.value);
                      return Transform.scale(
                        scale: 1 + .02 * t,
                        child: Material(
                          color: Colors.transparent,
                          elevation: 8 * t,
                          shadowColor: P.green.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(P.radius),
                          child: child,
                        ),
                      );
                    },
                  ),
                  onReorderItem: (oldIndex, newIndex) {
                    if (daily) return;
                    final ids = nodes.map((n) => n.id).toSet();
                    final moving = nodes.removeAt(oldIndex);
                    nodes.insert(newIndex, moving);
                    final slots = [
                      for (var j = 0; j < store.character.length; j++)
                        if (ids.contains(store.character[j].id)) j,
                    ];
                    for (var j = 0; j < slots.length; j++) {
                      store.character[slots[j]] = nodes[j];
                    }
                    store.changed();
                  },
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 96),
                  itemCount: nodes.length,
                  itemBuilder: (context, i) {
                    final n = nodes[i];
                    if (daily) {
                      final r = n.reminder!;
                      return Padding(
                        key: ValueKey(n.id),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: _ReminderCard(
                          node: n,
                          reminder: r,
                          onTap: () => openCharacter(context, store, n),
                        ),
                      );
                    }
                    return ReorderableDelayedDragStartListener(
                      key: ValueKey(n.id),
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TimelineRow(
                          node: n,
                          index: i,
                          first: i == 0,
                          last: i == nodes.length - 1,
                          onTap: () => openCharacter(context, store, n),
                          onQuickEvent:
                              n.kind == CharacterKind.correction && !n.isPruned
                              ? (k) => _quickLog(context, n, k)
                              : null,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final WisdomNode node;
  final DailyReminder reminder;
  final VoidCallback onTap;
  const _ReminderCard({
    required this.node,
    required this.reminder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = reminder.enabled;
    return Material(
      color: P.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(P.radius),
        side: BorderSide(color: active ? P.greenBorder : P.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Icon(
          active
              ? Icons.notifications_active_outlined
              : Icons.notifications_paused_outlined,
          color: active ? P.green : P.muted,
          size: 20,
        ),
        title: Text(
          reminder.text,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            '${node.kind.shortLabel} · ${active ? "Cada día" : "En pausa"} · ${TimeOfDay(hour: reminder.hour, minute: reminder.minute).format(context)}',
            style: const TextStyle(fontSize: 11.5, color: P.muted),
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: P.muted, size: 18),
        onTap: onTap,
      ),
    );
  }
}

class TimelineRow extends StatelessWidget {
  final WisdomNode node;
  final int index;
  final bool first, last;
  final VoidCallback onTap;
  final void Function(EventKind kind)? onQuickEvent;
  const TimelineRow({
    super.key,
    required this.node,
    required this.index,
    required this.first,
    required this.last,
    required this.onTap,
    this.onQuickEvent,
  });

  @override
  Widget build(BuildContext context) {
    final isError = node.kind == CharacterKind.correction;
    final statusColor = node.isCracked
        ? P.clay
        : node.timesSustained > 0 || node.hasFruit
        ? P.green
        : isError
        ? P.root
        : P.green;

    final borderColor = node.isCracked
        ? P.clayBorder
        : node.timesSustained > 0
        ? P.greenBorder
        : P.line;

    final hasRule = node.rule.trim().isNotEmpty;
    final onLeft = index.isEven;

    final cardWidget = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: P.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(P.radius),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 9, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(node.kind.icon, size: 12, color: statusColor),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        node.kind.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const Tooltip(
                      message: 'Mantén pulsado para mover',
                      child: Icon(
                        Icons.drag_indicator,
                        size: 13,
                        color: P.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  node.rawStumble,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.32,
                    fontWeight: FontWeight.w600,
                    color: P.ink,
                  ),
                ),
                if (isError) ...[
                  const SizedBox(height: 4),
                  Text(
                    hasRule
                        ? 'Evitar: ${node.rule.trim()}'
                        : 'Falta cómo evitarlo',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.3,
                      fontWeight: hasRule ? FontWeight.w500 : FontWeight.w400,
                      color: hasRule ? P.green : P.muted,
                    ),
                  ),
                ],
                GrowthRhythmStrip(node: node),
                if (onQuickEvent != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      _QuickPulseButton(
                        label: 'Mejor',
                        icon: Icons.check_rounded,
                        color: P.green,
                        bg: P.soft,
                        border: P.greenBorder,
                        onTap: () => onQuickEvent!(EventKind.sustained),
                      ),
                      _QuickPulseButton(
                        label: 'Caí',
                        icon: Icons.close_rounded,
                        color: P.clay,
                        bg: P.claySoft,
                        border: P.clayBorder,
                        onTap: () => onQuickEvent!(EventKind.fall),
                      ),
                    ],
                  ),
                ],
                if (node.reminder?.enabled ?? false) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        size: 11,
                        color: P.green,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        TimeOfDay(
                          hour: node.reminder!.hour,
                          minute: node.reminder!.minute,
                        ).format(context),
                        style: const TextStyle(fontSize: 10.5, color: P.green),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final oppositeSide = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: onLeft
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          NodeStageIllustration(node: node, size: 22),
          const SizedBox(height: 3),
          if (isError && (node.timesSustained > 0 || node.falls > 0))
            Text(
              '${node.timesSustained} bien · ${node.falls} caídas',
              textAlign: onLeft ? TextAlign.left : TextAlign.right,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            )
          else
            Text(
              node.status,
              textAlign: onLeft ? TextAlign.left : TextAlign.right,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          Text(
            shortDate(node.createdAt),
            textAlign: onLeft ? TextAlign.left : TextAlign.right,
            style: const TextStyle(fontSize: 10.5, color: P.muted),
          ),
        ],
      ),
    );

    return MotionBuilder(
      revision: node.id,
      stagger: index * .04,
      builder: (context, progress) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Opacity(
                opacity: progress,
                child: onLeft
                    ? Transform.translate(
                        offset: Offset(12 * (1 - progress), 0),
                        child: cardWidget,
                      )
                    : oppositeSide,
              ),
            ),
            SizedBox(
              width: 26,
              child: CustomPaint(
                painter: SpinePainter(
                  left: onLeft,
                  index: index,
                  first: first,
                  last: last,
                  color: statusColor,
                  cracked: node.isCracked,
                  progress: progress,
                ),
              ),
            ),
            Expanded(
              child: Opacity(
                opacity: progress,
                child: onLeft
                    ? oppositeSide
                    : Transform.translate(
                        offset: Offset(-12 * (1 - progress), 0),
                        child: cardWidget,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPulseButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color, bg, border;
  final VoidCallback onTap;
  const _QuickPulseButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: bg,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(P.radiusSm),
      side: BorderSide(color: border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SpinePainter extends CustomPainter {
  final bool left, first, last, cracked;
  final int index;
  final Color color;
  final double progress;
  SpinePainter({
    required this.left,
    required this.index,
    required this.first,
    required this.last,
    required this.color,
    required this.cracked,
    this.progress = 1,
  });

  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.clipRect(Rect.fromLTWH(0, 0, s.width, s.height * progress));
    final x = s.width / 2, y = s.height / 2;
    final line = Paint()
      ..color = P.line
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (first && last) {
    } else if (first) {
      c.drawLine(Offset(x, y), Offset(x, s.height), line);
    } else if (last) {
      c.drawLine(Offset(x, 0), Offset(x, y), line);
    } else {
      c.drawLine(Offset(x, 0), Offset(x, s.height), line);
    }

    final branch = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(x, y), Offset(left ? 0.0 : s.width, y), branch);
    c.drawCircle(Offset(x, y), cracked ? 4.0 : 3.5, Paint()..color = color);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant SpinePainter old) =>
      old.progress != progress ||
      old.left != left ||
      old.first != first ||
      old.last != last ||
      old.color != color ||
      old.cracked != cracked;
}

Future<void> createCharacter(
  BuildContext context,
  GardenStore store, {
  WisdomNode? existing,
}) async {
  CharacterKind? initialKind;
  if (existing == null) {
    initialKind = await pickNewCharacterKind(context);
    if (initialKind == null || !context.mounted) return;
  }
  final draft = await showModalBottomSheet<WisdomNode>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        CharacterEditor(existing: existing, initialKind: initialKind),
  );
  if (draft == null) return;
  final service = store.reminders;
  if (draft.reminder?.enabled ?? false) {
    try {
      await service?.requestPermission();
    } catch (_) {
      /* Sync exposes the error. */
    }
  }
  if (existing == null) {
    store.addCharacter(draft);
  } else {
    if (existing.rule != draft.rule && draft.rule.isNotEmpty) {
      existing.events.add(Entry(kind: EventKind.principle, text: draft.rule));
    }
    existing.rawStumble = draft.rawStumble;
    existing.rule = draft.rule;
    existing.kind = draft.kind;
    existing.customKind = draft.customKind;
    existing.reminder = draft.reminder;
    store.changed();
  }
}

void openCharacter(BuildContext context, GardenStore store, WisdomNode n) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CharacterDetail(store: store, node: n),
      ),
    );

class CharacterDetail extends StatelessWidget {
  final GardenStore store;
  final WisdomNode node;
  const CharacterDetail({super.key, required this.store, required this.node});

  Future<void> addNote(BuildContext context) async {
    final e = await editEntry(context, EventKind.reflection);
    if (e != null) store.addEvent(node, e);
  }

  Future<void> editRule(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _RuleDialog(initial: node.rule),
    );
    if (result != null) {
      node.rule = result;
      store.addEvent(node, Entry(kind: EventKind.principle, text: result));
    }
  }

  void quick(BuildContext context, EventKind k) {
    HapticFeedback.lightImpact();
    final e = Entry(kind: k);
    store.addEvent(node, e);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          k == EventKind.sustained ? 'Respondí mejor' : 'Caída anotada',
        ),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            node.events.remove(e);
            store.changed();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final isError = node.kind == CharacterKind.correction;
      final statusColor = node.isCracked
          ? P.clay
          : isError
          ? P.green
          : P.green;

      return Scaffold(
        appBar: AppBar(
          title: Text(node.kind.shortLabel),
          actions: [
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => createCharacter(context, store, existing: node),
            ),
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(
                  context,
                  'Eliminar registro',
                  'Se borrará este elemento y su historial.',
                )) {
                  store.deleteCharacter(node);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
          children: [
            Row(
              children: [
                NodeStageIllustration(node: node, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${node.kind.shortLabel} · ${node.status}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        shortDate(node.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(node.rawStumble, style: P.display(24)),
            if (isError) ...[
              const SizedBox(height: 14),
              Material(
                color: P.paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(P.radius),
                  side: BorderSide(
                    color: node.rule.trim().isEmpty
                        ? P.line
                        : P.greenBorder,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => editRule(context),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CÓMO EVITARLO',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w600,
                                  color: P.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                node.rule.trim().isEmpty
                                    ? 'Toca para escribir cómo evitarlo'
                                    : node.rule.trim(),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: node.rule.trim().isEmpty
                                      ? P.muted
                                      : P.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: P.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (node.timesSustained > 0 || node.falls > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    [
                      if (node.timesSustained > 0)
                        '${node.timesSustained} ${node.timesSustained == 1 ? 'vez respondí mejor' : 'veces respondí mejor'}',
                      if (node.falls > 0)
                        '${node.falls} ${node.falls == 1 ? 'caída' : 'caídas'}',
                    ].join(' · '),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: P.muted,
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => quick(context, EventKind.fall),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: P.claySoft,
                        foregroundColor: P.clay,
                        side: const BorderSide(color: P.clayBorder),
                      ),
                      child: const Text('Fallé'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => quick(context, EventKind.sustained),
                      child: const Text('Respondí mejor'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => addNote(context),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Agregar nota'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        createCharacter(context, store, existing: node),
                    icon: const Icon(Icons.notifications_none, size: 17),
                    label: const Text('Recordatorio'),
                  ),
                ),
              ],
            ),
            if (node.reminder != null) ...[
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  node.reminder!.enabled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_paused_outlined,
                  color: node.reminder!.enabled ? P.green : P.muted,
                  size: 19,
                ),
                title: Text(
                  node.reminder!.text,
                  style: const TextStyle(fontSize: 13),
                ),
                subtitle: Text(
                  node.reminder!.enabled
                      ? 'Cada día · ${TimeOfDay(hour: node.reminder!.hour, minute: node.reminder!.minute).format(context)}'
                      : 'Recordatorio en pausa',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
            const Divider(height: 28),
            Text('Historial', style: P.display(20)),
            const SizedBox(height: 10),
            if (node.events.isEmpty)
              const Text(
                'Todavía no hay registros.',
                style: TextStyle(color: P.muted, fontSize: 13),
              )
            else
              EntryList(
                node.events,
                onRemove: (e) async {
                  if (await confirm(
                    context,
                    'Eliminar registro',
                    '¿Quieres quitar este momento del historial?',
                  )) {
                    node.events.remove(e);
                    store.changed();
                  }
                },
              ),
          ],
        ),
      );
    },
  );
}

class _RuleDialog extends StatefulWidget {
  final String initial;
  const _RuleDialog({required this.initial});
  @override
  State<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends State<_RuleDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Cómo evitarlo?'),
    content: TextField(
      controller: controller,
      autofocus: true,
      maxLines: 3,
      decoration: const InputDecoration(
        hintText: 'Ej. Callar un segundo antes de responder',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (controller.text.trim().isNotEmpty) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}
