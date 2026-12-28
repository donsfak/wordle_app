// ignore_for_file: use_super_parameters

import 'dart:math';

import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';
import 'package:wordle/wordle/models/letter_model.dart';
import 'package:wordle/wordle/models/word_model.dart';
import 'package:wordle/wordle/widgets/board_tile.dart';

// Décalage maximal d'une ligne secouée, et nombre d'allers-retours
const _shakeDistance = 8.0;
const _shakeCount = 3;

class Board extends StatelessWidget {
  const Board(
      {super.key,
      required this.board,
      required this.flipCardState,
      required List<List<GlobalKey<FlipCardState>>> flipCardKeys,
      required this.shake,
      required this.shakenRow});

  final List<Word> board;
  final List<List<GlobalKey<FlipCardState>>> flipCardState;

  /// Avancement de la secousse, de 0 à 1.
  final Animation<double> shake;

  /// Ligne que [shake] déplace.
  final int shakenRow;

  // S'amortit et revient à 0, pour que la ligne finisse à sa place
  double get _shakeOffset =>
      _shakeDistance *
      (1 - shake.value) *
      sin(shake.value * _shakeCount * 2 * pi);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: board.asMap().entries.map((entry) {
        int i = entry.key;
        Word word = entry.value;

        final row = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: word.letters.asMap().entries.map((letterEntry) {
            int j = letterEntry.key;
            Letter letter = letterEntry.value;

            return FlipCard(
              key: flipCardState[i][j], // Correction ici
              flipOnTouch: false,
              direction: FlipDirection.VERTICAL,
              // Neutre : la couleur n'apparaît qu'une fois la carte retournée
              front: BoardTile(
                letter: letter.copyWith(status: LetterStatus.initial),
              ),
              back: BoardTile(letter: letter),
            );
          }).toList(),
        );
        return AnimatedBuilder(
          animation: shake,
          child: row,
          builder: (context, child) => Transform.translate(
            offset: Offset(i == shakenRow ? _shakeOffset : 0, 0),
            child: child,
          ),
        );
      }).toList(),
    );
  }
}
