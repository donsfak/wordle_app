import 'dart:async';

import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/wordle/wordle.dart';

Future<void> _pumpGame(WidgetTester tester, String solution) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: WordleScreen(solution: solution)));
}

Future<void> _type(WidgetTester tester, String letters) async {
  for (final letter in letters.split('')) {
    await tester.tap(find.widgetWithText(ElevatedButton, letter));
  }
  await tester.pump();
}

/// Joue [word] et attend la fin de l'animation (5 x 250 ms + 600 ms).
Future<void> _play(WidgetTester tester, String word) async {
  await _type(tester, word);
  await tester.tap(find.text('ENTRER'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

List<String> _rows(WidgetTester tester) => tester
    .widget<Board>(find.byType(Board))
    .board
    .map((w) => w.wordString)
    .toList();

Map<String, LetterStatus> _keys(WidgetTester tester) => {
      for (final l in tester.widget<Keyboard>(find.byType(Keyboard)).letters)
        l.val: l.status,
    };

/// Nombre de cartes retournées sur chaque ligne.
List<int> _flipped(WidgetTester tester) {
  final cards = tester.stateList<FlipCardState>(find.byType(FlipCard)).toList();
  return [
    for (var row = 0; row < 6; row++)
      cards.skip(row * 5).take(5).where((c) => !c.isFront).length,
  ];
}

/// Nombre de cartes de la première ligne dont la face visible est colorée.
int _colored(WidgetTester tester) => tester
    .stateList<FlipCardState>(find.byType(FlipCard))
    .take(5)
    .map((c) => (c.isFront ? c.widget.front : c.widget.back) as BoardTile)
    .where((tile) => tile.letter.status != LetterStatus.initial)
    .length;

Future<void> _newGame(WidgetTester tester) async {
  await tester.tap(find.text('NOUVELLE PARTIE'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("la solution n'est pas écrite dans la console", (tester) async {
    final logs = <String>[];
    await runZoned(
      () async {
        await _pumpGame(tester, 'BARBE');
        await _play(tester, 'BARBE');
        await _newGame(tester);
      },
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => logs.add(line),
      ),
    );

    expect(logs.where((line) => line.toUpperCase().contains('BARBE')), isEmpty);
  });

  testWidgets("le clavier de l'ordinateur écrit, efface et valide",
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2, character: 'é');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_rows(tester).first, 'VER');

    // ENTRER ne fait rien tant que le mot est incomplet.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    // Les touches sont ignorées pendant l'animation.
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pump();
    expect(_rows(tester), ['VERBE', 'S', '', '', '', '']);
  });

  testWidgets('les raccourcis comme Ctrl+R ne tapent pas de lettre',
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    for (final modifier in [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.metaLeft,
    ]) {
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(modifier);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();

    expect(_rows(tester).first, 'E');
  });

  testWidgets("une lettre maintenue ne s'écrit qu'une fois", (tester) async {
    await _pumpGame(tester, 'BARBE');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.pump();

    expect(_rows(tester).first, 'A');
  });

  testWidgets('Tab passe de DEL à Q sans arrêt invisible', (tester) async {
    await _pumpGame(tester, 'BARBE');

    // 28 touches, puis retour à la première.
    for (var i = 0; i < 29; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(_rows(tester).first, 'Q');
  });

  testWidgets("le clavier de l'ordinateur suit la souris et la fin de partie",
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    // Entrée valide le mot, sans rejouer la dernière touche cliquée.
    await _type(tester, 'BARBE');
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text('Félicitations !'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await _newGame(tester);
    expect(_rows(tester).first, '');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pump();
    expect(_rows(tester).first, 'S');
  });

  testWidgets('un mot accepté fait passer à la ligne suivante', (tester) async {
    await _pumpGame(tester, 'BARBE');

    await _play(tester, 'VERBE');
    await _type(tester, 'SE');

    expect(_rows(tester), ['VERBE', 'SE', '', '', '', '']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(_keys(tester), {
      'V': LetterStatus.notInWord,
      'E': LetterStatus.correct,
      'R': LetterStatus.correct,
      'B': LetterStatus.correct,
    });

    // E est mal placé dans SELON, mais sa touche reste verte.
    await _play(tester, 'LON');
    expect(_rows(tester)[1], 'SELON');
    expect(_keys(tester)['E'], LetterStatus.correct);
  });

  testWidgets('trouver le mot affiche la victoire, puis relance une partie',
      (tester) async {
    await _pumpGame(tester, 'école');

    await _play(tester, 'SELON');
    await _play(tester, 'ECOLE');
    expect(find.text('Félicitations !'), findsOneWidget);

    await _newGame(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(_rows(tester), everyElement(isEmpty));
    expect(_keys(tester), isEmpty);

    await _play(tester, 'SELON');
    expect(_rows(tester).first, 'SELON');
  });

  testWidgets('six échecs affichent la défaite et la solution', (tester) async {
    await _pumpGame(tester, 'BARBE');

    for (final word in ['VERBE', 'SELON', 'FINIR', 'VINGT', 'MICRO']) {
      await _play(tester, word);
      expect(find.byType(AlertDialog), findsNothing, reason: word);
    }
    await _play(tester, 'PHOTO');
    expect(find.text('Dommage !'), findsOneWidget);
    expect(find.text('BARBE'), findsOneWidget);

    await _newGame(tester);
    expect(_rows(tester), everyElement(isEmpty));
    expect(_keys(tester), isEmpty);
  });

  testWidgets('trouver le mot au sixième essai est une victoire',
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    for (final word in ['VERBE', 'SELON', 'FINIR', 'VINGT', 'MICRO', 'BARBE']) {
      await _play(tester, word);
    }
    expect(find.text('Félicitations !'), findsOneWidget);
    expect(find.text('Dommage !'), findsNothing);
  });

  testWidgets('seules les cartes jouées se retournent, à chaque partie',
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    for (var game = 1; game <= 2; game++) {
      expect(_flipped(tester), [0, 0, 0, 0, 0, 0], reason: 'partie $game');
      await _play(tester, 'SELON');
      expect(_flipped(tester), [5, 0, 0, 0, 0, 0], reason: 'partie $game');
      await _play(tester, 'BARBE');
      expect(_flipped(tester), [5, 5, 0, 0, 0, 0], reason: 'partie $game');
      await _newGame(tester);
    }
  });

  testWidgets('les cartes se retournent une par une, avant le message de fin',
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    await _type(tester, 'BARBE');
    await tester.tap(find.text('ENTRER'));
    final steps = <int>{};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      steps.add(_flipped(tester).first);
      if (find.byType(AlertDialog).evaluate().isNotEmpty) break;
    }
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(steps.toList(), [0, 1, 2, 3, 4, 5]);
  });

  testWidgets("les couleurs n'apparaissent qu'avec le retournement",
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    await _type(tester, 'VERBE');
    await tester.tap(find.text('ENTRER'));
    // La cinquième carte finit de tourner à 1 750 ms (5 x 250 ms + 500 ms).
    for (var i = 0; i < 36; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(_colored(tester), _flipped(tester).first, reason: 'étape $i');
      expect(_keys(tester), isEmpty, reason: 'étape $i');
    }
    expect(_flipped(tester).first, 5);

    // Le clavier se colore une fois toutes les cartes retournées.
    await tester.pump(const Duration(milliseconds: 750));
    expect(_keys(tester)['V'], LetterStatus.notInWord);
    expect(_keys(tester)['B'], LetterStatus.correct);
  });

  testWidgets("fermer l'écran pendant l'animation ne plante pas",
      (tester) async {
    await _pumpGame(tester, 'BARBE');

    await _type(tester, 'SELON');
    await tester.tap(find.text('ENTRER'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
