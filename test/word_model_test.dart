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
}
