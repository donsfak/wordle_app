// Génère lib/wordle/data/accepted_words.dart à partir du dictionnaire Hunspell
// français (paquet Debian/Ubuntu hunspell-fr-classical, licence MPL 2.0) :
//
//   dart run tool/generate_accepted_words.dart [dossier de fr.aff et fr.dic]
//
// Un fichier .dic contient des racines suivies de codes (« chat/S. »). Le
// fichier .aff dit quel début ou quelle fin chaque code retire et ajoute.
import 'dart:io';

import 'package:wordle/wordle/data/accents.dart';

const _output = 'lib/wordle/data/accepted_words.dart';

// Codes déclarés au début de fr.aff
const _needAffix = '()'; // forme qui n'existe pas seule
const _forbidden = '{}';

// Insultes racistes et homophobes, sans accents, refusées comme essais. Les mots
// qui ont aussi un sens courant (raton, melon, tante) restent acceptés.
const _excluded = {
  'bicot', // Maghrébins
  'boche', 'fritz', // Allemands
  'negre', 'negro', // personnes noires
  'pedes', // homosexuels
  'rital', // Italiens
};

class _Affix {
  _Affix(this.isPrefix, this.strip, this.add, this.flags, String condition)
      : condition = RegExp(isPrefix ? '^(?:$condition)' : '(?:$condition)\$');

  final bool isPrefix;
  final String strip;
  final String add;
  final List<String> flags;
  final RegExp condition;

  String? apply(String word) {
    if (!condition.hasMatch(word)) return null;
    if (isPrefix) {
      return word.startsWith(strip) ? add + word.substring(strip.length) : null;
    }
    return word.endsWith(strip)
        ? word.substring(0, word.length - strip.length) + add
        : null;
  }
}

// « FLAG long » dans fr.aff : chaque code fait deux caractères
List<String> _parseFlags(String flags) =>
    [for (var i = 0; i + 1 < flags.length; i += 2) flags.substring(i, i + 2)];

Map<String, List<_Affix>> _readAffixes(File file) {
  final affixes = <String, List<_Affix>>{};
  for (final line in file.readAsLinesSync()) {
    final parts = line.trim().split(RegExp(r'\s+'));
    // Une ligne de 4 éléments est un en-tête de groupe
    if (!const ['PFX', 'SFX'].contains(parts.first) || parts.length < 5) {
      continue;
    }
    final added = parts[3].split('/');
    affixes.putIfAbsent(parts[1], () => []).add(_Affix(
          parts.first == 'PFX',
          parts[2] == '0' ? '' : parts[2],
          added.first == '0' ? '' : added.first,
          _parseFlags(added.length > 1 ? added[1] : ''),
          parts[4],
        ));
  }
  return affixes;
}

void _addForms(String word, List<String> flags,
    Map<String, List<_Affix>> affixes, Set<String> forms) {
  if (flags.contains(_forbidden)) return;
  if (!flags.contains(_needAffix)) forms.add(word);
  for (final flag in flags) {
    for (final affix in affixes[flag] ?? const <_Affix>[]) {
      final form = affix.apply(word);
      if (form != null) _addForms(form, affix.flags, affixes, forms);
    }
  }
}

void main(List<String> args) {
  final folder = args.isEmpty ? '/usr/share/hunspell' : args.first;
  final affixes = _readAffixes(File('$folder/fr.aff'));
  final forms = <String>{};
  // La première ligne donne le nombre d'entrées
  for (final line in File('$folder/fr.dic').readAsLinesSync().skip(1)) {
    final entry = line.split(RegExp(r'\s')).first.split('/');
    _addForms(entry.first, _parseFlags(entry.length > 1 ? entry[1] : ''),
        affixes, forms);
  }

  final words = forms
      // Une majuscule signale un nom propre ou un sigle
      .where((w) => w == w.toLowerCase())
      .map((w) => removeAccents(w.replaceAll('œ', 'oe').replaceAll('æ', 'ae')))
      .where(RegExp(r'^[a-z]{5}$').hasMatch)
      .toSet()
      .difference(_excluded)
      .toList()
    ..sort();
  if (words.isEmpty) throw StateError('Aucun mot trouvé dans $folder');

  final lines = [
    for (var i = 0; i < words.length; i += 12) words.skip(i).take(12).join(' ')
  ];
  File(_output).writeAsStringSync('''
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
// Mots tirés du dictionnaire orthographique français « classique » 7.0,
// © 2007-2018 contributeurs de Dicollecte, https://grammalecte.net/
//
// Fichier généré par tool/generate_accepted_words.dart : ne pas le modifier à
// la main.

/// Mots de 5 lettres sans accents, acceptés comme essais. Les solutions sont
/// tirées de lib/wordList.dart.
final Set<String> acceptedWords = _words.trim().split(RegExp(r'\\s+')).toSet();

const _words = \'\'\'
${lines.join('\n')}
\'\'\';
''');
  stdout.writeln('${words.length} mots écrits dans $_output');
}
