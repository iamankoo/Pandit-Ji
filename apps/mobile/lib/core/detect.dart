// Which language a typed question is in, so the answer request can say so. It is read from the
// text itself; there is no language switch for the AI. Same rule as the web app.

const _hinglish = {
  'kya',
  'kab',
  'kaise',
  'kyun',
  'kyon',
  'mera',
  'meri',
  'mere',
  'mujhe',
  'hai',
  'hain',
  'hoga',
  'hogi',
  'honge',
  'kaun',
  'kahan',
  'aur',
  'nahi',
  'nahin',
  'shaadi',
  'shadi',
  'naukri',
  'padhai',
  'paisa',
  'rishta',
  'pyaar',
  'pyar',
  'bataiye',
  'batao',
  'kundli',
  'dasha',
  'abhi',
  'kitna',
  'kitni',
  'accha',
  'acha',
  'theek',
  'liye',
  'saal',
  'mahina',
  'wala',
  'wali',
  'raha',
  'rahi',
  'karein', 'karu', 'karun', //
};

String detectLanguage(String text) {
  if (RegExp('[ऀ-ॿ]').hasMatch(text)) return 'HI';
  final words = RegExp(
    '[a-z]+',
  ).allMatches(text.toLowerCase()).map((m) => m[0]!).toList();
  final hits = words.where(_hinglish.contains).length;
  return hits >= 2 || (hits == 1 && words.length <= 4) ? 'HG' : 'EN';
}
