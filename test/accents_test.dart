import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/app/app.dart';
import 'package:wordle/wordle/views/wordle_screen.dart';

void main() {
  test('la liste de jeu ne contient ni accent ni doublon', () {
    expect(wordList.where((w) => !RegExp(r'^[a-z]+$').hasMatch(w)), isEmpty);
    expect(wordList.toSet().length, wordList.length);
    expect(wordList, containsAll(['ecole', 'recue', 'voila', 'prete']));
  });

  test('tous les mots de la liste ont 5 lettres', () {
    expect(wordList.where((w) => w.length != 5), isEmpty);
  });

  testWidgets('ECOLE est accepté pour école', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const App());

    for (final key in ['E', 'C', 'O', 'L', 'E', 'ENTRER']) {
      await tester.tap(find.widgetWithText(ElevatedButton, key));
      await tester.pump();
    }
    expect(find.text('Mot non présent dans la liste !'), findsNothing);
    // Laisse finir les délais de l'animation de retournement (5 x 250 ms + 600 ms).
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  });
}
