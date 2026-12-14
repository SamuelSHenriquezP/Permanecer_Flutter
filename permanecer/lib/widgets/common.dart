import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/models.dart';
import '../data/bible.dart';
import 'botanical.dart';

Duration motionDuration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class MotionBuilder extends StatefulWidget {
  final Object revision;
  final double stagger;
  final Widget Function(BuildContext, double) builder;
  const MotionBuilder({
    super.key,
    required this.revision,
    this.stagger = 0,
    required this.builder,
  });
  @override
  State<MotionBuilder> createState() => _MotionBuilderState();
}

class _MotionBuilderState extends State<MotionBuilder>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  bool started = false;
  void play() {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
    } else {
      controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      play();
    }
  }

  @override
  void didUpdateWidget(covariant MotionBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) play();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final start = widget.stagger.clamp(0.0, .35);
      final t = ((controller.value - start) / (1 - start)).clamp(0.0, 1.0);
      return widget.builder(context, Curves.easeOutCubic.transform(t));
    },
  );
}

class MotionReveal extends StatelessWidget {
  final Widget child;
  final Object revision;
  const MotionReveal({super.key, required this.child, required this.revision});
  @override
  Widget build(BuildContext context) => MotionBuilder(
    revision: revision,
    builder: (context, progress) => Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - progress)),
        child: Transform.scale(scale: .94 + .06 * progress, child: child),
      ),
    ),
  );
}

class AppTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const AppTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: AnimatedDefaultTextStyle(
                        duration: motionDuration(context, 180),
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          fontSize: 12.5,
                          fontWeight: selected == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected == i ? P.green : P.muted,
                        ),
                        child: Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(
          height: 2,
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: P.line)),
              AnimatedPositioned(
                duration: motionDuration(context, 240),
                curve: Curves.easeOutCubic,
                left: selected * box.maxWidth / labels.length,
                top: 0,
                bottom: 0,
                width: box.maxWidth / labels.length,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: P.green,
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class GardenNavigation extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const GardenNavigation({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: P.paper,
      border: Border(top: BorderSide(color: P.line)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height:
            62 +
            (MediaQuery.textScalerOf(context).scale(10) - 10).clamp(0, 20) * 2,
        child: Row(
          children: [
            for (var i = 0; i < 2; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: motionDuration(context, 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected == i ? P.soft : Colors.transparent,
                            borderRadius: BorderRadius.circular(P.radiusSm),
                          ),
                          child: Icon(
                            [
                              Icons.account_tree_outlined,
                              Icons.menu_book_outlined,
                            ][i],
                            size: 20,
                            color: selected == i ? P.green : P.muted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ['Camino', 'Palabra'][i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selected == i
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: selected == i ? P.green : P.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<String?> editText(
  BuildContext context, {
  required String title,
  required String initial,
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(title: title, initial: initial),
);

class _TextDialog extends StatefulWidget {
  final String title, initial;
  const _TextDialog({required this.title, required this.initial});
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final form = GlobalKey<FormState>();
  late final controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: form,
      child: TextFormField(
        controller: controller,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        validator: (v) => v == null || v.trim().isEmpty
            ? 'Escribe un texto para continuar.'
            : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}

String shortDate(String date) {
  final d = DateTime.parse(date).toLocal();
  const m = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

class PageHeading extends StatelessWidget {
  final String title, subtitle;
  const PageHeading(this.title, this.subtitle, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: P.display(36)),
        const SizedBox(height: 6),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final VoidCallback onAdd;
  final String action;
  final String? verse;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.onAdd,
    required this.action,
    this.verse,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: P.soft,
                shape: BoxShape.circle,
                border: Border.all(color: P.greenBorder),
              ),
              child: Center(
                child: icon == Icons.account_tree_outlined
                    ? const PermanecerEmblem(size: 44)
                    : Icon(icon, size: 32, color: P.green),
              ),
            ),
            const SizedBox(height: 14),
            Text(title, style: P.display(23), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
            if (verse != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: P.paper,
                  borderRadius: BorderRadius.circular(P.radiusSm),
                  border: Border.all(color: P.line),
                ),
                child: Text(
                  verse!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                    color: P.green,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: Text(action),
            ),
          ],
        ),
      ),
    ),
  );
}

class EntryList extends StatelessWidget {
  final List<Entry> events;
  final ValueChanged<Entry>? onRemove;
  const EntryList(this.events, {super.key, this.onRemove});
  @override
  Widget build(BuildContext context) {
    final reversed = events.reversed.toList();
    return Column(
      children: [
        for (var i = 0; i < reversed.length; i++)
          _TimelineEntryTile(
            entry: reversed[i],
            last: i == reversed.length - 1,
            onRemove: onRemove == null ? null : () => onRemove!(reversed[i]),
          ),
      ],
    );
  }
}

class _TimelineEntryTile extends StatelessWidget {
  final Entry entry;
  final bool last;
  final VoidCallback? onRemove;
  const _TimelineEntryTile({
    required this.entry,
    required this.last,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final accent = entry.kind.accent;
    final bg = entry.kind.softBg;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withValues(alpha: .35)),
                  ),
                  child: Icon(entry.kind.icon, size: 14, color: accent),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: P.line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              entry.kind.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              shortDate(entry.date),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        if (entry.text.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(entry.text),
                          ),
                        if (entry.reference.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              entry.reference,
                              style: const TextStyle(
                                color: P.green,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: 'Eliminar registro',
                      onPressed: onRemove,
                      icon: const Icon(Icons.close, size: 16, color: P.muted),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

/// Comfortable picker for selecting a Bible book, chapter, and verse range.
Future<String?> pickBibleReference(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _BibleReferencePicker(),
    );

class _BibleReferencePicker extends StatefulWidget {
  const _BibleReferencePicker();
  @override
  State<_BibleReferencePicker> createState() => _BibleReferencePickerState();
}

class _BibleReferencePickerState extends State<_BibleReferencePicker> {
  String query = '';
  String? selectedBook;
  int? selectedChapter;
  final Set<int> selectedVerses = {};

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('á', 'a')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  String _formatSelection() {
    final verses = selectedVerses.toList()..sort();
    if (verses.isEmpty) return '$selectedBook $selectedChapter';
    if (verses.length == 1) return '$selectedBook $selectedChapter:${verses.first}';
    final contiguous = verses.last - verses.first == verses.length - 1;
    if (contiguous) {
      return '$selectedBook $selectedChapter:${verses.first}-${verses.last}';
    }
    return '$selectedBook $selectedChapter:${verses.join(',')}';
  }

  @override
  Widget build(BuildContext context) {
    final books = bible.keys
        .where((name) => _normalize(name).contains(_normalize(query)))
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .72,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (selectedBook != null)
                  IconButton(
                    tooltip: 'Volver',
                    onPressed: () => setState(() {
                      if (selectedChapter != null) {
                        selectedChapter = null;
                        selectedVerses.clear();
                      } else {
                        selectedBook = null;
                      }
                    }),
                    icon: const Icon(Icons.arrow_back),
                  ),
                Expanded(
                  child: Text(
                    selectedBook == null
                        ? 'Elegir pasaje'
                        : selectedChapter == null
                        ? selectedBook!
                        : '$selectedBook $selectedChapter',
                    style: P.display(28),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (selectedBook == null) ...[
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar libro (ej. Juan, Salmos, Santiago)',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(books[i]),
                    trailing: Text(
                      '${bible[books[i]]!.length} cap.',
                      style: const TextStyle(fontSize: 12, color: P.muted),
                    ),
                    onTap: () => setState(() => selectedBook = books[i]),
                  ),
                ),
              ),
            ] else if (selectedChapter == null) ...[
              const Text(
                'Elige el capítulo',
                style: TextStyle(color: P.muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 64,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: bible[selectedBook]!.length,
                  itemBuilder: (_, i) => Material(
                    color: P.soft,
                    borderRadius: BorderRadius.circular(P.radiusSm),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() => selectedChapter = i + 1),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: P.green,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ] else ...[
              const Text(
                'Toca uno o varios versículos (opcional)',
                style: TextStyle(color: P.muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 56,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: bible[selectedBook]![selectedChapter! - 1],
                  itemBuilder: (_, i) {
                    final v = i + 1;
                    final active = selectedVerses.contains(v);
                    return Material(
                      color: active ? P.green : P.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(P.radiusSm),
                        side: BorderSide(
                          color: active ? P.green : P.line,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() {
                          if (!selectedVerses.add(v)) {
                            selectedVerses.remove(v);
                          }
                        }),
                        child: Center(
                          child: Text(
                            '$v',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: active ? Colors.white : P.ink,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _formatSelection()),
                  child: Text('Usar ${_formatSelection()}'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<Entry?> editEntry(
  BuildContext context,
  EventKind kind, {
  String initialRef = '',
  String initialText = '',
}) => showModalBottomSheet<Entry>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) =>
      EntryEditor(kind: kind, initialRef: initialRef, initialText: initialText),
);

class EntryEditor extends StatefulWidget {
  final EventKind kind;
  final String initialRef, initialText;
  const EntryEditor({
    super.key,
    required this.kind,
    this.initialRef = '',
    this.initialText = '',
  });
  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  late final TextEditingController text = TextEditingController(
        text: widget.initialText,
      ),
      ref = TextEditingController(text: widget.initialRef);
  @override
  void dispose() {
    text.dispose();
    ref.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.kind.accent;
    final bg = widget.kind.softBg;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(P.radius),
                  border: Border.all(color: accent.withValues(alpha: .28)),
                ),
                child: Icon(widget.kind.icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(widget.kind.label, style: P.display(22)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: text,
            minLines: 3,
            maxLines: 8,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nota',
              alignLabelWithHint: true,
              hintText: 'Escribe directo y claro...',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ref,
            decoration: InputDecoration(
              labelText: 'Pasaje bíblico (opcional)',
              hintText: 'Ej. Juan 15:5',
              suffixIcon: IconButton(
                tooltip: 'Elegir pasaje de la Biblia',
                icon: const Icon(Icons.menu_book_outlined, color: P.green),
                onPressed: () async {
                  final picked = await pickBibleReference(context);
                  if (picked != null) {
                    setState(() => ref.text = picked);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                if (text.text.trim().isEmpty && ref.text.trim().isEmpty) return;
                Navigator.pop(
                  context,
                  Entry(
                    kind: widget.kind,
                    text: text.text.trim(),
                    reference: ref.text.trim(),
                  ),
                );
              },
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Conservar'),
            ),
          ),
        ],
      ),
    );
  }
}
