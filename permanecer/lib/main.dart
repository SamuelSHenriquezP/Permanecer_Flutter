import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'core/reminders.dart';
import 'screens/character.dart';
import 'screens/word.dart';
import 'widgets/botanical.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final family in ['Inter', 'CormorantGaramond']) {
      final license = await rootBundle.loadString(
        'assets/fonts/$family-OFL.txt',
      );
      yield LicenseEntryWithLineBreaks(['$family (Google Fonts)'], license);
    }
  });
  final prefs = await SharedPreferences.getInstance();
  P.useBundledFonts = prefs.getBool('permanecer.bundledFonts') ?? true;
  final store = GardenStore(prefs, reminders: ReminderService())..load();
  runApp(PermanecerApp(store: store));
}

class PermanecerApp extends StatefulWidget {
  final GardenStore store;
  const PermanecerApp({super.key, required this.store});
  @override
  State<PermanecerApp> createState() => _PermanecerAppState();
}

class _PermanecerAppState extends State<PermanecerApp>
    with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final service = widget.store.reminders;
    if (service != null) {
      service.onOpen = openReminder;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await widget.store.syncReminders();
        if (!mounted) return;
        final id = service.launchNodeId;
        service.launchNodeId = null;
        if (id != null) openReminder(id);
      });
    }
  }

  void openReminder(String id) {
    if (!mounted || widget.store.loadFailed) return;
    final node = widget.store.characterById(id);
    if (node != null) {
      navigator.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => CharacterDetail(store: widget.store, node: node),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.reminders?.onOpen = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.flush().then((_) {
        if (mounted) widget.store.syncReminders();
      });
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigator,
    title: 'Permanecer',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: P.theme(),
    home: GardenHome(store: widget.store, onFontChanged: () => setState(() {})),
  );
}

class GardenHome extends StatefulWidget {
  final GardenStore store;
  final VoidCallback onFontChanged;
  const GardenHome({
    super.key,
    required this.store,
    required this.onFontChanged,
  });
  @override
  State<GardenHome> createState() => _GardenHomeState();
}

class _GardenHomeState extends State<GardenHome>
    with SingleTickerProviderStateMixin {
  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  @override
  void dispose() {
    entrance.dispose();
    super.dispose();
  }

  void selectTab(int value) {
    if (value == tab) return;
    setState(() => tab = value);
    if (MediaQuery.disableAnimationsOf(context)) {
      entrance.value = 1;
    } else {
      entrance.forward(from: 0);
    }
  }

  int tab = 0;
  void add() {
    if (widget.store.loadFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restaura un respaldo antes de continuar.'),
        ),
      );
      return;
    }
    if (tab == 0) {
      createCharacter(context, widget.store);
    } else {
      createDevotion(context, widget.store);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          toolbarHeight:
              62 +
              (MediaQuery.textScalerOf(context).scale(24) - 24).clamp(0, 36) *
                  1.3,
          titleSpacing: 20,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PermanecerEmblem(size: 14),
                  SizedBox(width: 6),
                  Text(
                    'PERMANECER',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w600,
                      color: P.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              AnimatedSwitcher(
                duration: motionDuration(context, 180),
                child: Align(
                  alignment: Alignment.centerLeft,
                  key: ValueKey(tab),
                  child: Text(
                    ['Camino', 'Palabra'][tab],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.display(24),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Configuración y respaldo',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(
                    store: s,
                    onFontChanged: widget.onFontChanged,
                  ),
                ),
              ),
              icon: const Icon(Icons.settings_outlined, size: 22),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                children: [
                  if (s.storageError != null)
                    MaterialBanner(
                      content: Text(s.storageError!),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => SettingsPage(
                                store: s,
                                onFontChanged: widget.onFontChanged,
                              ),
                            ),
                          ),
                          child: const Text('Respaldo'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: s.loadFailed
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Los datos originales se conservan. Abre Configuración para copiar el archivo original o restaurar un respaldo.',
                              ),
                            ),
                          )
                        : FadeTransition(
                            opacity: CurvedAnimation(
                              parent: entrance,
                              curve: Curves.easeOut,
                            ),
                            child: SlideTransition(
                              position:
                                  Tween<Offset>(
                                    begin: const Offset(0, .018),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: entrance,
                                      curve: Curves.easeOutCubic,
                                    ),
                                  ),
                              child: IndexedStack(
                                index: tab,
                                children: [
                                  CharacterScreen(store: s),
                                  WordScreen(store: s),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: s.loadFailed
            ? null
            : FloatingActionButton(
                backgroundColor: P.green,
                foregroundColor: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                tooltip: tab == 0 ? 'Agregar' : 'Nuevo análisis',
                onPressed: add,
                child: const Icon(Icons.add),
              ),
        bottomNavigationBar: GardenNavigation(
          selected: tab,
          onChanged: selectTab,
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  final GardenStore store;
  final VoidCallback onFontChanged;
  const SettingsPage({
    super.key,
    required this.store,
    required this.onFontChanged,
  });
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Future<void> copy() async {
    final raw = widget.store.loadFailed
        ? widget.store.prefs.getString(GardenStore.key) ?? ''
        : widget.store.exportJson();
    await Clipboard.setData(ClipboardData(text: raw));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Respaldo copiado. Guárdalo en un archivo privado.'),
        ),
      );
    }
  }

  Future<void> restore() async {
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportDialog(),
    );
    if (raw == null || !mounted) return;
    if (!await confirm(
      context,
      'Reemplazar datos actuales',
      'El respaldo sustituirá todo el contenido actual. Copia tus datos antes de continuar.',
    )) {
      return;
    }
    if (!mounted) return;
    try {
      widget.store.importJson(raw);
      await widget.store.flush();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.store.storageError ?? 'Respaldo restaurado.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'El respaldo no es válido. Los datos actuales no se reemplazaron.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: P.paper,
              borderRadius: BorderRadius.circular(P.radius),
              border: Border.all(color: P.greenBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const PermanecerEmblem(size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Permanecer', style: P.display(26)),
                          const Text(
                            'Dios da el crecimiento · 1 Corintios 3:7',
                            style: TextStyle(fontSize: 11.5, color: P.green),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Errores por corregir, frases para recordar y análisis de la Palabra.',
                  style: TextStyle(fontSize: 13, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Tus datos', style: P.display(22)),
          const SizedBox(height: 10),
          const Text(
            'Los registros se guardan en este dispositivo. No hay cuentas ni sincronización. El almacenamiento local y los respaldos JSON no están cifrados por la aplicación.',
            style: TextStyle(color: P.muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: copy,
            icon: const Icon(Icons.copy),
            label: const Text('Copiar respaldo JSON'),
          ),
          OutlinedButton.icon(
            onPressed: restore,
            icon: const Icon(Icons.restore),
            label: const Text('Restaurar respaldo JSON'),
          ),
          if (!widget.store.loadFailed &&
              widget.store.character.isEmpty &&
              widget.store.heart.isEmpty &&
              widget.store.devotions.isEmpty &&
              widget.store.verses.isEmpty)
            OutlinedButton(
              onPressed: () => widget.store.demo(),
              child: const Text('Cargar datos de demostración'),
            ),
          const Divider(height: 36),
          Text('Recordatorios diarios', style: P.display(26)),
          const SizedBox(height: 8),
          const Text(
            'Crea o edita un error o frase para elegir su texto y su hora. La hora inicial es 8:00 a. m.',
          ),
          const SizedBox(height: 8),
          Text(
            widget.store.reminders?.supported == true
                ? 'Los avisos se programan en este teléfono. Android puede retrasarlos para ahorrar batería.'
                : 'En esta plataforma puedes consultar los recordatorios en Camino → Recordatorios. Los avisos con la app cerrada están disponibles en Android.',
            style: const TextStyle(color: P.muted, fontSize: 12),
          ),
          if (widget.store.reminderError != null)
            Text(
              widget.store.reminderError!,
              style: const TextStyle(color: P.clay),
            ),
          if (widget.store.reminders?.supported == true)
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await widget.store.reminders!.requestPermission();
                  await widget.store.syncReminders();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        widget.store.reminderError ??
                            'Recordatorios actualizados.',
                      ),
                    ),
                  );
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'No se pudieron activar los avisos. Revisa los permisos del teléfono.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Activar o reintentar avisos'),
            ),
          const Divider(height: 36),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: P.useBundledFonts,
            title: const Text('Inter y Cormorant Garamond'),
            subtitle: const Text(
              'Incluidas en la app; funcionan sin internet. Desactiva para usar fuentes del sistema.',
            ),
            onChanged: (v) async {
              setState(() => P.useBundledFonts = v);
              widget.onFontChanged();
              await widget.store.prefs.setBool('permanecer.bundledFonts', v);
            },
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Permanecer',
              applicationVersion: '1.5.0',
            ),
            child: const Text('Licencias de fuentes y componentes'),
          ),
          const Text(
            'Dios da el crecimiento. · 1 Corintios 3:7',
            style: TextStyle(color: P.green),
          ),
        ],
      ),
    ),
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Restaurar respaldo'),
    content: SizedBox(
      width: 440,
      child: TextField(
        controller: controller,
        minLines: 4,
        maxLines: 8,
        decoration: const InputDecoration(
          hintText: 'Pega el JSON del respaldo',
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, controller.text.trim()),
        child: const Text('Continuar'),
      ),
    ],
  );
}
