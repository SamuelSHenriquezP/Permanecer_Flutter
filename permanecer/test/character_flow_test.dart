import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permanecer/main.dart';
import 'package:permanecer/core/store.dart';
import 'package:permanecer/core/models.dart';
import 'package:permanecer/core/theme.dart';
import 'package:permanecer/screens/character_editor.dart';
import 'package:permanecer/screens/word.dart';

void main() {
  setUp(() {
    P.useBundledFonts = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Arrastrar un nodo conserva el nuevo orden al recargar', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final store = GardenStore(prefs);
    store.addCharacter(
      WisdomNode(rawStumble: 'Segundo nodo', kind: CharacterKind.phrase),
    );
    store.addCharacter(
      WisdomNode(rawStumble: 'Primer nodo', kind: CharacterKind.phrase),
    );
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();
    final start = tester.getCenter(find.text('Primer nodo'));
    final end =
        tester.getCenter(find.text('Segundo nodo')) + const Offset(0, 140);
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(start + const Offset(0, 8));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveTo(end);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(store.character.first.rawStumble, 'Segundo nodo');
    await store.flush();
    final restored = GardenStore(prefs)..load();
    expect(restored.character.first.rawStumble, 'Segundo nodo');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    restored.dispose();
  });

  testWidgets(
    'Crear frase, activar recordatorio, editar y pausar sin perder historial',
    (tester) async {
      final store = GardenStore(await SharedPreferences.getInstance());
      await tester.pumpWidget(PermanecerApp(store: store));
      await tester.tap(find.text('Agregar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Frase'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('character-content')),
        'Escuchar primero',
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('reminder-text')),
        'Hoy quiero escuchar con amor',
      );
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      final node = store.character.single;
      expect(node.kind, CharacterKind.phrase);
      expect(node.reminder!.hour, 8);
      expect(node.isCooling, false);
      store.addEvent(
        node,
        Entry(kind: EventKind.reflection, text: 'Mi primera nota'),
      );
      await tester.tap(find.text('Recordatorios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hoy quiero escuchar con amor'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Recordatorio'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('character-content')),
        'Escuchar con paciencia',
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(node.reminder!.enabled, false);
      expect(node.events.single.text, 'Mi primera nota');
      expect(node.rawStumble, 'Escuchar con paciencia');
      expect(tester.takeException(), isNull);
      await store.flush();
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );

  testWidgets('Formulario muestra error cuando falta contenido', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: P.theme(),
        home: const Scaffold(body: CharacterEditor()),
      ),
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un texto para continuar.'), findsOneWidget);
  });

  testWidgets('Editar análisis conserva fecha e identificador', (tester) async {
    final store = GardenStore(await SharedPreferences.getInstance());
    final original = Devotion(
      text: 'Una nota',
      reference: 'Juan 15:5',
      kind: 'Análisis',
    );
    store.addDevotion(original);
    await tester.pumpWidget(
      MaterialApp(
        theme: P.theme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDevotion(context, store, original),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Una nota revisada');
    await tester.ensureVisible(find.text('Conservar'));
    await tester.tap(find.text('Conservar'));
    await tester.pumpAndSettle();
    expect(store.devotions.single.text, 'Una nota revisada');
    expect(store.devotions.single.id, original.id);
    expect(store.devotions.single.date, original.date);
    expect(tester.takeException(), isNull);
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('Flujo directo Error guarda qué pasó y cómo evitarlo', (
    tester,
  ) async {
    final store = GardenStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Error'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('character-content')),
      'Hablé con dureza',
    );
    await tester.enterText(
      find.byKey(const ValueKey('character-rule')),
      'Esperar 3 segundos antes de responder',
    );
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final node = store.character.single;
    expect(node.kind, CharacterKind.correction);
    expect(node.rawStumble, 'Hablé con dureza');
    expect(node.rule, 'Esperar 3 segundos antes de responder');
    expect(find.textContaining('Evitar: Esperar 3 segundos'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('Registrar Respondí mejor actualiza progreso en CharacterDetail', (
    tester,
  ) async {
    final store = GardenStore(await SharedPreferences.getInstance());
    final node = WisdomNode(
      rawStumble: 'Respondí con dureza',
      rule: 'Responder con amor',
    );
    store.addCharacter(node);
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Respondí con dureza'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Respondí mejor'));
    await tester.tap(find.text('Respondí mejor'));
    await tester.pumpAndSettle();

    expect(node.timesSustained, 1);
    expect(node.status, 'En crecimiento');
    expect(find.textContaining('1 vez respondí mejor'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('Palabra permite seleccionar versículos y escribir análisis directo', (
    tester,
  ) async {
    final store = GardenStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Palabra').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('4'));
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect(find.text('Juan 15:4-5'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('verse-analysis-input')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('verse-analysis-input')),
      'Sin Cristo no puedo llevar fruto.',
    );
    await tester.ensureVisible(find.text('Guardar análisis'));
    await tester.tap(find.text('Guardar análisis'));
    await tester.pumpAndSettle();

    expect(store.devotions.single.reference, 'Juan 15:4-5');
    expect(store.devotions.single.text, 'Sin Cristo no puedo llevar fruto.');
    expect(find.text('Análisis en Juan 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
