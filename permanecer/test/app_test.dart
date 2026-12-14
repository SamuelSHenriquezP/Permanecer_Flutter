import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permanecer/main.dart';
import 'package:permanecer/core/store.dart';
import 'package:permanecer/core/theme.dart';

void main() {
  testWidgets('Pantalla inicial sin datos ficticios', (tester) async {
    P.useBundledFonts = true;
    SharedPreferences.setMockInitialValues({});
    final store = GardenStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Empieza con algo concreto'), findsOneWidget);
    expect(find.text('Agregar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pantallas en teléfono con texto ampliado', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    final store = GardenStore(await SharedPreferences.getInstance())..demo();
    await tester.pumpWidget(PermanecerApp(store: store));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Palabra').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Palabra');
    await store.flush();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
