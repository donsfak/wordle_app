# Wordle en français

Un Wordle en français, écrit en Flutter : trouve un mot de 5 lettres en 6 essais.

| Partie en cours | Victoire | Défaite | Thème sombre |
|:---:|:---:|:---:|:---:|
| <img src="docs/captures/partie.png" width="200" alt="Grille avec trois essais et leurs couleurs"> | <img src="docs/captures/victoire.png" width="200" alt="Message Félicitations, vous avez trouvé le mot"> | <img src="docs/captures/defaite.png" width="200" alt="Message Dommage, avec le mot à trouver"> | <img src="docs/captures/sombre.png" width="200" alt="Grille avec quatre essais en thème sombre"> |

## Règles du jeu

Compose un mot de 5 lettres avec le clavier affiché à l'écran, puis valide avec ENTER. Le clavier de l'ordinateur n'est pas pris en charge. Chaque lettre prend une couleur :

- **Vert** : la lettre est à la bonne place.
- **Jaune** : la lettre est dans le mot, mais à une autre place.
- **Gris** : la lettre n'est pas dans le mot, ou toutes ses apparitions sont déjà en vert ou en jaune.

Bon à savoir :

- **Les accents sont ignorés** : É se joue E, et « degré » s'écrit DEGRE.
- Un mot absent de la liste (environ 360 mots) est refusé, sans faire perdre d'essai.
- Le thème clair ou sombre suit celui de l'appareil.

## Lancer le jeu

Il faut [Flutter](https://docs.flutter.dev/get-started/install). Le projet est testé avec la version 3.50.

```bash
git clone https://github.com/donsfak/wordle_app.git
cd wordle_app
flutter pub get
flutter run
```

Si plusieurs appareils sont disponibles, `flutter run` demande lequel utiliser. Pour en choisir un directement, ajoute par exemple `-d linux`.

## Compiler

| Plateforme | Commande | Résultat |
|---|---|---|
| Android | `flutter build apk` | `build/app/outputs/flutter-apk/app-release.apk` |
| Web | `flutter build web` | `build/web/` |
| Linux | `flutter build linux` | `build/linux/x64/release/bundle/` |

Pour Android, il faut aussi le SDK Android et un JDK 21 à 26. L'APK est signé avec une clé de debug : il convient pour un essai, pas pour le Play Store.

Les dossiers iOS, macOS et Windows existent, mais ces versions n'ont pas été testées.

## Tester

```bash
flutter test
flutter analyze
```

`flutter analyze` signale quelques remarques « info » déjà connues, mais il ne doit y avoir aucune erreur.

## Organisation du code

| Fichier | Rôle |
|---|---|
| `lib/wordList.dart` | Liste des mots, pour tirer la solution et valider les essais |
| `lib/wordle/views/wordle_screen.dart` | État et déroulement de la partie |
| `lib/wordle/models/` | Lettres, mots et calcul des couleurs |
| `lib/wordle/widgets/` | Grille, tuiles et clavier |
| `lib/wordle/data/accents.dart` | Suppression des accents |
| `lib/app/` | Thèmes et couleurs |
| `test/` | Tests du jeu |

Pour ajouter un mot, écris-le dans `lib/wordList.dart`, avec exactement 5 lettres. Les accents sont acceptés, mais pas œ, æ, le trait d'union ni l'apostrophe. Lance ensuite `flutter test`.

## Licence

Ce projet est sous [licence MIT](LICENSE).
