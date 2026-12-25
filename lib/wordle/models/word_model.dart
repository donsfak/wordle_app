import 'package:equatable/equatable.dart';
import 'package:wordle/wordle/models/letter_model.dart';

class Word extends Equatable {
  const Word({required this.letters});

  factory Word.fromString(String word) {
    final letters = word.split('').map((e) => Letter(val: e)).toList();
    return Word(letters: letters);
  }

  final List<Letter> letters;

  String get wordString => letters.map((e) => e.val).join();

  void addLetter(String val) {
    final currentindex = letters.indexWhere((e) => e.val.isEmpty);
    if (currentindex != -1) {
      letters[currentindex] = Letter(val: val);
    }
  }

  void removeLetter() {
    final recentLetterIndex = letters.lastIndexWhere((e) => e.val.isNotEmpty);
    if (recentLetterIndex != -1) {
      letters[recentLetterIndex] = Letter.empty();
    }
  }

  /// Renvoie ce mot avec le statut de chaque lettre par rapport à [solution].
  ///
  /// Une lettre n'est signalée qu'autant de fois qu'elle figure dans la
  /// solution. Les lettres bien placées sont comptées en premier.
  Word evaluate(Word solution) {
    final result = List.of(letters);
    final remaining = solution.letters.map((l) => l.val).toList();

    for (int i = 0; i < result.length; i++) {
      if (result[i].val == solution.letters[i].val) {
        result[i] = result[i].copyWith(status: LetterStatus.correct);
        remaining.remove(result[i].val);
      }
    }
    for (int i = 0; i < result.length; i++) {
      if (result[i].val == solution.letters[i].val) continue;
      final found = remaining.remove(result[i].val);
      result[i] = result[i].copyWith(
          status: found ? LetterStatus.inWord : LetterStatus.notInWord);
    }
    return Word(letters: result);
  }

  @override
  List<Object?> get props => [letters];
}
