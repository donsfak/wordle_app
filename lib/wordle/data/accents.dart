const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', //
  'ç': 'c',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', //
  'ô': 'o', 'ö': 'o', //
  'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ÿ': 'y',
};

/// Met [word] en minuscules et retire ses accents : « École » donne « ecole ».
String removeAccents(String word) =>
    word.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
