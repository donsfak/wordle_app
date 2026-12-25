import 'package:flutter/material.dart';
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

/// Joue [word] et attend la fin de l'animation (6 x 250 ms).
Future<void> _play(WidgetTester tester, String word) async {
  await _type(tester, word);
  await tester.tap(find.text('ENTER'));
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

Future<void> _newGame(WidgetTester tester) async {
  await tester.tap(find.text('NOUVELLE PARTIE'));
  await tester.pumpAndSettle();
}

void main() {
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
}
