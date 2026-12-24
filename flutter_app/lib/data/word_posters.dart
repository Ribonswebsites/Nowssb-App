/// Each word's poster, in Ribon's official poster styling (Dec 18, 2026):
/// a pure black square, the word three times in huge bold white capitals,
/// and a silver soundwave ribbon.
///
/// ANANDA, SHAKTI, AAROGYA, PRANA, SOMA, KAPHA and CHANDRA use Ribon's own
/// poster files. Every other word uses a poster generated in that same
/// styling (black, the word three times, silver ribbon), bundled under its
/// key. A word with no bundled poster is drawn live by [WordPosterArt] and
/// is addressed as `word-poster:<WORD>`.
///
/// Every place that shows a word as a picture (Library, Practice, Player,
/// Playlists, home word cards, the mini player) reads [wordPosterPath], so
/// a word never shows a collection banner, a stock photo or an upload.
library;

import 'word_art.dart';

const kWordPosterDir = 'assets/word_posters';
const kWordCutoutDir = 'assets/word_cutouts';

/// Ribon's own poster files.
const kOfficialWordPosters = <String, String>{
  'ananda': 'assets/store/nowssb-store-mark.png',
  'shakti': 'assets/store/nowssb-store-mark.png',
  'aarogya': 'assets/store/nowssb-store-mark.png',
  'prana': 'assets/store/nowssb-store-mark.png',
  'soma': 'assets/store/nowssb-store-mark.png',
  'kapha': 'assets/store/nowssb-store-mark.png',
  'chandra': 'assets/store/nowssb-store-mark.png',
};

/// Words with a bundled poster generated in the official styling.
const kGeneratedPosterKeys = <String>{
  'abudhabi', 'abyss', 'alba', 'america', 'apex', 'archer',
  'arigatou', 'ash', 'aura', 'axiom', 'belief', 'birth',
  'blade', 'blank', 'blessing', 'blood', 'bloom', 'body',
  'breath', 'breathe', 'brother', 'calm', 'cardinal', 'child',
  'cipher', 'clan', 'clarity', 'clean', 'cliff', 'cosmos',
  'crown', 'crystal', 'dark', 'dawn', 'death', 'depth',
  'desert', 'destiny', 'divine', 'dream', 'dusk', 'dust',
  'earth', 'eclipse', 'ego', 'elder', 'energy', 'epoch',
  'eternal', 'faith', 'father', 'fear', 'forest', 'forgive',
  'freedom', 'frost', 'gentle', 'glacier', 'glory', 'glyph',
  'god', 'grace', 'harmony', 'heart', 'heaven', 'holy',
  'honor', 'ice', 'identity', 'infinity', 'ivory', 'joy',
  'jungle', 'karma', 'king', 'konnichiwa', 'kudasai', 'lava',
  'legacy', 'life', 'light', 'love', 'man', 'mantra',
  'memory', 'midnight', 'mind', 'moon', 'mother', 'mountain',
  'namaskar', 'name', 'nebula', 'nexus', 'night', 'noir',
  'obsidian', 'ocean', 'ohayo', 'ojas', 'onyx', 'oracle',
  'orbit', 'peace', 'pearl', 'pitta', 'power', 'prayer',
  'prime', 'pristine', 'pure', 'queen', 'ragazzo', 'rain',
  'ramram', 'raven', 'reef', 'refuge', 'release', 'rift',
  'river', 'rune', 'sacred', 'savanna', 'sea', 'self',
  'serenity', 'shadow', 'shaman', 'shield', 'silence', 'sister',
  'sky', 'smoke', 'snow', 'solace', 'soul', 'sovereign',
  'space', 'spirit', 'star', 'still', 'stone', 'storm',
  'sun', 'surya', 'tejas', 'tender', 'thought', 'thunder',
  'tide', 'time', 'totem', 'tree', 'tribe', 'truth',
  'valley', 'vata', 'vision', 'voice', 'void', 'warrior',
  'washington', 'water', 'white', 'will', 'wind', 'wisdom',
  'woman', 'worship', 'zenith',
};

/// Poster text for keys whose written form has a space.
const kPosterLabels = <String, String>{
  'abudhabi': 'ABU DHABI',
  'ramram': 'RAM RAM',
  'turkmenistanmanat': 'MANAT',
  'nihao': 'NÎ HÂO',
  'xiexie': 'XIE-XIE',
  'daijobu': 'DAIJŌBU',
  'arigatou': 'ARIGATŌ',
  'hao': 'HÂO',
  'more': 'MÔRE',
  'pengyou': 'PÉNGYOU',
};

/// The NowssB poster, when there is no word at all.
const kNowssbPoster = 'assets/store/nowssb-store-mark.png';

/// Prefix of a live-drawn poster path.
const kLivePosterPrefix = 'word-poster:';

/// Every bundled poster, keyed by [WordArt.keyOf].
final Map<String, String> kWordPosters = Map.unmodifiable(<String, String>{
  ...kOfficialWordPosters,
  for (final k in kGeneratedPosterKeys) k: 'assets/store/nowssb-store-mark.png',
});

/// [word]'s transparent-background cutout for official portrait posters,
/// or null for generated posters (which blend cleanly via luminance alpha).
String? wordCutoutPath(String word) {
  final k = WordArt.keyOf(word);
  if (kOfficialWordPosters.containsKey(k)) return 'assets/store/nowssb-store-mark.png';
  return null;
}

/// [word]'s own bundled poster, or null when it has none bundled.
String? wordPosterFor(String word) {
  final k = WordArt.keyOf(word);
  final official = kOfficialWordPosters[k];
  if (official != null) return official;
  if (kGeneratedPosterKeys.contains(k)) return 'assets/store/nowssb-store-mark.png';
  return null;
}

/// The poster for [word]: its bundled poster, else a live-drawn one in the
/// same styling. Never anything but a poster.
String wordPosterPath(String word) {
  final bundled = wordPosterFor(word);
  if (bundled != null) return bundled;
  final text = word.trim().isEmpty ? 'NOWSSB' : word.trim().toUpperCase();
  return '$kLivePosterPrefix$text';
}

/// True for a live-drawn poster path.
bool isLivePoster(String path) => path.startsWith(kLivePosterPrefix);

/// The word a live-drawn poster path shows.
String livePosterWord(String path) => path.substring(kLivePosterPrefix.length);

/// The text printed on [word]'s poster.
String posterTextFor(String word) {
  final k = WordArt.keyOf(word);
  final label = kPosterLabels[k];
  if (label != null) return label;
  final t = word.trim().toUpperCase();
  return t.isEmpty ? 'NOWSSB' : t;
}
