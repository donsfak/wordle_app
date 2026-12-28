# wordle_app

Wordle en français, en Flutter : mots de 5 lettres, 6 essais. Interface en français.

## Commandes
`flutter` est dans `~/development/flutter/bin`. S'il est introuvable :
`export PATH="$PATH:$HOME/development/flutter/bin"`.

- Dépendances : `flutter pub get`
- Analyse : `flutter analyze --no-fatal-infos` (sans l'option, de simples
  « info » font renvoyer 1)
- Tests : `flutter test`, ou `flutter test test/<fichier>_test.dart`
- Format : `dart format lib test`, après `flutter pub get` (sinon des
  fichiers déjà formatés sont modifiés)
- Lancer : `flutter run -d linux`
- Build web : `flutter build web`
- Build Android : `flutter build apk --debug`

Avec Flutter 3.50, ces commandes `flutter` peuvent modifier `pubspec.lock` et
`analysis_options.yaml`. Ne mélange pas ces changements à un autre commit.

## CI
`.github/workflows/ci.yml` lance `flutter pub get`, l'analyse et les tests
ci-dessus sur chaque PR et chaque push sur `main`, avec Flutter 3.50.4. Les
« info », même nouvelles, ne bloquent pas ; un warning, une erreur ou un test en
échec bloque.

Si une commande change ici, change-la aussi dans le workflow. Quand tu changes de
version de Flutter, mets à jour `flutter-version` dans le workflow.

## Architecture
- `lib/wordle/views/wordle_screen.dart` : état et logique de la partie.
- `lib/wordList.dart` : solutions possibles, des mots connus. Chacune doit
  figurer dans `acceptedWords`.
- `lib/wordle/data/accepted_words.dart` : essais acceptés. Fichier
  généré, sous MPL 2.0 : ne le modifie pas à la main, lance
  `dart run tool/generate_accepted_words.dart`.
- Les couleurs des tuiles et des touches dépendent de `LetterStatus` et du thème.
  Elles sont définies dans `lib/app/app_colors.dart`.

## Captures du README
Tout changement visible à l'écran met à jour docs/captures dans la même PR.
Pour les refaire : `flutter test tool/generate_captures.dart`, puis regarde les
images.

## Règles du jeu
- Les accents sont ignorés : É se joue E. Le clavier n'a pas de touche accentuée.
- Compare toujours des mots sans accents, pour la validation, les couleurs et le
  clavier. `toUpperCase()` ne suffit pas : il donne É, pas E.
- Tout mot ajouté à `wordList.dart` doit avoir exactement 5 lettres.
