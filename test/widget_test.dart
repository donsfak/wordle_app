import 'dart:math';

import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/app/app.dart';
import 'package:wordle/wordle/wordle.dart';

const _unknownWord = 'Mot non présent dans la liste !';

Future<void> _pumpApp(WidgetTester tester) async {
  // Taille d'un téléphone, plutôt que la fenêtre de test par défaut (800x600)
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const App());
}

Future<void> _type(WidgetTester tester, String letters) async {
  for (final letter in letters.split('')) {
    await tester.tap(find.widgetWithText(ElevatedButton, letter));
  }
  await tester.pump();
}

List<Word> _board(WidgetTester tester) =>
    tester.widget<Board>(find.byType(Board)).board;

Finder _onBoard(String letter) =>
    find.descendant(of: find.byType(Board), matching: find.text(letter));

void main() {
  testWidgets('affiche une grille vide de 6 x 5 et le clavier', (tester) async {
    await _pumpApp(tester);

    expect(find.text('WORDLE'), findsOneWidget);
    expect(find.byType(FlipCard), findsNWidgets(30));
    // 26 lettres, ENTRER et DEL.
    expect(find.byType(ElevatedButton), findsNWidgets(28));
    expect(_board(tester).map((w) => w.letters.length), List.filled(6, 5));
    expect(_board(tester).map((w) => w.wordString), everyElement(isEmpty));
  });

  testWidgets('ENTRER tient sur une ligne, même sur un petit téléphone',
      (tester) async {
    await _pumpApp(tester);

    for (final width in [412.0, 360.0, 320.0]) {
      tester.view.physicalSize = Size(width, 915);
      await tester.pump();
      expect(tester.getSize(find.text('ENTRER')).height,
          tester.getSize(find.text('Q')).height,
          reason: 'largeur $width');
    }
  });

  testWidgets('les touches écrivent dans la grille et DEL efface',
      (tester) async {
    await _pumpApp(tester);

    await _type(tester, 'AB');
    expect(_onBoard('A'), findsWidgets);
    expect(_onBoard('B'), findsWidgets);
    expect(_board(tester).first.wordString, 'AB');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(_onBoard('A'), findsWidgets);
    expect(_onBoard('B'), findsNothing);
  });

  testWidgets('ENTRER ne fait rien sur un mot incomplet', (tester) async {
    await _pumpApp(tester);

    for (final letters in ['', 'ABZZ']) {
      await _type(tester, letters);
      await tester.tap(find.text('ENTRER'));
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      expect(_board(tester).first.wordString, letters);
    }

    // La saisie continue normalement.
    await _type(tester, 'X');
    expect(_board(tester).first.wordString, 'ABZZX');
  });

  testWidgets('accepte un mot courant absent des solutions', (tester) async {
    expect(wordList, isNot(contains('chats')));
    await _pumpApp(tester);

    await _type(tester, 'CHATS');
    await tester.tap(find.text('ENTRER'));
    await tester.pump();
    expect(find.text(_unknownWord), findsNothing);
    // Le mot est évalué : ses lettres ont un statut
    expect(_board(tester).first.letters.map((l) => l.status),
        everyElement(isNot(LetterStatus.initial)));

    // Laisse finir les délais du retournement (5 x 250 ms + 600 ms)
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  });

  testWidgets('refuse un mot inconnu et le laisse modifiable', (tester) async {
    await _pumpApp(tester);

    await _type(tester, 'ABZZX');
    await tester.tap(find.text('ENTRER'));
    await tester.pump();
    expect(find.text(_unknownWord), findsOneWidget);

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(_onBoard('X'), findsNothing);
    expect(_onBoard('Z'), findsWidgets);
  });

  testWidgets('un mot refusé secoue sa ligne, et elle seule', (tester) async {
    await _pumpApp(tester);
    double left(int row) =>
        tester.getTopLeft(find.byType(FlipCard).at(row * 5)).dx;
    final start = left(0);

    // Mot accepté : le refus a lieu sur la deuxième ligne
    await _type(tester, 'CHATS');
    await tester.tap(find.text('ENTRER'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    await _type(tester, 'ABZZX');
    // Le deuxième refus vérifie que la secousse peut être rejouée
    for (var refusal = 1; refusal <= 2; refusal++) {
      await tester.tap(find.text('ENTRER'));
      await tester.pump();
      final offsets = <double>[];
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        offsets.add(left(1) - start);
        expect(left(0), start, reason: 'refus $refusal, étape $i');
      }
      expect(offsets.reduce(max), greaterThan(4), reason: 'refus $refusal');
      expect(offsets.reduce(min), lessThan(-4), reason: 'refus $refusal');
      expect(offsets.last, closeTo(0, 0.01), reason: 'refus $refusal');
    }
  });

  testWidgets("les refus répétés n'empilent pas les messages", (tester) async {
    await _pumpApp(tester);

    await _type(tester, 'ABZZX');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('ENTRER'));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_unknownWord), findsOneWidget);

    // Un seul message reste à afficher : 2 s, plus son entrée et sa sortie
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(_unknownWord), findsNothing);
  });
}
