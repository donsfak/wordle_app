// Dessine les captures du README dans docs/captures, sans émulateur :
//   flutter test tool/generate_captures.dart
//
// Passe par `flutter test`, qui sait dessiner l'application hors écran. Le
// fichier est hors de test/ pour que la CI ne réécrive pas les images.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/app/app.dart';
import 'package:wordle/wordle/wordle.dart';

// Téléphone de 1080 x 2400 pixels, avec les barres du système
const _screen = Size(1080, 2400);
const _pixelRatio = 2.625;
const _systemBar = 24 * _pixelRatio;

void main() {
  // Sans ces polices, les tests dessinent des rectangles à la place du texte
  setUpAll(() async {
    await _loadFont('Roboto',
        ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
    await _loadFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });

  _capture('partie', solution: 'vitre', guesses: ['COURS', 'TRONE', 'LIVRE']);
  _capture('victoire',
      solution: 'vitre', guesses: ['COURS', 'TRONE', 'LIVRE', 'VITRE']);
  _capture('defaite',
      solution: 'prete',
      guesses: ['SALUT', 'DOUCE', 'DEGRE', 'UTILE', 'PIANO', 'PIECE']);
  _capture('sombre',
      solution: 'prete',
      guesses: ['SALUT', 'DOUCE', 'DEGRE', 'UTILE'],
      brightness: Brightness.dark);
}

/// Charge une police fournie avec Flutter.
Future<void> _loadFont(String family, List<String> files) async {
  // Définie par la commande `flutter`
  final flutter = Platform.environment['FLUTTER_ROOT'];
  if (flutter == null) {
    throw StateError('Lance : flutter test tool/generate_captures.dart');
  }
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = File('$flutter/bin/cache/artifacts/material_fonts/$file')
        .readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Joue [guesses] et enregistre l'écran dans docs/captures/[name].png.
void _capture(String name,
    {required String solution,
    required List<String> guesses,
    Brightness brightness = Brightness.light}) {
  testWidgets(name, (tester) async {
    tester.view.physicalSize = _screen;
    tester.view.devicePixelRatio = _pixelRatio;
    const bars = FakeViewPadding(top: _systemBar, bottom: _systemBar);
    tester.view.padding = bars;
    tester.view.viewPadding = bars;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // Les tests remplacent les ombres par des traits noirs
    debugDisableShadows = false;
    try {
      final screen = await _pumpGame(tester, solution);
      for (final guess in guesses) {
        await _play(tester, guess);
      }
      await tester.pumpAndSettle();

      // Un mot refusé reste écrit dans la grille, mais sans couleurs
      final evaluated = tester.widget<Board>(find.byType(Board)).board.where(
          (w) => w.letters.every((l) => l.status != LetterStatus.initial));
      expect(evaluated.map((w) => w.wordString), guesses);
      await _save(tester, screen, 'docs/captures/$name.png');
    } finally {
      debugDisableShadows = true;
    }
  });
}

/// Affiche le jeu avec les thèmes de l'application et une solution imposée.
Future<GlobalKey> _pumpGame(WidgetTester tester, String solution) async {
  await tester.pumpWidget(const App());
  final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

  final screen = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(
    key: screen,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: app.theme,
      darkTheme: app.darkTheme,
      themeMode: app.themeMode,
      home: WordleScreen(solution: solution),
    ),
  ));
  return screen;
}

/// Joue [word] et attend la fin de l'animation (5 x 250 ms + 600 ms).
Future<void> _play(WidgetTester tester, String word) async {
  for (final letter in word.split('')) {
    await tester.tap(find.widgetWithText(ElevatedButton, letter));
  }
  await tester.pump();
  await tester.tap(find.text('ENTRER'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _save(WidgetTester tester, GlobalKey screen, String path) async {
  final boundary =
      screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  // runAsync : l'encodage de l'image a besoin du vrai temps
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  });
}
