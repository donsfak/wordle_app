// ignore_for_file: avoid_print

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flip_card/flip_card.dart';
import 'package:wordle/wordList.dart';
import 'package:wordle/wordle/data/accents.dart';
import 'package:wordle/wordle/data/accepted_words.dart';
import 'package:wordle/wordle/wordle.dart';

// Le clavier n'a pas d'accents : É se joue E.
// Le Set retire les doublons (tache/tâche).
final List<String> wordList = WordList.map(removeAccents).toSet().toList();

// Par sécurité, une solution reste jouable même si elle manque à acceptedWords.
final Set<String> acceptedGuesses = {...acceptedWords, ...wordList};

/// Tire une solution parmi les mots connus, pas parmi tous les essais acceptés.
String pickSolution(Random random) => wordList[random.nextInt(wordList.length)];

// Taille de la grille non réduite : 5 x 6 tuiles de 60, avec 2 de marge autour
const _boardSize = Size(320, 384);
// Largeur minimale du clavier pour des touches assez larges
const _minKeyboardWidth = 320.0;
// Espaces sous la grille et sous le clavier quand ils sont empilés
const _boardGap = 40.0;
const _bottomGap = 20.0;
// Espace de chaque côté de la grille quand le clavier est à côté
const _sideGap = 8.0;
// Largeur maximale du clavier sous la grille, avant agrandissement : au-delà
// d'un téléphone, il grandit avec la grille au lieu de s'étirer
const _maxKeyboardWidth = 440.0;
// Agrandissement maximal sur tablette, et hauteur laissée libre avant d'agrandir
const _maxGrowth = 1.6;
const _growthMargin = 48.0;

// Énumérons le statut du jeu
enum GameStatus { playing, submitting, lost, won }

class WordleScreen extends StatefulWidget {
  const WordleScreen({super.key, this.solution})
      : assert(solution == null || solution.length == 5);

  /// Impose la solution, pour les tests. Tirée au hasard si elle est absente.
  final String? solution;

  @override
  State<WordleScreen> createState() => _WordleScreenState();
}

// Ajout de 'SingleTickerProviderStateMixin' pour l'AnimationController
class _WordleScreenState extends State<WordleScreen>
    with SingleTickerProviderStateMixin {
  GameStatus _gameStatus = GameStatus.playing;
  // Initialisation du tableau 6x5 avec des lettres vides
  final List<Word> _board = List.generate(
    6,
    (_) => Word(letters: List.generate(5, (_) => Letter.empty())),
  );

  // Clés pour contrôler l'animation de flip de chaque tuile
  final List<List<GlobalKey<FlipCardState>>> _flipCardKeys = List.generate(
    6,
    (_) => List.generate(5, (_) => GlobalKey<FlipCardState>()),
  );

  // Affiche les messages sur la barre de titre
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  // Index de la ligne (mot) actuelle
  int _currentWordIndex = 0;

  // Le mot solution (normalement chargé depuis la liste)
  Word _solution = Word.fromString('DEBUG'); // Mot par défaut, sera écrasé

  // État des lettres sur le clavier
  final Set<Letter> _keyboardLetters = {};

  // Contrôleur pour l'animation de secousse (shake)
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    // Initialisation du contrôleur d'animation
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    // Choix d'un mot solution aléatoire au démarrage
    _initializeGame();
  }

  @override
  void dispose() {
    // Libération des ressources du contrôleur d'animation
    _shakeController.dispose();
    super.dispose();
  }

  void _initializeGame() {
    // Vérifier si wordList n'est pas vide pour éviter une erreur
    if (wordList.isEmpty) {
      print('Erreur: wordList est vide!');
      // Mettre un mot par défaut ou gérer l'erreur autrement
      _solution = Word.fromString('ERROR');
      return;
    }
    // Sélectionne un mot aléatoire depuis la liste
    final solution = widget.solution ?? pickSolution(Random());
    _solution = Word.fromString(removeAccents(solution).toUpperCase());
    // Assurez-vous que le mot solution a 5 lettres (important si wordList est modifiée par erreur)
    if (_solution.letters.length != 5) {
      print(
          'Erreur: Le mot sélectionné "${_solution.wordString}" n\'a pas 5 lettres!');
      // Relancer l'initialisation ou gérer l'erreur
      _initializeGame();
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Utiliser la couleur de fond du thème actuel
    final theme = Theme.of(context);
    final scaffoldColor = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: scaffoldColor, // Appliquer la couleur de fond du thème
      // Ajout d'une AppBar
      // Son propre Scaffold y affiche les messages : en bas de l'écran, ils
      // cacheraient ENTRER et DEL sur un petit écran.
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ScaffoldMessenger(
          key: _messengerKey,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('WORDLE'),
              centerTitle: true,
              // Vous pouvez ajouter des actions ici plus tard (Aide, Stats, Thème)
              // actions: [ ... ],
            ),
          ),
        ),
      ),
      body: Focus(
        autofocus: true,
        // Ni arrêt Tab, ni élément sans nom pour un lecteur d'écran
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _onKeyEvent,
        // Évite l'encoche et les barres du système
        child: SafeArea(child: LayoutBuilder(builder: _buildGame)),
      ),
    );
  }

  /// Place le clavier sous la grille ou à côté, selon ce qui laisse la plus
  /// grande grille. Elle rétrécit au besoin ; le clavier garde sa hauteur.
  /// Sur tablette, les deux grandissent ensemble, une fois la place choisie.
  Widget _buildGame(BuildContext context, BoxConstraints constraints) {
    final board = FittedBox(
      child: Board(
        board: _board,
        flipCardState: _flipCardKeys,
        flipCardKeys: _flipCardKeys,
        shake: _shakeController,
        shakenRow: _currentWordIndex,
      ),
    );
    final keyboard = Keyboard(
      onKeyTapped: _onKeyTapped,
      onDeleteTapped: _onDeleteTapped,
      onEnterTapped: _onEnterTapped,
      letters: _keyboardLetters,
    );

    // Les touches sont moins hautes sur ordinateur, sans marge tactile
    final keyboardHeight =
        Theme.of(context).materialTapTargetSize == MaterialTapTargetSize.padded
            ? 156
            : 108;
    double boardScale(double width, double height) =>
        min(width / _boardSize.width, height / _boardSize.height)
            .clamp(0.0, 1.0);
    final stackedScale = boardScale(constraints.maxWidth,
        constraints.maxHeight - keyboardHeight - _boardGap - _bottomGap);
    final sideScale = boardScale(
        constraints.maxWidth - _minKeyboardWidth - 2 * _sideGap,
        constraints.maxHeight);

    double growth(double width, double height) => min(
            constraints.maxWidth / width,
            constraints.maxHeight / (height + _growthMargin))
        .clamp(1.0, _maxGrowth);

    // Agrandit aussi le texte et la hauteur des touches
    Widget scaledKeyboard(double width, double scale) => SizedBox(
          width: width,
          child: FittedBox(
            child: SizedBox(width: width / scale, child: keyboard),
          ),
        );

    if (sideScale > stackedScale) {
      final scale = growth(_boardSize.width + _minKeyboardWidth + 2 * _sideGap,
          _boardSize.height);
      final boardWidth = _boardSize.width * sideScale * scale;
      return Center(
        child: Row(
          children: [
            const SizedBox(width: _sideGap),
            SizedBox(width: boardWidth, child: board),
            const SizedBox(width: _sideGap),
            Expanded(
              // Sinon le clavier prend toute la hauteur, avec ses touches en haut
              child: UnconstrainedBox(
                constrainedAxis: Axis.horizontal,
                child: scaledKeyboard(
                    constraints.maxWidth - boardWidth - 2 * _sideGap, scale),
              ),
            ),
          ],
        ),
      );
    }
    final scale = growth(_maxKeyboardWidth,
        _boardSize.height + keyboardHeight + _boardGap + _bottomGap);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: SizedBox(width: _boardSize.width * scale, child: board),
          ),
          SizedBox(height: _boardGap * scale),
          scaledKeyboard(
              min(constraints.maxWidth, _maxKeyboardWidth * scale), scale),
          SizedBox(height: _bottomGap * scale),
        ],
      ),
    );
  }

  // Clavier de l'ordinateur : mêmes actions que le clavier affiché
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    // Laisse passer les raccourcis, comme Ctrl+R
    if (event is KeyUpEvent ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final letter = removeAccents(event.character ?? '').toUpperCase();
    if (key == LogicalKeyboardKey.backspace) {
      _onDeleteTapped();
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      // Une touche maintenue ne valide qu'une fois
      if (event is KeyDownEvent) _onEnterTapped();
    } else if (RegExp(r'^[A-Z]$').hasMatch(letter)) {
      if (event is KeyDownEvent) _onKeyTapped(letter);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // Logique pour taper une lettre
  void _onKeyTapped(String val) {
    if (_gameStatus == GameStatus.playing) {
      setState(() {
        // Assurez-vous que addLetter gère la limite de 5 lettres
        _board[_currentWordIndex].addLetter(val);
      });
    }
  }

  // Logique pour supprimer une lettre
  void _onDeleteTapped() {
    if (_gameStatus == GameStatus.playing) {
      setState(() {
        _board[_currentWordIndex].removeLetter();
      });
    }
  }

  // Logique pour soumettre un mot
  Future<void> _onEnterTapped() async {
    // Ne rien faire si le jeu n'est pas en cours ou si le mot n'est pas complet.
    // letters contient toujours 5 cases, même vides : on compte donc wordString.
    if (_gameStatus != GameStatus.playing ||
        _board[_currentWordIndex].wordString.length != 5) {
      return;
    }

    // Liste plus large que celle des solutions
    if (!acceptedGuesses
        .contains(_board[_currentWordIndex].wordString.toLowerCase())) {
      _showSnackBar('Mot non présent dans la liste !');
      _shakeController.forward(from: 0.0);
      return;
    }

    setState(() {
      _gameStatus = GameStatus
          .submitting; // Bloque les saisies pendant la soumission/animation
    });

    final Word currentWord = _board[_currentWordIndex];
    final List<Letter> updatedLetters = currentWord.evaluate(_solution).letters;

    // Mettre à jour le board avec les statuts corrigés AVANT l'animation
    setState(() {
      _board[_currentWordIndex] = Word(letters: updatedLetters);
    });

    // Animation de Flip : retourner les cartes une par une avec un délai (boucle sur 5 lettres)
    for (int i = 0; i < 5; i++) {
      await Future.delayed(
          const Duration(milliseconds: 250)); // Délai entre chaque flip
      // Vérifier si la clé existe et si la carte n'est pas déjà retournée (frontside)
      if (_flipCardKeys[_currentWordIndex][i].currentState != null &&
          _flipCardKeys[_currentWordIndex][i].currentState!.isFront) {
        _flipCardKeys[_currentWordIndex][i].currentState?.toggleCard();
      }
    }

    // Attendre la fin des animations de flip avant de vérifier la victoire/défaite
    // (rotation de 500 ms, plus une marge : FlipCard.toggleCard ne s'attend pas)
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return; // Écran fermé pendant l'animation

    // Après l'animation, sinon le clavier dévoile le résultat avant les cartes
    for (int i = 0; i < 5; i++) {
      final Letter currentLetter = currentWord.letters[i];

      // Mettre à jour l'état du clavier
      final keyboardLetter = _keyboardLetters.firstWhere(
        (e) => e.val == currentLetter.val,
        orElse: () =>
            Letter(val: currentLetter.val, status: LetterStatus.initial),
      );

      // Logique de priorité pour la couleur du clavier
      if (updatedLetters[i].status == LetterStatus.correct) {
        _keyboardLetters.remove(keyboardLetter); // Enlève l'ancienne version
        _keyboardLetters.add(updatedLetters[i]); // Ajoute la version 'correct'
      } else if (keyboardLetter.status != LetterStatus.correct &&
          updatedLetters[i].status == LetterStatus.inWord) {
        _keyboardLetters.remove(keyboardLetter);
        _keyboardLetters.add(updatedLetters[i]);
      } else if (keyboardLetter.status == LetterStatus.initial) {
        _keyboardLetters.remove(keyboardLetter);
        _keyboardLetters.add(updatedLetters[i]); // status = notInWord
      }
    }

    _checkIfWinOrLoss();
  }

  // Vérification de victoire ou défaite
  void _checkIfWinOrLoss() {
    final Word currentWord = _board[_currentWordIndex];
    final bool didWin =
        currentWord.letters.every((l) => l.status == LetterStatus.correct);

    if (didWin) {
      setState(() {
        _gameStatus = GameStatus.won;
      });
      _showEndGameDialog(won: true); // Utiliser un dialogue
    } else if (_currentWordIndex == _board.length - 1) {
      // Dernière tentative
      setState(() {
        _gameStatus = GameStatus.lost;
      });
      _showEndGameDialog(won: false); // Utiliser un dialogue
    } else {
      // Passer à la ligne suivante
      setState(() {
        _gameStatus = GameStatus.playing;
        _currentWordIndex++;
      });
    }
  }

  // Afficher un dialogue de fin de partie
  void _showEndGameDialog({required bool won}) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      barrierDismissible: false, // Empêche de fermer en cliquant à côté
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(won ? 'Félicitations !' : 'Dommage !'),
          content: Column(
            mainAxisSize:
                MainAxisSize.min, // Prend la taille minimum nécessaire
            children: [
              Text(won ? 'Vous avez trouvé le mot !' : 'Le mot était :'),
              if (!won)
                Text(
                  _solution
                      .wordString, // Affiche le mot solution en cas de défaite
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              // Ajoutez des statistiques ici si implémenté
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('NOUVELLE PARTIE'),
              onPressed: () {
                Navigator.of(context).pop(); // Ferme le dialogue
                _restart();
              },
            ),
          ],
          backgroundColor: theme
              .colorScheme.surface, // Utilise la couleur de surface du thème
          titleTextStyle: theme.textTheme.headlineSmall,
          contentTextStyle: theme.textTheme.bodyLarge,
        );
      },
    );
  }

  // Redémarrer le jeu
  void _restart() {
    setState(() {
      _gameStatus = GameStatus.playing;
      _currentWordIndex = 0;
      // Réinitialiser le board
      _board.setAll(
          0,
          List.generate(6,
              (_) => Word(letters: List.generate(5, (_) => Letter.empty()))));
      // Réinitialiser l'état du clavier
      _keyboardLetters.clear();
      // Réinitialiser les cartes flip (important si elles ont été retournées)
      for (int i = 0; i < 6; i++) {
        for (int j = 0; j < 5; j++) {
          // Vérifier si la carte est retournée (backside visible) et la remettre à l'endroit
          if (_flipCardKeys[i][j].currentState != null &&
              !_flipCardKeys[i][j].currentState!.isFront) {
            _flipCardKeys[i][j].currentState?.toggleCard();
          }
        }
      }
      // Sélectionner un nouveau mot solution
      _initializeGame();
    });
  }

  void _showSnackBar(String message) {
    // Remplace le message affiché au lieu d'attendre qu'il disparaisse
    _messengerKey.currentState!.clearSnackBars();
    _messengerKey.currentState!.showSnackBar(
      SnackBar(
        // Une seule ligne, sinon le message dépasse la barre de titre
        content: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(message),
          ),
        ),
        duration: const Duration(seconds: 2),
        // ... (action si besoin)
      ),
    );
  }
}
