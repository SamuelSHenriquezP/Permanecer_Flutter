import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permanecer/main.dart';
import 'package:permanecer/core/models.dart';
import 'package:permanecer/core/store.dart';
import 'package:permanecer/core/theme.dart';

void main() {
  testWidgets('Revisar pantallas y exportar vistas móviles', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final family in ['Inter', 'CormorantGaramond']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
      await loader.load();
    }
    P.useBundledFonts = true;
    // This utility runs only through flutter test with an isolated store.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final store = GardenStore(await SharedPreferences.getInstance())..demo();
    store.addCharacter(
      WisdomNode(
        rawStumble: 'Escuchar antes de responder',
        kind: CharacterKind.phrase,
        reminder: DailyReminder(text: 'Hoy quiero escuchar antes de responder'),
      ),
    );
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: PermanecerApp(store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull);
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('build/previews').create(recursive: true);
        await File(
          'build/previews/$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('camino');
    await tester.tap(find.text('Recordatorios'));
    await tester.pumpAndSettle();
    await capture('recordatorios');
    await tester.tap(find.text('Palabra').last);
    await tester.pumpAndSettle();
    await capture('palabra');
    await tester.tap(find.byTooltip('Configuración y respaldo'));
    await tester.pumpAndSettle();
    await capture('configuracion');
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
