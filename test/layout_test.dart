import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/app/app.dart';
import 'package:wordle/wordle/wordle.dart';

const _sizes = [
  Size(320, 568),
  Size(360, 640),
  Size(412, 915),
  Size(600, 600),
  Size(600, 960),
  Size(768, 1024),
  Size(800, 1280),
];

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const App());
}

/// Vérifie que les 30 cartes et les 28 touches tiennent dans [area], sans que
/// la grille et le clavier se chevauchent.
void _expectAllVisible(WidgetTester tester, Rect area) {
  // Un débordement est signalé par une exception.
  expect(tester.takeException(), isNull);
  for (final (finder, count) in [
    (find.byType(FlipCard), 30),
    (find.byType(ElevatedButton), 28),
  ]) {
    expect(finder, findsNWidgets(count));
    for (var i = 0; i < count; i++) {
      final rect = tester.getRect(finder.at(i));
      expect(area.expandToInclude(rect), area, reason: '$finder $i : $rect');
    }
  }
  expect(
      tester
          .getRect(find.byType(Board))
          .overlaps(tester.getRect(find.byType(Keyboard))),
      isFalse);
}

void _expectMessageAboveGame(WidgetTester tester) {
  final message = tester.getRect(find.byType(SnackBar));
  final size = tester.view.physicalSize;
  expect(message.top, greaterThanOrEqualTo(0), reason: '$size');
  for (final type in [Board, Keyboard]) {
    // Tolère l'arrondi dû à la réduction de la grille
    expect(message.bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(type)).top + 0.01),
        reason: '$type $size');
  }
}

/// Joue CHATS, absent des solutions, et attend la fin de l'animation.
Future<void> _playWrongWord(WidgetTester tester) async {
  for (final letter in 'CHATS'.split('')) {
    await tester.tap(find.widgetWithText(ElevatedButton, letter));
  }
  await tester.tap(find.text('ENTRER'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  for (final size in {
    for (final s in _sizes) ...[s, s.flipped]
  }) {
    final name = '${size.width.toInt()} x ${size.height.toInt()}';

    testWidgets('$name : tout est visible et la partie va au bout',
        (tester) async {
      await _pumpApp(tester, size);
      _expectAllVisible(tester, Offset.zero & size);

      // Assez grand pour être lu et touché
      expect(tester.getRect(find.byType(FlipCard).first).width,
          greaterThanOrEqualTo(40));
      expect(tester.getSize(find.widgetWithText(ElevatedButton, 'Q')).width,
          greaterThanOrEqualTo(27));

      for (var i = 0; i < 6; i++) {
        await _playWrongWord(tester);
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Dommage !'), findsOneWidget);
      await tester.tap(find.text('NOUVELLE PARTIE'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }

  testWidgets('rien ne change en 412 x 915', (tester) async {
    await _pumpApp(tester, const Size(412, 915));
    Rect key(String letter) =>
        tester.getRect(find.widgetWithText(ElevatedButton, letter));
    expect(tester.getRect(find.byType(Board)),
        const Rect.fromLTWH(46, 185.5, 320, 384));
    expect(tester.getRect(find.byType(Keyboard)),
        const Rect.fromLTWH(0, 609.5, 412, 156));
    expect(key('Q').size, const Size(36.4, 48));
  });

  testWidgets('le clavier est en AZERTY, avec des rangées alignées',
      (tester) async {
    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280)
    ]) {
      await _pumpApp(tester, size);
      Rect key(String letter) =>
          tester.getRect(find.widgetWithText(ElevatedButton, letter));
      final enter =
          tester.getRect(find.widgetWithText(ElevatedButton, 'ENTRER'));
      final delete = tester.getRect(find.ancestor(
          of: find.byIcon(Icons.backspace_outlined),
          matching: find.byType(ElevatedButton)));

      var top = 0.0;
      for (final row in ['AZERTYUIOP', 'QSDFGHJKLM', 'WXCVBN']) {
        final keys = row.split('').map(key).toList();
        // Une rangée par ligne, de haut en bas
        expect(keys.map((k) => k.top).toSet(), hasLength(1), reason: row);
        expect(keys.first.top, greaterThan(top), reason: row);
        top = keys.first.top;
        for (var i = 0; i < keys.length; i++) {
          expect(keys[i].width, moreOrLessEquals(key('A').width, epsilon: 0.01),
              reason: '$row $size');
          // De gauche à droite
          if (i > 0) {
            expect(keys[i].left, greaterThan(keys[i - 1].right), reason: row);
          }
        }
      }
      expect(enter.right, lessThan(key('W').left));
      expect(delete.left, greaterThan(key('N').right));
      expect(enter.top, top);
      expect(delete.top, top);
      for (final row in ['AP', 'QM']) {
        expect(key(row[0]).left, moreOrLessEquals(enter.left, epsilon: 0.01));
        expect(
            key(row[1]).right, moreOrLessEquals(delete.right, epsilon: 0.01));
      }
    }
  });

  testWidgets('sur tablette, la grille et le clavier grandissent ensemble',
      (tester) async {
    for (final size in const [
      Size(600, 960),
      Size(768, 1024),
      Size(800, 1280),
      Size(1024, 768),
      Size(1280, 800),
      Size(1024, 1366),
    ]) {
      await _pumpApp(tester, size);
      _expectAllVisible(tester, Offset.zero & size);
      final board = tester.getRect(find.byType(Board));
      final keyboard = tester.getRect(find.byType(Keyboard));
      expect(board.width, greaterThan(350), reason: '$size');
      // Proche du téléphone, où le clavier fait 1,29 fois la grille
      expect(keyboard.width / board.width, inInclusiveRange(1.25, 1.4),
          reason: '$size');
      // Les touches grandissent aussi en hauteur (156 sur téléphone)
      expect(keyboard.height / 156, moreOrLessEquals(board.width / 320),
          reason: '$size');
      expect(board.center.dx, moreOrLessEquals(size.width / 2));
      expect(keyboard.center.dx, moreOrLessEquals(size.width / 2));
    }
    // Sur le plus grand écran, l'agrandissement est plafonné à 1,6
    expect(tester.getRect(find.byType(Board)).width, moreOrLessEquals(512));
  });

  testWidgets('avec les barres du système, le clavier ne s\'étire pas',
      (tester) async {
    const padding = FakeViewPadding(top: 24, bottom: 48);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    await _pumpApp(tester, const Size(1280, 800));
    _expectAllVisible(tester, const Rect.fromLTRB(0, 24, 1280, 752));
    final board = tester.getRect(find.byType(Board));
    final keyboard = tester.getRect(find.byType(Keyboard));
    expect(board.width, greaterThanOrEqualTo(320));
    expect(keyboard.width / board.width, inInclusiveRange(1.25, 1.4));
  });

  testWidgets('sur petite tablette en paysage, la grille grandit aussi',
      (tester) async {
    await _pumpApp(tester, const Size(960, 600));
    _expectAllVisible(tester, Offset.zero & const Size(960, 600));
    final board = tester.getRect(find.byType(Board));
    expect(board.width, greaterThan(400));
    final keyboard = tester.getRect(find.byType(Keyboard));
    expect(board.right, lessThan(keyboard.left));
    expect(keyboard.height / 156, moreOrLessEquals(board.width / 320));
  });

  testWidgets('côte à côte, la grille et le clavier sont centrés en hauteur',
      (tester) async {
    for (final size in const [Size(568, 320), Size(960, 600)]) {
      await _pumpApp(tester, size);
      final center = (kToolbarHeight + size.height) / 2;
      final board = tester.getRect(find.byType(Board));
      final top = tester.getRect(find.widgetWithText(ElevatedButton, 'A')).top;
      final bottom =
          tester.getRect(find.widgetWithText(ElevatedButton, 'W')).bottom;
      expect(board.right, lessThan(tester.getRect(find.byType(Keyboard)).left));
      expect(board.center.dy, moreOrLessEquals(center, epsilon: 1));
      expect((top + bottom) / 2, moreOrLessEquals(center, epsilon: 1));
    }
  });

  testWidgets('ENTRER et DEL ont la même hauteur que les lettres',
      (tester) async {
    // Hauteur de la partie visible de la touche, sans la marge tactile
    double height(Finder content) => tester
        .getSize(
            find.ancestor(of: content, matching: find.byType(Material)).first)
        .height;

    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final size in const [
        Size(320, 568),
        Size(412, 915),
        Size(800, 1280),
      ]) {
        await _pumpApp(tester, size);
        await tester.pump();
        final letter = height(find.text('Q'));
        expect(height(find.text('ENTRER')), letter, reason: '$size x$scale');
        expect(height(find.byIcon(Icons.backspace_outlined)), letter,
            reason: '$size x$scale');
      }
    }
  },
      variant: const TargetPlatformVariant(
          {TargetPlatform.android, TargetPlatform.linux}));

  testWidgets("sur ordinateur, le clavier reste sous la grille s'il y tient",
      (tester) async {
    await _pumpApp(tester, const Size(1366, 625));
    _expectAllVisible(tester, Offset.zero & const Size(1366, 625));
    final board = tester.getRect(find.byType(Board));
    expect(board.size, const Size(320, 384));
    expect(board.center.dx, 683);
  }, variant: TargetPlatformVariant.desktop());

  for (final (name, size, insets) in const [
    // Barre d'état en haut, barre de navigation en bas ou sur le côté
    ('petit', Size(320, 568), EdgeInsets.only(top: 24, bottom: 48)),
    ('petit', Size(568, 320), EdgeInsets.only(top: 24, right: 48)),
    ('petit', Size(568, 320), EdgeInsets.only(left: 48, right: 48)),
    // Encoche et barre de gestes
    ('Android', Size(412, 915), EdgeInsets.only(top: 40, bottom: 24)),
    ('Android', Size(915, 412), EdgeInsets.fromLTRB(40, 24, 0, 24)),
    ('Android', Size(915, 412), EdgeInsets.fromLTRB(0, 24, 40, 24)),
    ('iPhone', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
    ('iPhone', Size(844, 390), EdgeInsets.fromLTRB(47, 0, 47, 21)),
    ('tablette', Size(800, 1280), EdgeInsets.only(top: 24, bottom: 24)),
    ('tablette', Size(1280, 800), EdgeInsets.only(top: 24, bottom: 24)),
  ]) {
    testWidgets("l'encoche et les barres ne cachent rien : $name $size $insets",
        (tester) async {
      final padding = FakeViewPadding(
        left: insets.left,
        top: insets.top,
        right: insets.right,
        bottom: insets.bottom,
      );
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      await _pumpApp(tester, size);
      final area = insets.deflateRect(Offset.zero & size);
      void expectVisible(Finder finder) {
        final rect = tester.getRect(finder);
        expect(area.expandToInclude(rect), area, reason: '$finder : $rect');
      }

      _expectAllVisible(tester, area);
      expectVisible(find.text('WORDLE'));
      expect(tester.getRect(find.byType(FlipCard).first).width,
          greaterThanOrEqualTo(27));
      expect(tester.getSize(find.widgetWithText(ElevatedButton, 'Q')).width,
          greaterThanOrEqualTo(27));

      // Message de mot refusé
      for (final letter in 'ABZZX'.split('')) {
        await tester.tap(find.widgetWithText(ElevatedButton, letter));
      }
      await tester.tap(find.text('ENTRER'));
      await tester.pumpAndSettle();
      expectVisible(find.text('Mot non présent dans la liste !'));
      _expectMessageAboveGame(tester);

      // Message de fin
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.backspace_outlined));
      }
      for (var i = 0; i < 6; i++) {
        await _playWrongWord(tester);
      }
      expectVisible(find.text('Dommage !'));
      expectVisible(find.text('NOUVELLE PARTIE'));
    });
  }

  testWidgets('tout reste visible avec un texte système deux fois plus grand',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      await _pumpApp(tester, size);
      _expectAllVisible(tester, Offset.zero & size);
    }
  });

  testWidgets('le message de mot refusé ne cache ni la grille ni le clavier',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final size in const [
        Size(320, 568),
        Size(568, 320),
        Size(412, 915),
        Size(1280, 800),
      ]) {
        await _pumpApp(tester, size);
        for (final letter in 'ABZZX'.split('')) {
          await tester.tap(find.widgetWithText(ElevatedButton, letter));
        }
        await tester.tap(find.text('ENTRER'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size x$scale');

        _expectMessageAboveGame(tester);

        // Le message reste à sa place si l'écran tourne pendant l'affichage.
        tester.view.physicalSize = size.flipped;
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size x$scale');
        _expectMessageAboveGame(tester);
        // Repart d'une partie neuve
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('le message de fin tient avec un texte deux fois plus grand',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      await _pumpApp(tester, size);
      for (var i = 0; i < 6; i++) {
        await _playWrongWord(tester);
      }
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.tap(find.text('NOUVELLE PARTIE'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
  });

  testWidgets("tourner l'écran pendant l'animation garde la partie",
      (tester) async {
    await _pumpApp(tester, const Size(320, 568));
    for (final letter in 'CHATS'.split('')) {
      await tester.tap(find.widgetWithText(ElevatedButton, letter));
    }
    await tester.tap(find.text('ENTRER'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));

    tester.view.physicalSize = const Size(568, 320);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    _expectAllVisible(tester, Offset.zero & const Size(568, 320));

    final cards = tester.stateList<FlipCardState>(find.byType(FlipCard));
    expect(cards.where((c) => !c.isFront).length, 5);
    await tester.tap(find.widgetWithText(ElevatedButton, 'S'));
    await tester.pump();
    final board = tester.widget<Board>(find.byType(Board)).board;
    expect(board.map((w) => w.wordString).take(2), ['CHATS', 'S']);
  });
}
