import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permanecer/core/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Textos de la paleta alcanzan contraste de 4.5 a 1', () {
    for (final pair in [
      [P.ink, P.bg],
      [P.muted, P.bg],
      [P.muted, P.paper],
      [P.green, P.soft],
      [P.clay, P.claySoft],
      [P.root, P.rootSoft],
      [P.gold, P.goldSoft],
      [Colors.white, P.green],
      [P.clay, P.paper],
      [P.root, P.paper],
      [P.gold, P.paper],
    ]) {
      expect(
        contrast(pair[0], pair[1]),
        greaterThanOrEqualTo(4.5),
        reason: '$pair',
      );
    }
    expect(contrast(P.controlBorder, P.paper), greaterThanOrEqualTo(3));
  });

  test('Fuentes empaquetadas disponibles sin solicitudes externas', () async {
    for (final family in ['Inter', 'CormorantGaramond']) {
      final bytes = await rootBundle.load('assets/fonts/$family.ttf');
      expect(bytes.lengthInBytes, greaterThan(10000));
      expect(
        await rootBundle.loadString('assets/fonts/$family-OFL.txt'),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
    P.useBundledFonts = true;
    expect(P.theme().textTheme.bodyMedium!.fontFamily, 'Inter');
    expect(P.display(30).fontFamily, 'CormorantGaramond');
  });
}
