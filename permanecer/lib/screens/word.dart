import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../data/bible.dart';
import '../widgets/common.dart';

class WordScreen extends StatefulWidget {
  final GardenStore store;
  const WordScreen({super.key, required this.store});
  @override
  State<WordScreen> createState() => _WordScreenState();
}

class _WordScreenState extends State<WordScreen> {
  String book = 'Juan';
  int chapter = 15;
  bool journal = false;
  final Set<int> selected = {};
  final TextEditingController analysisInput = TextEditingController();

  @override
  void dispose() {
    analysisInput.dispose();
    super.dispose();
  }

  Future<void> chooseBook() async {
    String query = '';
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          String normalize(String value) => value
              .toLowerCase()
              .replaceAll('é', 'e')
              .replaceAll('í', 'i')
              .replaceAll('á', 'a')
              .replaceAll('ó', 'o')
              .replaceAll('ú', 'u');
          final books = bible.keys
              .where((name) => normalize(name).contains(normalize(query)))
              .toList();
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Elige un libro', style: P.display(22)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar en la Biblia',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => update(() => query = value),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: books.length,
                      itemBuilder: (context, i) => ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        title: Text(books[i]),
                        trailing: books[i] == book
                            ? const Icon(
                                Icons.check_circle,
                                color: P.green,
                                size: 20,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, books[i]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (result != null && mounted) {
      setState(() {
        book = result;
        chapter = 1;
        selected.clear();
        analysisInput.clear();
      });
    }
  }

  Future<void> chooseChapter() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .55,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(book, style: P.display(22)),
              const SizedBox(height: 4),
              const Text(
                'Elige un capítulo',
                style: TextStyle(color: P.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 64,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: bible[book]!.length,
                  itemBuilder: (context, i) => Material(
                    color: i + 1 == chapter ? P.green : P.soft,
                    borderRadius: BorderRadius.circular(P.radiusSm),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.pop(context, i + 1),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: i + 1 == chapter ? Colors.white : P.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        chapter = result;
        selected.clear();
        analysisInput.clear();
      });
    }
  }

  String keyFor(int v) => '$book $chapter:$v';

  String get reference {
    final a = selected.toList()..sort();
    if (a.length > 1 && a.last - a.first == a.length - 1) {
      return '$book $chapter:${a.first}-${a.last}';
    }
    return '$book $chapter:${a.join(',')}';
  }

  void setMarks(int value) {
    final s = widget.store;
    for (final i in selected) {
      final key = keyFor(i);
      if (value == 0) {
        s.verses.remove(key);
      } else {
        s.verses[key] = value == 1 && s.verses[key] == 2 ? 2 : value;
      }
    }
    selected.clear();
    s.changed();
    setState(() {});
  }

  void _saveInlineAnalysis() {
    final body = analysisInput.text.trim();
    if (body.isEmpty || selected.isEmpty) return;
    final s = widget.store;
    final ref = reference;
    for (final v in selected) {
      final key = keyFor(v);
      s.verses.putIfAbsent(key, () => 2);
    }
    s.addDevotion(Devotion(text: body, reference: ref, kind: 'Análisis'));
    analysisInput.clear();
    selected.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Análisis guardado en $ref'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _refContainsVerse(String r, int v) {
    final prefix = '$book $chapter:';
    if (!r.startsWith(prefix)) return false;
    for (final part in r.substring(prefix.length).split(',')) {
      final range = part.trim().split(RegExp(r'[-–]'));
      final a = int.tryParse(range.first.trim());
      final b = int.tryParse(range.last.trim());
      if (a != null && b != null && v >= a && v <= b) return true;
    }
    return false;
  }

  bool hasAnalysis(int v) {
    final s = widget.store;
    return s.devotions.any((d) => _refContainsVerse(d.reference, v)) ||
        s.character.any(
          (n) => n.events.any((e) => _refContainsVerse(e.reference, v)),
        );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final count = bible[book]![chapter - 1];
    final chapterPrefix = '$book $chapter:';
    final chapterNotes = s.devotions
        .where(
          (d) =>
              d.reference == '$book $chapter' ||
              d.reference.startsWith(chapterPrefix),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppTabs(
            labels: const ['Lectura', 'Análisis'],
            selected: journal ? 1 : 0,
            onChanged: (i) => setState(() => journal = i == 1),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: journal
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                  children: [
                    FilledButton.icon(
                      onPressed: () => createDevotion(context, s),
                      icon: const Icon(Icons.add),
                      label: const Text('Escribir análisis'),
                    ),
                    const SizedBox(height: 16),
                    if (s.devotions.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: P.paper,
                          borderRadius: BorderRadius.circular(P.radius),
                          border: Border.all(color: P.line),
                        ),
                        child: const Text(
                          'Selecciona versículos en Lectura o escribe aquí tu análisis de cualquier pasaje.',
                          style: TextStyle(color: P.muted, height: 1.5),
                        ),
                      ),
                    for (final d in s.devotions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _AnalysisCard(
                          devotion: d,
                          onTap: () => showDevotion(context, s, d),
                        ),
                      ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: P.paper,
                        borderRadius: BorderRadius.circular(P.radius),
                        border: Border.all(color: P.line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(P.radiusSm),
                              onTap: chooseBook,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'LIBRO',
                                      style: TextStyle(
                                        fontSize: 9,
                                        letterSpacing: 1.4,
                                        color: P.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            book,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.expand_more,
                                          size: 18,
                                          color: P.muted,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            color: P.line,
                          ),
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(P.radiusSm),
                              onTap: chooseChapter,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'CAPÍTULO',
                                      style: TextStyle(
                                        fontSize: 9,
                                        letterSpacing: 1.1,
                                        color: P.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Text(
                                          '$chapter',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.expand_more,
                                          size: 18,
                                          color: P.muted,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Capítulo anterior',
                            visualDensity: VisualDensity.compact,
                            onPressed: chapter > 1
                                ? () => setState(() {
                                    chapter--;
                                    selected.clear();
                                  })
                                : null,
                            icon: const Icon(Icons.chevron_left, size: 20),
                          ),
                          IconButton(
                            tooltip: 'Capítulo siguiente',
                            visualDensity: VisualDensity.compact,
                            onPressed: chapter < bible[book]!.length
                                ? () => setState(() {
                                    chapter++;
                                    selected.clear();
                                  })
                                : null,
                            icon: const Icon(Icons.chevron_right, size: 20),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Builder(
                      builder: (context) {
                        final readCount = s.verses.keys
                            .where((k) => k.startsWith('$book $chapter:'))
                            .length;
                        final ratio = count == 0
                            ? 0.0
                            : (readCount / count).clamp(0.0, 1.0);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'VERSÍCULOS (TOCA PARA ANALIZAR)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      letterSpacing: 1.3,
                                      color: P.muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$readCount de $count',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: P.green,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: ratio),
                                duration: motionDuration(context, 420),
                                curve: Curves.easeOutCubic,
                                builder: (_, val, _) => LinearProgressIndicator(
                                  value: val,
                                  minHeight: 5,
                                  backgroundColor: P.line,
                                  color: P.green,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = (box.maxWidth / 51)
                            .floor()
                            .clamp(4, 12)
                            .toInt();
                        return MotionReveal(
                          revision: '$book:$chapter',
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                            itemCount: count,
                            itemBuilder: (context, i) {
                              final v = i + 1;
                              final k = keyFor(v);
                              final m = s.verses[k] ?? 0;
                              final isSelected = selected.contains(v);
                              final noted = hasAnalysis(v);
                              return AnimatedScale(
                                scale: isSelected ? .94 : 1,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 160),
                                curve: Curves.easeOutCubic,
                                child: Material(
                                  color: m == 2
                                      ? P.green
                                      : m == 1
                                      ? P.soft
                                      : P.paper,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      P.radiusSm,
                                    ),
                                    side: BorderSide(
                                      color: isSelected
                                          ? P.gold
                                          : noted
                                          ? P.gold
                                          : P.line,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      if (!selected.add(v)) selected.remove(v);
                                    }),
                                    child: Stack(
                                      children: [
                                        Center(
                                          child: Text(
                                            '$v',
                                            style: TextStyle(
                                              color: m == 2
                                                  ? Colors.white
                                                  : P.ink,
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          Positioned(
                                            top: 2,
                                            right: 2,
                                            child: Icon(
                                              Icons.check,
                                              size: 11,
                                              color: m == 2
                                                  ? Colors.white
                                                  : P.gold,
                                            ),
                                          ),
                                        if (noted)
                                          Positioned(
                                            bottom: 2,
                                            right: 2,
                                            child: Icon(
                                              Icons.notes_rounded,
                                              size: 11,
                                              color: m == 2
                                                  ? P.goldGlow
                                                  : P.gold,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    const Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        _Legend(P.paper, 'Sin marcar'),
                        _Legend(P.soft, 'Leído'),
                        _Legend(P.green, 'Me impactó'),
                        _Legend(P.goldSoft, 'Con análisis'),
                      ],
                    ),
                    if (selected.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        key: const ValueKey('verse-analysis-card'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: P.paper,
                          borderRadius: BorderRadius.circular(P.radius),
                          border: Border.all(color: P.goldBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    reference,
                                    style: P.display(22),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Deseleccionar',
                                  onPressed: () =>
                                      setState(() => selected.clear()),
                                  icon: const Icon(Icons.close, size: 18),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const ValueKey('verse-analysis-input'),
                              controller: analysisInput,
                              minLines: 2,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                labelText: 'Meditación o análisis',
                                hintText:
                                    '¿Qué dice este versículo y cómo lo aplico?',
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: _saveInlineAnalysis,
                              icon: const Icon(Icons.check, size: 17),
                              label: const Text('Guardar análisis'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => setMarks(1),
                                    child: const Text('Leído'),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => setMarks(2),
                                    child: const Text('Me impactó'),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Quitar marca',
                                  onPressed: () => setMarks(0),
                                  icon: const Icon(
                                    Icons.layers_clear_outlined,
                                    size: 19,
                                    color: P.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () {
                        s.markChapter(book, chapter, count);
                        setState(() => selected.clear());
                      },
                      child: const Text('Marcar capítulo leído'),
                    ),
                    if (chapterNotes.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Análisis en $book $chapter',
                        style: P.display(19),
                      ),
                      const SizedBox(height: 8),
                      for (final d in chapterNotes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _AnalysisCard(
                            devotion: d,
                            onTap: () => showDevotion(context, s, d),
                          ),
                        ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Índice de referencias, sin texto bíblico. Numeración tradicional de 66 libros.',
                      style: TextStyle(color: P.muted, fontSize: 11),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _AnalysisCard extends StatelessWidget {
  final Devotion devotion;
  final VoidCallback onTap;
  const _AnalysisCard({required this.devotion, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: P.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(P.radius),
      side: const BorderSide(color: P.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (devotion.reference.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: P.goldSoft,
                      borderRadius: BorderRadius.circular(P.radiusSm),
                    ),
                    child: Text(
                      devotion.reference,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: P.gold,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: P.soft,
                      borderRadius: BorderRadius.circular(P.radiusSm),
                    ),
                    child: Text(
                      devotion.kind,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: P.green,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shortDate(devotion.date),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: P.muted),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              devotion.text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, height: 1.45),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend(this.color, this.text);
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: P.line),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(fontSize: 11, color: P.muted)),
    ],
  );
}

Future<void> createDevotion(
  BuildContext context,
  GardenStore s, {
  String reference = '',
  Devotion? existing,
}) async {
  final d = await showModalBottomSheet<Devotion>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DevotionEditor(reference: reference, existing: existing),
  );
  if (d == null) return;
  if (existing == null) {
    s.addDevotion(d);
  } else {
    final index = s.devotions.indexWhere((item) => item.id == existing.id);
    if (index >= 0) {
      s.devotions[index] = d;
      s.changed();
    }
  }
}

class _DevotionEditor extends StatefulWidget {
  final String reference;
  final Devotion? existing;
  const _DevotionEditor({required this.reference, this.existing});
  @override
  State<_DevotionEditor> createState() => _DevotionEditorState();
}

class _DevotionEditorState extends State<_DevotionEditor> {
  late final ref = TextEditingController(
    text: widget.existing?.reference ?? widget.reference,
  );
  late final text = TextEditingController(text: widget.existing?.text ?? '');
  late String kind = widget.existing?.kind ?? 'Análisis';

  @override
  void dispose() {
    ref.dispose();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const kinds = ['Análisis', 'Meditación', 'Oración'];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.existing == null ? 'Nuevo análisis' : 'Editar análisis',
            style: P.display(23),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in kinds)
                ChoiceChip(
                  label: Text(item, style: const TextStyle(fontSize: 12)),
                  selected: kind == item,
                  selectedColor: P.soft,
                  side: BorderSide(
                    color: kind == item ? P.greenBorder : P.line,
                  ),
                  onSelected: (_) => setState(() => kind = item),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ref,
            decoration: InputDecoration(
              labelText: 'Versículo o pasaje',
              hintText: 'Ej. Juan 15:4-5',
              suffixIcon: IconButton(
                tooltip: 'Elegir versículos de la Biblia',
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
          const SizedBox(height: 12),
          TextField(
            controller: text,
            autofocus: true,
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Análisis o meditación',
              alignLabelWithHint: true,
              hintText: '¿Qué enseña este pasaje y cómo lo aplico?',
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                if (text.text.trim().isEmpty) return;
                Navigator.pop(
                  context,
                  Devotion(
                    id: widget.existing?.id,
                    date: widget.existing?.date,
                    text: text.text.trim(),
                    reference: ref.text.trim(),
                    kind: kind,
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

Future<void> showDevotion(
  BuildContext context,
  GardenStore s,
  Devotion d,
) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.reference.isNotEmpty)
            Text(d.reference, style: P.display(24, color: P.gold))
          else
            Text(d.kind, style: P.display(24)),
          const SizedBox(height: 2),
          Text(
            '${d.kind} · ${shortDate(d.date)}',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(d.text, style: const TextStyle(fontSize: 14, height: 1.5)),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(ctx, 'edit'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    ),
  );
  if (action == 'edit' && context.mounted) {
    await createDevotion(context, s, existing: d);
    return;
  }
  if (action == 'delete' &&
      context.mounted &&
      await confirm(
        context,
        'Eliminar análisis',
        '¿Quieres borrar esta nota?',
      )) {
    s.devotions.remove(d);
    s.changed();
  }
}
