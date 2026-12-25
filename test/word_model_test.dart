import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/wordle/wordle.dart';

Word _wordWith(String typed) {
  final word = Word(letters: List.generate(5, (_) => Letter.empty()));
  typed.split('').forEach(word.addLetter);
  return word;
}

void main() {
  group('removeLetter', () {
    test('efface la dernière lettre saisie', () {
      final word = _wordWith('ABC')..removeLetter();
      expect(word.letters.map((l) => l.val), ['A', 'B', '', '', '']);
    });

    test('efface la dernière lettre d\'un mot complet', () {
      final word = _wordWith('ABCDE')..removeLetter();
      expect(word.letters.map((l) => l.val), ['A', 'B', 'C', 'D', '']);
    });

    test('ne fait rien sur un mot vide', () {
      final word = _wordWith('')..removeLetter();
      expect(word.wordString, '');
      expect(word.letters.length, 5);
    });
  });

  group('evaluate', () {
    // V = bien placée, J = mal placée, G = absente.
    const cases = [
      ('ECOLE', 'BARBE', 'GGGGV'), // le seul E est déjà trouvé
      ('ELLES', 'BARBE', 'JGGGG'), // un seul des deux E est signalé
      ('ECOLE', 'MELEE', 'JGGJV'), // la solution a assez de E pour les deux
      ('ECOLE', 'ECOLE', 'VVVVV'),
      ('FINIR', 'BARBE', 'GGGGJ'),
    ];
    const symbols = {
      LetterStatus.correct: 'V',
      LetterStatus.inWord: 'J',
      LetterStatus.notInWord: 'G',
    };

    for (final (guess, solution, expected) in cases) {
      test('$guess pour $solution donne $expected', () {
        final word = _wordWith(guess);
        final result = word.evaluate(Word.fromString(solution));
        expect(result.letters.map((l) => symbols[l.status]).join(), expected);
        expect(result.wordString, guess);
        expect(word, _wordWith(guess), reason: 'le mot saisi est inchangé');
      });
    }

    test('ignore les statuts d\'une évaluation précédente', () {
      final barbe = Word.fromString('BARBE');
      final word = _wordWith('ECOLE');
      expect(word.evaluate(word).evaluate(barbe), word.evaluate(barbe));
    });
  });
}
