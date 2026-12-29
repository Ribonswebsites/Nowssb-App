/// Where a Store word comes from: its category, country, capital, currency
/// and language, shown with a small world map on the Store word page
/// (Ribon, Dec 18: "this is from this category … country, capital, currency
/// and language, like Japan … their 10 famous words").
library;

import 'word_art.dart';

class WordOrigin {
  const WordOrigin({
    required this.category,
    required this.country,
    required this.capital,
    required this.currency,
    required this.language,
    required this.lat,
    required this.lon,
  });

  final String category;
  final String country;
  final String capital;
  final String currency;
  final String language;

  /// Where the marker sits on the map.
  final double lat;
  final double lon;
}

class _Place {
  const _Place(this.country, this.capital, this.currency, this.language, this.lat, this.lon);
  final String country, capital, currency, language;
  final double lat, lon;
}

const _japan = _Place('Japan', 'Tokyo', 'Japanese Yen (JPY)', 'Japanese', 36.2, 138.3);
const _indiaSanskrit = _Place('India', 'New Delhi', 'Indian Rupee (INR)', 'Sanskrit', 22.5, 79.0);
const _indiaHindi = _Place('India', 'New Delhi', 'Indian Rupee (INR)', 'Hindi', 27.0, 78.0);
const _indiaMarathi = _Place('India', 'New Delhi', 'Indian Rupee (INR)', 'Marathi', 19.5, 75.7);
const _usa = _Place('United States', 'Washington, D.C.', 'US Dollar (USD)', 'English', 39.0, -98.0);
const _italy = _Place('Italy', 'Rome', 'Euro (EUR)', 'Italian', 42.8, 12.6);
const _uae = _Place('United Arab Emirates', 'Abu Dhabi', 'UAE Dirham (AED)', 'Arabic', 24.3, 54.4);
const _greece = _Place('Greece', 'Athens', 'Euro (EUR)', 'Greek', 39.0, 22.0);
const _france = _Place('France', 'Paris', 'Euro (EUR)', 'French', 46.6, 2.4);
const _uk = _Place('United Kingdom', 'London', 'Pound Sterling (GBP)', 'English', 53.0, -1.8);
const _germany = _Place('Germany', 'Berlin', 'Euro (EUR)', 'German', 51.1, 10.4);
const _norway = _Place('Norway', 'Oslo', 'Norwegian Krone (NOK)', 'Norwegian', 61.5, 9.0);
const _netherlands = _Place('Netherlands', 'Amsterdam', 'Euro (EUR)', 'Dutch', 52.2, 5.3);
const _spain = _Place('Spain', 'Madrid', 'Euro (EUR)', 'Spanish', 40.2, -3.7);
const _bahrain = _Place('Bahrain', 'Manama', 'Bahraini Dinar (BHD)', 'Arabic', 26.0667, 50.5577);
const _saudi = _Place('Saudi Arabia', 'Riyadh', 'Saudi Riyal (SAR)', 'Arabic', 24.0, 45.0);
const _scotland = _Place('Scotland', 'Edinburgh', 'Pound Sterling (GBP)', 'Scottish Gaelic', 56.8, -4.2);
const _canada = _Place('Canada', 'Ottawa', 'Canadian Dollar (CAD)', 'Ojibwe', 50.0, -90.0);
const _russia = _Place('Russia', 'Moscow', 'Russian Ruble (RUB)', 'Tungusic', 60.0, 100.0);
const _azerbaijan = _Place('Azerbaijan', 'Baku', 'Azerbaijani Manat (AZN)', 'Azerbaijani', 40.4093, 49.8671);
const _armenia = _Place('Armenia', 'Yerevan', 'Armenian Dram (AMD)', 'Armenian', 40.0691, 45.0382);
const _eurasia = _Place('Eurasia', 'Eurasian Steppe', 'Various', 'Proto-Indo-European', 48.0, 50.0);
const _portugal = _Place('Portugal', 'Lisbon', 'Euro (EUR)', 'Portuguese', 39.4, -8.2);
const _china = _Place('China', 'Beijing', 'Chinese Yuan (CNY)', 'Chinese', 35.9, 104.2);
const _southAfrica = _Place('South Africa', 'Pretoria', 'South African Rand (ZAR)', 'Afrikaans', -30.6, 22.9);
const _turkmenistan = _Place('Turkmenistan', 'Ashgabat', 'Turkmenistan Manat (TMT)', 'Turkmen', 38.97, 59.56);

/// Words whose language is known from the word itself.
const Map<String, _Place> _byWord = {
  'ohayo': _japan,
  'konnichiwa': _japan,
  'kudasai': _japan,
  'arigatou': _japan,
  'namaskar': _indiaHindi,
  'ramram': _indiaHindi,
  'manat': _azerbaijan,
  'manaat': _azerbaijan,
  'ragazzo': _italy,
  'abudhabi': _uae,
  'america': _usa,
  'armenia': _armenia,
  'bahrain': _bahrain,
  'manama': _bahrain,
  'azerbaijan': _azerbaijan,
  'washington': _usa,
  'aarogya': _indiaSanskrit,
  'prana': _indiaSanskrit,
  'shakti': _indiaSanskrit,
  'ananda': _indiaSanskrit,
  'soma': _indiaSanskrit,
  'tejas': _indiaSanskrit,
  'ojas': _indiaSanskrit,
  'vata': _indiaSanskrit,
  'pitta': _indiaSanskrit,
  'kapha': _indiaSanskrit,
  'surya': _indiaSanskrit,
  'chandra': _indiaSanskrit,
  'karma': _indiaSanskrit,
  'mantra': _indiaSanskrit,
  'jungle': _indiaHindi,
  'lava': _italy,
  'cipher': _saudi,
  'zenith': _saudi,
  'clan': _scotland,
  'totem': _canada,
  'shaman': _russia,
  'alegre': _portugal,
  'bonito': _portugal,
  'cidade': _portugal,
  'comida': _portugal,
  'noits': _portugal,
  'obrigado': _portugal,
  'sempre': _portugal,
  'hao': _china,
  'nihao': _china,
  'pengyou': _china,
  'xiexie': _china,
  'asseblief': _southAfrica,
  'dankie': _southAfrica,
  'more': _southAfrica,
  'turkmenistan': _turkmenistan,
  'ashgabat': _turkmenistan,
  'baku': _azerbaijan,
  'turkmenistanmanat': _turkmenistan,
  'adios': _spain,
  'amigos': _spain,
  'amor': _spain,
  'gracias': _spain,
  'ami': _france,
  'amour': _france,
  'bonjour': _france,
  'merci': _france,
  'oui': _france,
  'amore': _italy,
  'cuore': _italy,
  'felice': _italy,
  'giorno': _italy,
  'graizie': _italy,
  'sogno': _italy,
  'daijobu': _japan,
  'liefde': _netherlands,
  'vriend': _netherlands,
};

/// Source language (the catalogue's origin label) to its home country.
const Map<String, _Place> _byLanguage = {
  'japanese': _japan,
  'azerbaijani': _azerbaijan,
  'armenian': _armenia,
  'sanskrit': _indiaSanskrit,
  'hindi': _indiaHindi,
  'italian': _italy,
  'latin': _italy,
  'greek': _greece,
  'ancient greek': _greece,
  'old greek': _greece,
  'arabic': _saudi,
  'french': _france,
  'old french': _france,
  'english': _uk,
  'old english': _uk,
  'middle english': _uk,
  'proto-germanic': _germany,
  'old germanic': _germany,
  'old norse': _norway,
  'dutch': _netherlands,
  'spanish': _spain,
  'portuguese': _portugal,
  'chinese': _china,
  'afrikaans': _southAfrica,
  'turkmen': _turkmenistan,
  'scottish gaelic': _scotland,
  'ojibwe': _canada,
  'tungus': _russia,
  'siberian': _russia,
  'proto-indo-european': _eurasia,
  'ancient roots': _eurasia,
};

/// The origin facts for [word]. [origin] is the catalogue's source language
/// ("Natural Origin", "Old English", "Sanskrit" …).
WordOrigin wordOriginFor(String word, String origin) {
  final key = WordArt.keyOf(word);
  final place = _byWord[key] ?? _byLanguage[origin.trim().toLowerCase()] ?? _uk;
  final language = place.language;
  return WordOrigin(
    category: '10 Famous Words · $language',
    country: place.country,
    capital: place.capital,
    currency: place.currency,
    language: language,
    lat: place.lat,
    lon: place.lon,
  );
}
