import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/botanical.dart';

/// Displays the two direct entry options: Error or Frase.
Future<CharacterKind?> pickNewCharacterKind(BuildContext context) =>
    showModalBottomSheet<CharacterKind>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('¿Qué quieres agregar?', style: P.display(22)),
              const SizedBox(height: 12),
              _KindOptionTile(
                kind: CharacterKind.correction,
                title: 'Error',
                subtitle: 'Qué pasó y cómo evitarlo',
                onTap: () => Navigator.pop(ctx, CharacterKind.correction),
              ),
              const SizedBox(height: 8),
              _KindOptionTile(
                kind: CharacterKind.phrase,
                title: 'Frase',
                subtitle: 'Algo breve para recordar cada día',
                onTap: () => Navigator.pop(ctx, CharacterKind.phrase),
              ),
            ],
          ),
        ),
      ),
    );

class _KindOptionTile extends StatelessWidget {
  final CharacterKind kind;
  final String title, subtitle;
  final VoidCallback onTap;
  const _KindOptionTile({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: P.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(P.radius),
      side: BorderSide(color: kind.accent.withValues(alpha: .35)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: kind.softBg,
                borderRadius: BorderRadius.circular(P.radiusSm),
              ),
              child: Icon(kind.icon, color: kind.accent, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kind.accent,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11.5, color: P.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: kind.accent),
          ],
        ),
      ),
    ),
  );
}

class CharacterEditor extends StatefulWidget {
  final WisdomNode? existing;
  final CharacterKind? initialKind;

  const CharacterEditor({super.key, this.existing, this.initialKind});

  @override
  State<CharacterEditor> createState() => _CharacterEditorState();
}

class _CharacterEditorState extends State<CharacterEditor> {
  final form = GlobalKey<FormState>();
  late CharacterKind kind =
      widget.existing?.kind ?? widget.initialKind ?? CharacterKind.correction;
  late final content = TextEditingController(
    text: widget.existing?.rawStumble ?? '',
  );
  late final rule = TextEditingController(text: widget.existing?.rule ?? '');
  late final custom = TextEditingController(
    text: widget.existing?.customKind ?? '',
  );
  late final reminderText = TextEditingController(
    text: widget.existing?.reminder?.text ?? '',
  );
  late bool remind = widget.existing?.reminder?.enabled ?? false;
  late TimeOfDay time = TimeOfDay(
    hour: widget.existing?.reminder?.hour ?? 8,
    minute: widget.existing?.reminder?.minute ?? 0,
  );

  static const _quickHours = [(7, 0), (8, 0), (12, 30), (20, 30), (21, 30)];

  @override
  void dispose() {
    for (final c in [content, rule, custom, reminderText]) {
      c.dispose();
    }
    super.dispose();
  }

  String? requiredText(String? value) => value == null || value.trim().isEmpty
      ? 'Escribe un texto para continuar.'
      : null;

  void _save() {
    if (!form.currentState!.validate()) return;
    final isCorrection = kind == CharacterKind.correction;
    final previous = widget.existing?.reminder;
    Navigator.pop(
      context,
      WisdomNode(
        id: widget.existing?.id,
        createdAt: widget.existing?.createdAt,
        rawStumble: content.text.trim(),
        kind: kind,
        customKind: custom.text.trim(),
        rule: isCorrection ? rule.text.trim() : '',
        reminder: remind
            ? DailyReminder(
                text: reminderText.text.trim(),
                hour: time.hour,
                minute: time.minute,
              )
            : previous == null
            ? null
            : DailyReminder(
                text: previous.text,
                hour: previous.hour,
                minute: previous.minute,
                enabled: false,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final isCorrection = kind == CharacterKind.correction;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        4,
        22,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing != null
                        ? (isCorrection ? 'Editar error' : 'Editar frase')
                        : (isCorrection ? 'Nuevo error' : 'Nueva frase'),
                    style: P.display(24),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in [
                      CharacterKind.correction,
                      CharacterKind.phrase,
                    ])
                      ChoiceChip(
                        label: Text(
                          option.shortLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: kind == option
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: kind == option ? option.accent : P.muted,
                          ),
                        ),
                        selected: kind == option,
                        selectedColor: option.softBg,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => kind = option),
                      ),
                  ],
                ),
              ],
            ),
            if (kind == CharacterKind.custom) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: custom,
                validator: requiredText,
                decoration: const InputDecoration(labelText: 'Categoría'),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('character-content'),
              controller: content,
              autofocus: widget.existing == null,
              minLines: 2,
              maxLines: 5,
              validator: requiredText,
              decoration: InputDecoration(
                labelText: isCorrection ? '¿Qué pasó?' : 'Frase para recordar',
                hintText: isCorrection
                    ? 'Ej. Respondí con impaciencia'
                    : 'Ej. Escuchar antes de responder',
              ),
            ),
            if (isCorrection) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('character-rule'),
                controller: rule,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '¿Cómo evitarlo?',
                  hintText: 'Ej. Callar un segundo y pensar antes de hablar',
                ),
              ),
            ],
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: remind,
              title: const Text(
                'Recordarme cada día',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              onChanged: (value) => setState(() {
                remind = value;
                if (value && reminderText.text.trim().isEmpty) {
                  reminderText.text =
                      isCorrection && rule.text.trim().isNotEmpty
                      ? rule.text.trim()
                      : content.text.trim();
                }
              }),
            ),
            AnimatedSize(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              child: remind
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          TextFormField(
                            key: const ValueKey('reminder-text'),
                            controller: reminderText,
                            validator: requiredText,
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Texto del recordatorio',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final pair in _quickHours)
                                ChoiceChip(
                                  label: Text(
                                    TimeOfDay(
                                      hour: pair.$1,
                                      minute: pair.$2,
                                    ).format(context),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected:
                                      time.hour == pair.$1 &&
                                      time.minute == pair.$2,
                                  selectedColor: P.soft,
                                  onSelected: (_) => setState(
                                    () => time = TimeOfDay(
                                      hour: pair.$1,
                                      minute: pair.$2,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: const Icon(
                              Icons.schedule,
                              color: P.green,
                              size: 19,
                            ),
                            title: const Text(
                              'Hora diaria',
                              style: TextStyle(fontSize: 13),
                            ),
                            subtitle: Text(
                              time.format(context),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: const Icon(Icons.edit_outlined, size: 17),
                            onTap: () async {
                              final selected = await showTimePicker(
                                context: context,
                                initialTime: time,
                              );
                              if (selected != null) {
                                setState(() => time = selected);
                              }
                            },
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Guardar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
