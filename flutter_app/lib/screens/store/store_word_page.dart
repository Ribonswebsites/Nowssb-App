/// The Store word / meaning page, built one-to-one on Ribon's Nov 23
/// reference (an outdoor travel app: "Hi, Morgan", the huge two-line
/// "Nature / Power" title with a tall search pill, a black chip row, a
/// cut-out forest photo with "The Sounds of Nature", three stat items and a
/// "Start Trip" pill over it, a "Popular" list with a dark avatar card and
/// tall photo cards, a detail card with a nested hotel card, and a floating
/// bottom bar) in NowssB's dark glass.
///
///  * "Hi, name" and the coin balance in a white circle (the weather badge).
///  * The word's own photos (or default art) as the full-page background;
///    no background video on this page.
///  * The word's origin in small caps (the flag and country), in plain words.
///  * The word over its collection as the huge title; Wishlist is the tall pill.
///  * Meaning / Listen / Practice chips; the selected one is the white pill.
///  * The word's own photo as a soft cut-out with its headline, a two-line
///    meaning, three stat items and an outlined Add to Cart / Yours pill.
///  * A glass detail card with the price pills and a nested buy card.
///  * A small NowssB Store thumbnail on the origin line, opening the Store.
///  * A stacked practice card of this word and its collection, swipeable,
///    with Begin opening the player on the front word.
///  * "More in <collection>": the dark avatar card and tall photo cards.
///
/// Every action works as before: wishlist, cart, buy or Yours, other words.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, MaskFilter;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/settings.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../data/word_art.dart';
import '../../data/word_backgrounds.dart';
import '../../data/word_photos.dart';
import '../../data/word_origin.dart';
import '../../data/word_posters.dart';
import '../../features/earn/earn_kit.dart' show earnFirstName;
import '../../features/economy/economy_api.dart' show EconomyMirror;
import '../../features/stage_practice/stage_pack.dart';
import '../../shell/tablet.dart' show isTablet;
import '../../theme/tokens.dart';
import '../../shell/nav_shell.dart';
import '../../widgets/faint_film.dart';
import '../../widgets/glass_wrap.dart';
import '../../widgets/nwsb_coin_fly.dart' show NwsbCoinDisc;
import '../../widgets/routine_deck.dart' show StoreWordTextCard;
import '../../widgets/word_practice_stack.dart';
import '../practice_player.dart';
import '../poster/poster_kit.dart' show inr;
import 'bag_ui.dart';
import 'store_actions.dart';
import 'store_cards.dart' show StoreNetImage;
import 'normal_store/normal_store_theme.dart';
import 'normal_store/normal_store_word_detail.dart';

/// The picture a Store word or meaning page shows: an admin-set picture,
/// else the word's practice poster, else its own photograph, else [fallback].
String storeWordPicture(String word, String fallback) {
  final admin = WordArt.instance.imageOf(word);
  if (admin != null && admin.isNotEmpty) return admin;
  return wordPosterFor(word) ?? wordPhotoFor(word) ?? fallback;
}

/// True when [word] has a picture of its own (admin art, poster or photo);
/// false when the page shows the default Store art instead.
bool storeWordHasOwnPicture(String word) {
  final admin = WordArt.instance.imageOf(word);
  return (admin != null && admin.isNotEmpty) || wordPosterFor(word) != null || wordPhotoFor(word) != null;
}

/// One more word for the "More in …" list.
class StoreWordLink {
  const StoreWordLink({required this.word, required this.root, this.meaning});
  final String word;
  final String root;
  final MsMeaning? meaning;
  String get title => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}';
  String get id => meaning != null ? 'meaning:${word.toLowerCase()}' : 'word:${word.toLowerCase()}';
}

/// What the catalogue knows about a word, for the pills and chips.
class StoreWordFacts {
  const StoreWordFacts({
    required this.category,
    required this.categorySub,
    required this.origin,
    required this.rootForm,
    required this.line,
    required this.related,
  });

  final String category;
  final String categorySub;

  /// The source language ("Greek", "Proto-Germanic").
  final String origin;

  /// The old form when the catalogue has one ("erþō"), else ''.
  final String rootForm;

  /// The short line over the picture.
  final String line;
  final List<StoreWordLink> related;

  static StoreWordFacts of(String title, String root, {required bool meaning}) {
    final key = WordArt.keyOf(title);
    final parts = root.split('·');
    final origin = parts.first.trim();
    final rootForm = parts.length > 1 ? parts.sublist(1).join('·').trim() : '';
    if (meaning) {
      MsMeaning? m;
      for (final e in kMsBaseMeanings) {
        if (e.key == key) m = e;
      }
      final cat = m?.category ?? '';
      return StoreWordFacts(
        category: cat,
        categorySub: kMsCatSub[cat] ?? '',
        origin: origin,
        rootForm: rootForm,
        line: plainText(kMsWordBlurb[key] ?? kMsCatSub[cat] ?? ''),
        related: [
          for (final e in kMsBaseMeanings)
            if (e.category == cat && e.key != key) StoreWordLink(word: e.word, root: e.root, meaning: e),
        ],
      );
    }
    RmCategory? cat;
    for (final c in kRmCategories) {
      if (c.id == 'off50') continue;
      if (c.words.any((w) => WordArt.keyOf(w.word) == key)) {
        cat = c;
        break;
      }
    }
    // Teacher-recorded words (client_words.json) are not in a catalogue
    // collection; they sit in their own "Recorded stages" collection.
    if (cat == null && StagePack.forKey(key) != null) {
      return StoreWordFacts(
        category: kRecordedStagesLabel,
        categorySub: kRecordedStagesSub,
        origin: origin,
        rootForm: rootForm,
        line: kRecordedStagesSub,
        related: const [],
      );
    }
    return StoreWordFacts(
      category: cat?.label ?? '',
      categorySub: cat?.sub ?? '',
      origin: origin,
      rootForm: rootForm,
      line: cat?.sub ?? '',
      related: [
        if (cat != null)
          for (final w in cat.words)
            if (WordArt.keyOf(w.word) != key) StoreWordLink(word: w.word, root: w.root),
      ],
    );
  }
}

/// Catalogue copy ported from the website carries HTML entities.
String plainText(String s) => s
    .replaceAll('&rsquo;', '’')
    .replaceAll('&lsquo;', '‘')
    .replaceAll('&mdash;', '—')
    .replaceAll('&amp;', '&');

/// Drops marks the app font cannot draw (the PIE syllabic ring below and
/// subscript laryngeal digits), so a root never shows an empty box.
String drawableRoot(String s) => s
    .replaceAll('\u0325', '')
    .replaceAll('\u0329', '')
    .replaceAllMapped(RegExp('[₀-₉]'), (m) => '${m[0]!.codeUnitAt(0) - 0x2080}');

/// The source language in plain words a normal reader knows: no
/// "Proto-Indo-European" or "Tungus" labels.
String plainOrigin(String origin) {
  final o = drawableRoot(origin).trim();
  switch (o.toLowerCase()) {
    case 'proto-indo-european':
      return 'Ancient roots';
    case 'proto-germanic':
      return 'Old Germanic';
    case 'ancient greek':
      return 'Old Greek';
    case 'tungus':
      return 'Siberian';
    case 'ancient egyptian':
      return 'Old Egyptian';
  }
  return o;
}

/// The picture on the front of a Store word flip card: the word's own
/// photograph, else its concept-art still, else [fallback].
String storeWordFrontPicture(String word, String fallback) {
  final key = WordArt.keyOf(word);
  if (!kBannedWordPhotos.contains(key)) {
    final photo = wordPhotoFor(word);
    if (photo != null && photo.isNotEmpty) return photo;
  }
  final bg = wordBackgroundFor(word);
  if (bg != null && bg.isNotEmpty) return bg;
  return fallback;
}

/// The Store collection for words that ship with the teacher's recordings.
const kRecordedStagesLabel = 'Words';
const kRecordedStagesSub = 'Listen and practise stage by stage';

const _kBg = Color(0xFF07090F);
const _kGlass = Color(0x1AFFFFFF);
const _kLine = Color(0x33FFFFFF);
const _kMuted = Color(0xA6FFFFFF);
const _kDarkCard = Color(0xF20D1312);

/// A word with no picture of its own shows the NowssB Store box.
const kNowssbWordFallback = 'assets/store/nowssb-store-mark.png';

/// Words whose replacement photos were rejected and must never be used.
const kBannedWordPhotos = {'shield', 'honor', 'clan', 'sovereign', 'space'};

/// This word's own pictures for the page background, unique and in order:
/// concept-art still first (when bundled), then admin art, practice poster,
/// then photograph. The five rejected photos and any flag or country picture
/// are skipped. Default art is the fallback when the word has no picture.
List<String> wordPageBackgrounds(String word, [String fallback = kNowssbWordFallback]) {
  final key = WordArt.keyOf(word);
  final out = <String>[];
  void add(String? p) {
    if (p == null || p.isEmpty) return;
    final low = p.toLowerCase();
    // Concept-art in word_backgrounds/ is original and allowed, including
    // for words whose older photographs were rejected.
    if (!low.contains('word_backgrounds/') &&
        kBannedWordPhotos.any((w) => low.contains('/$w.') || low.contains('/$w-'))) {
      return;
    }
    if (low.contains('flag') || low.contains('/country')) return;
    if (!out.contains(p)) out.add(p);
  }
  add(wordBackgroundFor(word));
  if (!kBannedWordPhotos.contains(key)) {
    add(WordArt.instance.imageOf(word));
    add(wordPosterFor(word));
    add(wordPhotoFor(word));
  }
  if (out.isEmpty) add(fallback.isNotEmpty ? fallback : kNowssbWordFallback);
  return out;
}


/// The three chips under the title (the reference's Hiking / Kayaking /
/// Biking): what the panel over the photo talks about.
enum StoreWordMode { meaning, listen, practice }

/// The whole word / meaning page. The caller owns the shopping actions.
class StoreWordScreen extends StatefulWidget {
  const StoreWordScreen({
    super.key,
    required this.title,
    required this.meaning,
    required this.facts,
    required this.picture,
    required this.about,
    required this.highlights,
    required this.open,
    required this.price,
    required this.itemId,
    required this.item,
    required this.cartKey,
    required this.onAddToCart,
    required this.onBuy,
    required this.onOpenOwned,
    required this.onOpenLink,
    required this.onStorePicker,
  });

  final String title;
  final bool meaning;
  final StoreWordFacts facts;
  final String picture;
  final String about;
  final List<String> highlights;

  /// This account can already open it (owned or in its plan).
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final GlobalKey cartKey;
  final VoidCallback onAddToCart;
  final VoidCallback onBuy;
  final VoidCallback onOpenOwned;
  final void Function(StoreWordLink link) onOpenLink;
  final VoidCallback onStorePicker;

  @override
  State<StoreWordScreen> createState() => _StoreWordScreenState();
}

class _StoreWordScreenState extends State<StoreWordScreen> {
  StoreWordMode _mode = StoreWordMode.meaning;

  @override
  void initState() {
    super.initState();
    FaintFilmPause.hold();
  }

  @override
  void dispose() {
    FaintFilmPause.release();
    super.dispose();
  }


  String get _title => widget.title;
  StoreWordFacts get _f => widget.facts;
  int get _letters => _title.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
  String get _origin => plainOrigin(_f.origin);
  String get _collection => _f.category.isNotEmpty ? _f.category : (widget.meaning ? 'Meanings' : 'Words');

  String get _priceLabel => widget.open ? 'Yours' : inr(widget.price, sku: widget.itemId);

  /// The description, unless it is old filler copy. Meanings come from the
  /// client's own data.
  String get _about {
    final a = widget.about.trim();
    final low = a.toLowerCase();
    if (low.contains('vibrational signature') || low.contains('predates its dictionary')) return '';
    return a;
  }

  String get _heroBody {
    final about = widget.about.trim();
    if (about.isEmpty) {
      final line = _f.line.trim();
      return line;
    }
    final stop = about.indexOf(RegExp(r'[.!?]'));
    if (stop > 24) return about.substring(0, stop + 1).trim();
    return about;
  }

  /// The teacher's stage recordings for this word, when the app ships them.
  StagePack? get _pack => widget.meaning ? null : StagePack.forKey(WordArt.keyOf(_title));

  (String, String) get _panel {
    if (_pack case final pack?) {
      final n = pack.stages.length;
      switch (_mode) {
        case StoreWordMode.meaning:
          break;
        case StoreWordMode.listen:
          return ('Hear $_title',
              '$n stages included. Open $_title in the Player, pick a stage and listen.');
        case StoreWordMode.practice:
          return ('Practise $_title in the Player',
              'Pick a stage in the Player, tap Practice, say it back and get a score.');
      }
    }
    switch (_mode) {
      case StoreWordMode.meaning:
        final head = _f.categorySub.isNotEmpty ? _f.categorySub : 'What $_title means';
        return (head, _heroBody);
      case StoreWordMode.listen:
        return ('Hear $_title said right', 'Native pronunciation of $_title, made for you when you open it. Listen first, then say it back.');
      case StoreWordMode.practice:
        return ('Practise $_title daily', 'Repeat it in the player and keep your streak, one word at a time. Yours to keep forever.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isNormalStore(context)) {
      return NormalStoreWordDetailScreen(
        title: widget.title,
        meaning: widget.meaning,
        facts: widget.facts,
        picture: widget.picture,
        about: widget.about,
        open: widget.open,
        price: widget.price,
        itemId: widget.itemId,
        item: widget.item,
        onAddToCart: widget.onAddToCart,
        onBuy: widget.onBuy,
        onOpenOwned: widget.onOpenOwned,
        onOpenLink: widget.onOpenLink,
      );
    }
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: const Color(0xFF07090F),
      body: Stack(children: [
        Positioned.fill(
          child: ColoredBox(color: _kBg),
        ),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                key: const ValueKey('store-word-list'),
                padding: EdgeInsets.fromLTRB(20, 10, 20, 150 + bottomInset),
                children: [
                  _topRow(context),
                  const SizedBox(height: 22),
                  _originRow(context),
                  const SizedBox(height: 6),
                  _titleRow(),
                  const SizedBox(height: 18),
                  _modeRow(),
                  const SizedBox(height: 8),
                  _hero(),
                  const SizedBox(height: 18),
                  _detailCard(),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12 + bottomInset,
          child: Center(child: _navBar(context)),
        ),
      ]),
    );
  }

  // ── phone 1 ──────────────────────────────────────────────────────────────

  Widget _topRow(BuildContext context) {
    final n = earnFirstName();
    return Row(children: [
      StoreWordCircle(
        key: const ValueKey('word-back'),
        icon: Icons.arrow_back_rounded,
        label: 'Back',
        onTap: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          n == null ? 'Hi there' : 'Hi, $n',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      const SizedBox(width: 10),
      const _CoinBadge(),
    ]);
  }

  String get _picture {
    final p = widget.picture.trim();
    return p.isEmpty ? kNowssbWordFallback : p;
  }

  void _openStore(BuildContext context) {
    AppHaptics.selection();
    NavScope.goTo(context, 3);
    // When the shell is not above this route, still leave the word page
    // and land back on the Store.
    if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).maybePop();
    }
  }

  Widget _originRow(BuildContext context) {
    return Row(children: [
      Expanded(child: _OriginLabel(_origin)),
      const SizedBox(width: 10),
      _StoreThumb(onTap: () => _openStore(context)),
    ]);
  }

  List<WordStackEntry> _stackEntries() {
    final seen = <String>{};
    final out = <WordStackEntry>[];
    void add(String word, String photo, String title) {
      final key = word.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) return;
      if (out.length >= 5) return;
      out.add(WordStackEntry(
        word: word,
        photo: photo,
        title: title,
        progress: _stackProgress(word),
        onBegin: () => _beginWord(word),
      ));
    }

    final serif = _f.categorySub.isNotEmpty
        ? _f.categorySub
        : (_collection.isNotEmpty ? _collection : _title);
    add(_title, _picture, serif);
    for (final l in _f.related) {
      add(l.title, storeWordPicture(l.word, kNowssbWordFallback), serif);
    }
    return out;
  }

  String _stackProgress(String word) {
    final key = word.trim().toLowerCase();
    final today = DateTime.now();
    final ymd =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    var done = 0;
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      if ('${s['date'] ?? ''}' != ymd) continue;
      if ('${s['word'] ?? ''}'.trim().toLowerCase() == key) done++;
    }
    return '$done of ${PracticeProgress.dailyPracticeGoal} done';
  }

  Word? _findLibraryWord(String title) {
    final key = title.trim().toLowerCase();
    for (final w in ContentStore.instance.library) {
      if (w.key.toLowerCase() == key || w.word.toLowerCase() == key) return w;
    }
    return null;
  }

  void _beginWord(String title) {
    final found = _findLibraryWord(title);
    final key = title.trim().toLowerCase();
    final word = found ??
        Word(
          key: key,
          word: title,
          deva: '',
          translit: '',
          phonetic: '',
          parts: const [],
          audioMale: '',
          audioFemale: '',
          organ: '',
          origin: _origin,
          benefit: '',
          meaning: widget.about,
          mouthPos: '',
          resonance: '',
          mistake: '',
          tip: '',
          categories: _collection.isEmpty ? const [] : [_collection],
          gender: 'both',
          time: 'any',
          price: widget.price,
          img: _picture,
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(words: [word], title: word.word, showIntro: false),
      ),
    );
  }

  Widget _practiceStack() {
    final items = _stackEntries();
    final label = _collection.isEmpty ? 'PRACTICES' : 'PRACTICES · ${_collection.toUpperCase()}';
    return WordPracticeStack(
      eyebrow: label,
      entries: items,
      height: 400,
    );
  }

  Widget _titleRow() {
    final big = '$_title\n$_collection';
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              big,
              key: const ValueKey('word-title'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 54,
                fontWeight: FontWeight.w800,
                height: 0.96,
                letterSpacing: -1.8,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 14),
      _WishPill(item: widget.item),
    ]);
  }

  Widget _modeRow() {
    const modes = [
      (StoreWordMode.meaning, 'Meaning', Icons.menu_book_rounded),
      (StoreWordMode.listen, 'Listen', Icons.graphic_eq_rounded),
      (StoreWordMode.practice, 'Practice', Icons.self_improvement_rounded),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(children: [
        for (final m in modes) ...[
          _ModeChip(
            key: ValueKey('word-mode-${m.$2.toLowerCase()}'),
            label: m.$2,
            icon: m.$3,
            selected: _mode == m.$1,
            onTap: () {
              if (_mode == m.$1) return;
              AppHaptics.selection();
              setState(() => _mode = m.$1);
            },
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }

  /// The picture on the front of the flip card: the word's own photograph,
  /// else its concept-art still, else its poster, else the Store art.
  String get _frontPicture {
    return storeWordFrontPicture(_title, _picture);
  }

  Widget _hero() {
    final (head, body) = _panel;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StoreWordFlipCard(
        key: const ValueKey('word-flip-card'),
        word: _title,
        front: _frontPicture,
        meaning: widget.meaning,
      ),
      const SizedBox(height: 16),
      Text(head,
          key: const ValueKey('word-hero-title'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
      if (body.trim().isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(body,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 12.5, height: 1.4)),
      ],
      const SizedBox(height: 12),
      Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 6, children: [
        if (_origin.isNotEmpty) _Stat(icon: Icons.public_rounded, label: _origin),
        if (_letters > 0) _Stat(icon: Icons.text_fields_rounded, label: '$_letters letters'),
        const _Stat(icon: Icons.all_inclusive_rounded, label: 'Forever'),
      ]),
      const SizedBox(height: 14),
      _OutlinePill(
        key: widget.cartKey,
        label: widget.open ? 'Yours, open in Library' : 'Add to Cart',
        onTap: widget.open ? widget.onOpenOwned : widget.onAddToCart,
      ),
    ]);
  }

  // ── phone 3: the detail card with the nested buy card ────────────────────

  Widget _detailCard() {
    // Phone 3: photo hero, flag + origin, a large overlapping star badge
    // on the photo, the bold two-line title, chips and the nested card.
    // The coin circle lives only in the page's top row, not here.
    return ClipRRect(
      key: const ValueKey('word-detail-card'),
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xCC14161E),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0x33FFFFFF), width: .6),
        ),
        child: Stack(
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Where this word comes from: a world map with its country marked,
          // then category, country, capital, currency and language.
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: WordOriginMap(origin: wordOriginFor(_title, _origin)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: EdgeInsets.zero,
          child: _OriginLabel(_origin.isEmpty ? _collection : _origin),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: EdgeInsets.zero,
          child: Text(
            widget.meaning ? 'Discover what $_title really means' : 'Discover the sound of $_title',
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.5),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _SmallPill(icon: Icons.sell_outlined, label: _priceLabel),
          const _SmallPill(icon: Icons.all_inclusive_rounded, label: 'Owned forever'),
          _SmallPill(icon: Icons.collections_bookmark_outlined, label: _collection),
        ]),
        const SizedBox(height: 12),
        if (_about.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(_about, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 13.5, height: 1.5)),
          ),
          const SizedBox(height: 10),
        ],
        for (final h in widget.highlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, right: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.check_rounded, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(h, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xCCFFFFFF)))),
            ]),
          ),
        const SizedBox(height: 6),
        _buyCard(),
            ]),
          ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buyCard() {
    return Container(
      key: const ValueKey('word-buy-card'),
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x8C000000),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('NowssB Store · $_collection',
                  maxLines: 2,
                  style: const TextStyle(color: _kMuted, fontSize: 12, height: 1.3)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: _priceLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                TextSpan(
                  text: widget.open ? '  to keep' : ' / forever',
                  style: const TextStyle(color: _kMuted, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ]),
            ),
          ),
          _WhitePill(
            key: const ValueKey('word-buy'),
            label: widget.open ? 'Open' : 'Buy on Google Play',
            onTap: widget.open ? widget.onOpenOwned : widget.onBuy,
          ),
        ]),
      ]),
    );
  }

  // ── phone 2: "Popular" ───────────────────────────────────────────────────

  List<Widget> _more() {
    final links = _f.related.take(6).toList();
    final all = _f.related;
    return [
      const SizedBox(height: 30),
      Row(children: [
        StoreWordCircle(
          key: const ValueKey('word-more-back'),
          icon: Icons.arrow_back_rounded,
          label: 'Back',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const Spacer(),
        StoreWordCircle(
          icon: Icons.tune_rounded,
          label: 'All stores',
          onTap: widget.onStorePicker,
        ),
        const SizedBox(width: 8),
        StoreWordStar(item: widget.item, size: 40, onDark: false),
      ]),
      const SizedBox(height: 10),
      Text('More in\n$_collection',
          key: const ValueKey('word-more-title'),
          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800, height: 0.96, letterSpacing: -1.6)),
      const SizedBox(height: 16),
      Container(
        key: const ValueKey('word-more-card'),
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: _kDarkCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x26FFFFFF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _OriginLabel('${all.length + 1} ${widget.meaning ? 'meanings' : 'words'}'),
                const SizedBox(height: 6),
                Text(_f.categorySub.isNotEmpty ? _f.categorySub : 'The $_collection collection',
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25)),
                const SizedBox(height: 12),
                _Faces(links: all),
              ]),
            ),
            const SizedBox(width: 12),
            StoreWordCircle(
              key: const ValueKey('word-more-next'),
              icon: Icons.arrow_forward_rounded,
              label: 'Open ${links.first.title}',
              light: true,
              size: 46,
              onTap: () => widget.onOpenLink(links.first),
            ),
          ]),
        ]),
      ),
      if (links.isNotEmpty) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: links.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _SmallPill(icon: Icons.menu_book_outlined, label: links[i].title),
          ),
        ),
      ],
      const SizedBox(height: 16),
      _MoreCarousel(links: links, onOpen: widget.onOpenLink),
    ];
  }

  Widget _navBar(BuildContext context) {
    Widget item(String key, IconData icon, String label, VoidCallback? onTap, {bool active = false}) {
      return Semantics(
        button: true,
        selected: active,
        label: label,
        child: GestureDetector(
          key: ValueKey('word-nav-$key'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null
              ? null
              : () {
                  AppHaptics.selection();
                  onTap();
                },
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 22, color: active ? NwsbColors.ink : const Color(0xCCFFFFFF)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xF20B0B10),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x2EFFFFFF)),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        item('store', Icons.storefront_rounded, 'Store', () => Navigator.of(context).maybePop()),
        const SizedBox(width: 6),
        item('word', Icons.graphic_eq_rounded, _title, null, active: true),
        const SizedBox(width: 6),
        item('wishlist', Icons.favorite_border_rounded, 'Wishlist', () => showBagSheet(context, BagKind.wishlist)),
        const SizedBox(width: 6),
        item('cart', Icons.shopping_bag_outlined, 'Cart', () => showBagSheet(context, BagKind.cart)),
        const SizedBox(width: 6),
        item('stores', Icons.grid_view_rounded, 'All stores', widget.onStorePicker),
      ]),
    );
  }
}

/// Small NowssB Store box on the origin line. Tapping it opens the Store.
class _StoreThumb extends StatelessWidget {
  const _StoreThumb({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open the Store',
      child: GestureDetector(
        key: const ValueKey('word-store-mark'),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x66FFFFFF), width: 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              'assets/home/nowssb-store.webp',
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              semanticLabel: 'NowssB Store',
              errorBuilder: (_, __, ___) => Image.asset(
                kNowssbWordFallback,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OriginLabel extends StatelessWidget {
  const _OriginLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox(height: 14);
    return Row(children: [
      Container(
        width: 15,
        height: 10,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: const LinearGradient(colors: [Color(0xFFE8D5A3), Color(0xFFC8A96E)]),
        ),
      ),
      const SizedBox(width: 7),
      Flexible(
        child: Text(text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
      ),
    ]);
  }
}

/// The coin balance in a white circle (the reference's weather badge).
class _CoinBadge extends StatelessWidget {
  const _CoinBadge();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: EconomyMirror.instance,
      builder: (context, _) {
        final c = EconomyMirror.instance.coins;
        return Semantics(
          label: '$c NowssB coins',
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Color(0xF2FFFFFF), shape: BoxShape.circle),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const NwsbCoinDisc(size: 22),
              const Text('Coins', style: TextStyle(color: Color(0xB316141C), fontSize: 8, fontWeight: FontWeight.w600, height: 1.1)),
              Text('$c', style: const TextStyle(color: NwsbColors.ink, fontSize: 13, fontWeight: FontWeight.w800, height: 1.05)),
            ]),
          ),
        );
      },
    );
  }
}

/// A round glass button (back, arrow): the reference's circles.
class StoreWordCircle extends StatelessWidget {
  const StoreWordCircle({super.key, required this.icon, required this.label, required this.onTap, this.light = false, this.size = 40});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool light;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: light ? Colors.white : _kGlass,
            borderRadius: BorderRadius.circular(size / 2),
            border: Border.all(color: light ? Colors.white : _kLine),
          ),
          child: Icon(icon, size: size * 0.46, color: light ? NwsbColors.ink : Colors.white),
        ),
      ),
    );
  }
}

/// The tall pill beside the title (the reference's search pill): Wishlist.
class _WishPill extends StatelessWidget {
  const _WishPill({required this.item});
  final BagItem Function() item;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) {
        final it = item();
        final on = CartBag.instance.inWish(it.id);
        return Semantics(
          button: true,
          toggled: on,
          label: on ? 'Remove ${it.title} from wishlist' : 'Wishlist',
          child: GestureDetector(
            key: const ValueKey('word-wish'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppHaptics.selection();
              if (on) {
                CartBag.instance.removeWishlist(it.id);
              } else {
                CartBag.instance.addWishlist(it);
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
                  content: Text('Saved ${it.title} to wishlist'),
                  behavior: SnackBarBehavior.floating,
                ));
              }
            },
            child: Container(
              width: 54,
              height: 96,
              decoration: BoxDecoration(
                color: on ? Colors.white : _kGlass,
                borderRadius: BorderRadius.circular(27),
                border: Border.all(color: on ? Colors.white : _kLine, width: 1.2),
              ),
              child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 24, color: on ? NwsbColors.ink : Colors.white),
            ),
          ),
        );
      },
    );
  }
}

/// One of the three chips: the selected one is the white pill (the
/// reference's black "Hiking" pill), the others plain text with an icon.
class _ModeChip extends StatelessWidget {
  const _ModeChip({super.key, required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? NwsbColors.ink : const Color(0xD9FFFFFF);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

/// A tiny stat item over the photo ("7 days", "10 km", "8/10").
class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Colors.white),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
    ]);
  }
}

/// The outlined pill over the photo (the reference's "Start Trip").
class _OutlinePill extends StatelessWidget {
  const _OutlinePill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xF2FFFFFF), width: 1.8),
              ),
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A solid white pill button (the nested card's action).
class _WhitePill extends StatelessWidget {
  const _WhitePill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
          child: Text(label, style: const TextStyle(color: NwsbColors.ink, fontSize: 13, fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }
}

/// A small glass pill (the reference's date pills).
class _SmallPill extends StatelessWidget {
  const _SmallPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _kGlass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: const Color(0xCCFFFFFF)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Three overlapping word photos and "+N" (the reference's avatar stack).
class _Faces extends StatelessWidget {
  const _Faces({required this.links});
  final List<StoreWordLink> links;

  @override
  Widget build(BuildContext context) {
    final show = links.take(3).toList();
    final rest = links.length - show.length;
    return Row(children: [
      SizedBox(
        width: 30.0 + 20 * (show.length - 1),
        height: 30,
        child: Stack(children: [
          for (var i = 0; i < show.length; i++)
            Positioned(
              left: 20.0 * i,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: _kDarkCard, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: StoreNetImage(url: storeWordPicture(show[i].word, kNowssbWordFallback)),
                ),
              ),
            ),
        ]),
      ),
      if (rest > 0) ...[
        const SizedBox(width: 8),
        Text('+$rest', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    ]);
  }
}

BagItem storeWordLinkItem(StoreWordLink l) {
  final m = l.meaning;
  final pic = storeWordPicture(l.word, kNowssbWordFallback);
  if (m != null) return meaningBagItem(word: m.word, root: m.root, img: pic, price: m.price);
  return wordBagItem(name: l.title, root: l.root, img: pic, price: StorePrices.instance.priceFor(l.id));
}

/// Sideways overlapping carousel of tall photo cards, like the reference's
/// Popular list — the next card peeks from the right.
class _MoreCarousel extends StatefulWidget {
  const _MoreCarousel({required this.links, required this.onOpen});
  final List<StoreWordLink> links;
  final ValueChanged<StoreWordLink> onOpen;

  @override
  State<_MoreCarousel> createState() => _MoreCarouselState();
}

class _MoreCarouselState extends State<_MoreCarousel> {
  late final PageController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(viewportFraction: 0.78);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final links = widget.links;
    if (links.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const ValueKey('word-more-carousel'),
      height: 340,
      child: PageView.builder(
        controller: _ctrl,
        padEnds: false,
        itemCount: links.length,
        itemBuilder: (context, i) {
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              var page = 0.0;
              if (_ctrl.hasClients && _ctrl.position.haveDimensions) {
                page = _ctrl.page ?? _ctrl.initialPage.toDouble();
              }
              final dist = (i - page).abs();
              final scale = 1 - (dist * 0.06).clamp(0.0, 0.1);
              return Transform.scale(
                scale: scale,
                alignment: Alignment.centerLeft,
                child: child,
              );
            },
            child: Padding(
              padding: EdgeInsets.only(right: i == links.length - 1 ? 0 : 12),
              child: _PhotoCard(link: links[i], onOpen: () => widget.onOpen(links[i])),
            ),
          );
        },
      ),
    );
  }
}

/// A tall photo card in "More in …" (the reference's forest card): the
/// photo with the word over it, a star in the corner and chips on the photo.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.link, required this.onOpen});
  final StoreWordLink link;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = link;
    final origin = plainOrigin(l.root.split('·').first.trim());
    final letters = l.word.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
    return Semantics(
      button: true,
      label: 'Open ${l.title}',
      child: GestureDetector(
        key: ValueKey('word-more-${l.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          onOpen();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(fit: StackFit.expand, children: [
            StoreNetImage(url: storeWordPicture(l.word, kNowssbWordFallback)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .4, 1],
                  colors: [Color(0x33000000), Color(0x00000000), Color(0xE0000000)],
                ),
              ),
            ),
            Positioned(right: 12, top: 12, child: StoreWordStar(item: () => storeWordLinkItem(l), size: 38)),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                _OriginLabel(origin),
                const SizedBox(height: 4),
                Text(l.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.4)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  ListenableBuilder(
                    listenable: StorePrices.instance,
                    builder: (_, __) => _SmallPill(
                      icon: Icons.sell_outlined,
                      label: inr(l.meaning != null ? StorePrices.instance.priceFor(l.id, shown: l.meaning!.price) : StorePrices.instance.priceFor(l.id), sku: l.id),
                    ),
                  ),
                  if (letters > 0) _SmallPill(icon: Icons.text_fields_rounded, label: '$letters letters'),
                  const _SmallPill(icon: Icons.all_inclusive_rounded, label: 'Owned forever'),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The favourite star: on when the item is on the wishlist. Tapping it adds
/// or removes it (one selection haptic, on the tap only).
class StoreWordStar extends StatelessWidget {
  const StoreWordStar({super.key, required this.item, this.size = 40, this.onDark = true, this.badge = false});
  final BagItem Function() item;
  final double size;
  final bool onDark;
  /// Large overlapping white star badge (phone 3), never gold.
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) {
        final it = item();
        final on = CartBag.instance.inWish(it.id);
        return Semantics(
          button: true,
          toggled: on,
          label: on ? 'Remove ${it.title} from wishlist' : 'Save ${it.title} to wishlist',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppHaptics.selection();
              if (on) {
                CartBag.instance.removeWishlist(it.id);
              } else {
                CartBag.instance.addWishlist(it);
              }
            },
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: badge ? const Color(0xF2FFFFFF) : (on ? Colors.white : (onDark ? const Color(0x59000000) : const Color(0x24FFFFFF))),
                borderRadius: BorderRadius.circular(size / 2),
                border: Border.all(color: badge || on ? Colors.white : const Color(0x40FFFFFF), width: badge ? 1.5 : 1),
                boxShadow: badge
                    ? const [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 6))]
                    : null,
              ),
              child: Icon(
                badge || on ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size * (badge ? 0.5 : 0.52),
                color: badge || on ? NwsbColors.ink : Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}


/// Soft-edged oval hole in the page colour, so the hero photo reads as a
/// misty circular cut-out even when a shader mask cannot punch through
/// the picture widget.
class _MistyVignettePainter extends CustomPainter {
  const _MistyVignettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, Paint()..color = const Color(0xF207090F));
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: size.shortestSide * 0.92,
      height: size.shortestSide * 0.98,
    );
    canvas.drawOval(
      oval,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36)
        ..color = const Color(0xFFFFFFFF),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full-page background: this word's own photos, slowly crossfading when
/// it has more than one, or the default Store art when it has none.
/// Holds still when motion is Still, without changing that setting.
class _WordBackdrop extends StatefulWidget {
  const _WordBackdrop({required this.urls});
  final List<String> urls;

  @override
  State<_WordBackdrop> createState() => _WordBackdropState();
}

class _WordBackdropState extends State<_WordBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  int _index = 0;
  Timer? _hold;

  List<String> get _urls => widget.urls.isEmpty ? const [kNowssbWordFallback] : widget.urls;

  bool get _moving => Settings.instance.fashionPlus && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    Settings.instance.addListener(_onMotion);
    WidgetsBinding.instance.addPostFrameCallback((_) => _arm());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arm();
  }

  void _onMotion() {
    if (mounted) _arm();
  }

  void _arm() {
    _hold?.cancel();
    if (!mounted || _urls.length < 2 || !_moving) return;
    _hold = Timer(const Duration(seconds: 7), _cross);
  }

  Future<void> _cross() async {
    if (!mounted || _urls.length < 2 || !_moving) return;
    await _fade.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _index = (_index + 1) % _urls.length;
      _fade.value = 0;
    });
    _arm();
  }

  @override
  void dispose() {
    _hold?.cancel();
    Settings.instance.removeListener(_onMotion);
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final urls = _urls;
    final a = urls[_index % urls.length];
    final b = urls[(_index + 1) % urls.length];
    return Stack(fit: StackFit.expand, children: [
      StoreNetImage(url: a, fit: BoxFit.cover),
      if (urls.length > 1)
        FadeTransition(
          opacity: _fade,
          child: StoreNetImage(url: b, fit: BoxFit.cover),
        ),
    ]);
  }
}



/// The Store word flip card. Front: the word's own picture. Tap: it flips
/// to a pure white card with the word in bold black. Tap again: back.
class StoreWordFlipCard extends StatefulWidget {
  const StoreWordFlipCard({
    super.key,
    required this.word,
    required this.front,
    this.meaning = false,
    this.height = 230,
    this.radius = 22,
  });

  final String word;
  final String front;
  final bool meaning;
  final double height;
  final double radius;

  @override
  State<StoreWordFlipCard> createState() => _StoreWordFlipCardState();
}

class _StoreWordFlipCardState extends State<StoreWordFlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  bool _back = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    AppHaptics.selection();
    setState(() => _back = !_back);
    if (_back) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _back ? '${widget.word}, showing the word. Tap to see the picture' : '${widget.word} picture. Tap to flip',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOutCubic.transform(_c.value);
            final angle = t * math.pi;
            final showBack = t >= 0.5;
            final face = showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: KeyedSubtree(
                      key: const ValueKey('word-flip-back'),
                      child: StoreWordTextCard(
                        word: widget.word,
                        subtitle: widget.meaning ? 'Meaning' : null,
                        height: widget.height,
                        radius: widget.radius,
                        fontSize: 44,
                      ),
                    ),
                  )
                : KeyedSubtree(
                    key: const ValueKey('word-flip-front'),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.radius),
                      child: SizedBox(
                        height: widget.height,
                        width: double.infinity,
                        child: Stack(fit: StackFit.expand, children: [
                          const ColoredBox(color: Colors.black),
                          StoreNetImage(url: widget.front, fit: BoxFit.cover),
                        ]),
                      ),
                    ),
                  );
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle),
              child: SizedBox(height: widget.height, child: face),
            );
          },
        ),
      ),
    );
  }
}

/// World map with the word's country marked, over its origin facts.
class WordOriginMap extends StatelessWidget {
  const WordOriginMap({super.key, required this.origin});
  final WordOrigin origin;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, String value, String key) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 17, color: const Color(0xCCFFFFFF)),
            const SizedBox(width: 10),
            SizedBox(
              width: 84,
              child: Text(label, style: const TextStyle(color: _kMuted, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(value,
                  key: ValueKey(key),
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700, height: 1.3)),
            ),
          ]),
        );
    return Container(
      key: const ValueKey('word-origin-map'),
      decoration: BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 180,
          child: CustomPaint(
            painter: _WorldMapPainter(lat: origin.lat, lon: origin.lon, label: origin.country),
            child: const SizedBox.expand(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            row(Icons.category_outlined, 'Category', origin.category, 'origin-category'),
            const Divider(height: 1, color: Color(0x1FFFFFFF)),
            row(Icons.public_rounded, 'Country', origin.country, 'origin-country'),
            const Divider(height: 1, color: Color(0x1FFFFFFF)),
            row(Icons.location_city_rounded, 'Capital', origin.capital, 'origin-capital'),
            const Divider(height: 1, color: Color(0x1FFFFFFF)),
            row(Icons.payments_outlined, 'Currency', origin.currency, 'origin-currency'),
            const Divider(height: 1, color: Color(0x1FFFFFFF)),
            row(Icons.translate_rounded, 'Language', origin.language, 'origin-language'),
          ]),
        ),
      ]),
    );
  }
}

/// Simplified continent outlines on a longitude/latitude grid.
const List<List<double>> _kContinents = [
  // North America
  [-168, 66, -160, 71, -140, 70, -125, 70, -110, 68, -95, 70, -85, 73, -80, 73, -70, 68, -62, 60, -56, 52, -64, 47, -70, 43, -74, 40, -76, 35, -81, 31, -80, 25, -84, 30, -90, 29, -94, 29, -97, 26, -97, 22, -94, 18, -91, 14, -87, 13, -83, 9, -79, 9, -81, 8, -83, 10, -86, 12, -92, 15, -96, 16, -101, 17, -105, 20, -106, 23, -110, 24, -112, 27, -114, 30, -117, 32, -120, 34, -122, 37, -124, 40, -124, 43, -124, 48, -127, 51, -131, 54, -135, 57, -140, 60, -148, 60, -153, 58, -158, 56, -162, 55, -165, 60, -166, 64],
  // Greenland
  [-68, 76, -60, 75, -50, 72, -42, 68, -44, 60, -48, 61, -52, 65, -55, 68, -60, 72, -68, 76],
  // South America
  [-79, 9, -77, 8, -72, 12, -68, 11, -62, 10, -60, 8, -56, 6, -52, 4, -50, 0, -44, -2, -40, -3, -35, -5, -35, -8, -38, -13, -39, -17, -41, -22, -43, -23, -48, -26, -52, -32, -56, -35, -58, -38, -62, -40, -63, -42, -65, -45, -66, -50, -68, -52, -68, -55, -71, -53, -73, -50, -74, -46, -74, -42, -73, -37, -72, -32, -71, -28, -70, -20, -72, -16, -76, -14, -78, -8, -80, -4, -80, 0, -79, 3, -77, 7],
  // Africa
  [-6, 35, 0, 36, 10, 37, 11, 33, 20, 32, 25, 32, 30, 31, 32, 31, 34, 28, 35, 24, 37, 20, 39, 15, 43, 12, 48, 11, 51, 12, 48, 5, 43, 0, 41, -2, 40, -6, 39, -10, 36, -15, 35, -20, 33, -26, 30, -31, 27, -34, 20, -35, 18, -33, 15, -27, 14, -22, 12, -17, 12, -12, 13, -8, 9, -2, 9, 4, 6, 4, 3, 6, -2, 5, -5, 5, -8, 4, -13, 8, -16, 12, -17, 15, -16, 21, -13, 24, -16, 28],
  // Europe
  [-9, 37, -9, 42, -8, 43, -2, 43, -1, 46, -4, 48, -1, 49, 2, 51, 4, 52, 7, 53, 8, 54, 8, 57, 10, 58, 12, 56, 13, 55, 16, 56, 19, 55, 21, 56, 24, 58, 22, 60, 21, 62, 25, 65, 24, 66, 26, 69, 28, 71, 26, 71, 22, 70, 18, 69, 15, 68, 12, 65, 10, 64, 7, 62, 5, 60, 5, 59, 8, 58, 6, 58, 5, 60, 6, 62, 10, 64, 12, 66, 14, 68, 17, 69, 20, 70, 25, 71, 29, 70, 31, 70, 40, 68, 44, 66, 50, 67, 56, 68, 60, 70, 66, 72, 70, 72, 70, 68, 66, 68, 60, 66, 60, 62, 55, 60, 50, 58, 48, 55, 44, 50, 40, 46, 38, 44, 36, 42, 32, 40, 28, 38, 26, 38, 24, 36, 22, 36, 20, 37, 14, 38, 12, 40, 8, 38, 3, 36, 0, 37, -5, 36],
  // Asia
  [27, 36, 30, 40, 36, 42, 40, 43, 44, 40, 48, 38, 50, 30, 48, 28, 44, 26, 40, 24, 36, 28, 34, 31, 35, 33, 36, 36, 40, 38, 44, 40, 48, 42, 52, 43, 56, 44, 60, 44, 62, 40, 60, 36, 56, 27, 52, 25, 48, 30, 52, 27, 57, 25, 58, 22, 62, 22, 66, 25, 68, 23, 70, 21, 72, 20, 73, 16, 76, 10, 77, 8, 80, 6, 80, 10, 82, 14, 85, 20, 87, 21, 89, 22, 92, 21, 92, 18, 94, 16, 96, 16, 98, 10, 98, 8, 100, 13, 102, 12, 104, 10, 105, 9, 106, 11, 107, 14, 109, 16, 109, 20, 106, 21, 108, 19, 109, 21, 112, 22, 114, 23, 118, 24, 120, 28, 122, 31, 122, 34, 120, 37, 122, 39, 124, 40, 126, 37, 128, 35, 129, 37, 128, 40, 130, 42, 132, 43, 135, 44, 138, 46, 140, 48, 142, 50, 142, 54, 138, 54, 135, 52, 135, 48, 140, 46, 135, 44, 132, 43, 131, 46, 135, 48, 138, 52, 141, 54, 140, 58, 142, 59, 150, 59, 156, 60, 160, 60, 163, 62, 170, 66, 180, 68, 180, 70, 170, 70, 160, 72, 150, 72, 140, 74, 130, 73, 120, 74, 110, 76, 100, 77, 90, 76, 80, 73, 70, 72, 66, 72, 60, 70, 55, 68, 50, 67, 44, 66, 40, 68, 36, 64, 34, 60, 30, 56, 27, 50, 28, 44, 38, 40, 36, 36, 36, 32, 40, 27, 36],
  // Japan
  [130, 31, 131, 33, 133, 34, 135, 34, 136, 35, 138, 35, 140, 36, 141, 38, 142, 40, 141, 41, 140, 38, 139, 37, 137, 36, 136, 36, 134, 35, 132, 34, 131, 32],
  [141, 42, 143, 42, 145, 43, 145, 44, 143, 45, 142, 45, 141, 43],
  // British Isles
  [-5, 50, -3, 50.5, 1, 51, 1.5, 52.5, 0, 53.5, -1, 54.5, -2, 56, -3, 58.5, -5, 58.5, -6, 57, -5, 56, -4.5, 55, -3, 54, -3.5, 53, -4.5, 52, -5, 51],
  [-10, 51.5, -6, 52, -6, 54, -7, 55.3, -8.5, 55, -10, 54, -10, 52],
  // Australia
  [114, -22, 113, -26, 115, -32, 118, -34, 122, -34, 126, -32, 130, -32, 134, -33, 136, -35, 138, -35, 140, -38, 144, -38, 147, -38, 150, -37, 151, -34, 153, -30, 153, -27, 151, -24, 146, -19, 145, -15, 143, -12, 142, -11, 140, -17, 136, -12, 132, -12, 130, -14, 128, -14, 125, -14, 122, -18, 118, -20],
  // Madagascar
  [49, -12, 50, -15, 48, -20, 47, -25, 45, -25, 44, -22, 44, -18, 47, -14],
  // New Zealand
  [173, -35, 175, -37, 178, -38, 178, -40, 176, -41, 175, -39],
  [167, -46, 170, -44, 172, -43, 174, -41, 172, -41, 170, -43, 168, -44, 166, -46],
  // Indonesia / SE Asia islands (simple)
  [96, 5, 100, 2, 104, -3, 106, -6, 110, -7, 114, -8, 116, -9, 114, -8, 110, -6, 106, -5, 102, -2, 98, 3],
  [109, 2, 114, 4, 117, 6, 119, 5, 117, 1, 114, -2, 110, -3, 109, 0],
  [119, -2, 121, 1, 125, 1, 124, -2, 122, -5, 120, -5],
  [131, -1, 135, -2, 141, -3, 147, -6, 150, -10, 147, -9, 143, -8, 138, -6, 134, -3],
  [120, 18, 122, 18, 122, 14, 120, 13, 120, 16],
  [124, 12, 126, 9, 126, 6, 124, 6, 123, 8],
];

class _WorldMapPainter extends CustomPainter {
  const _WorldMapPainter({required this.lat, required this.lon, required this.label});
  final double lat;
  final double lon;
  final String label;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0B0E16));
    // Fit the world (lon -170..180, lat 80..-50) into the box.
    const lonMin = -170.0, lonMax = 180.0, latMax = 80.0, latMin = -50.0;
    final sx = size.width / (lonMax - lonMin);
    final sy = size.height / (latMax - latMin);
    final s = math.min(sx, sy);
    final ox = (size.width - (lonMax - lonMin) * s) / 2;
    final oy = (size.height - (latMax - latMin) * s) / 2;
    Offset pt(double lo, double la) => Offset(ox + (lo - lonMin) * s, oy + (latMax - la) * s);

    final grid = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 0.6;
    for (var lo = -150.0; lo <= 180; lo += 30) {
      canvas.drawLine(pt(lo, latMax), pt(lo, latMin), grid);
    }
    for (var la = 60.0; la >= -30; la -= 30) {
      canvas.drawLine(pt(lonMin, la), pt(lonMax, la), grid);
    }

    final fill = Paint()..color = const Color(0xFF3A4152);
    final edge = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (final c in _kContinents) {
      final path = Path();
      for (var i = 0; i + 1 < c.length; i += 2) {
        final p = pt(c[i], c[i + 1]);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
    }

    final m = pt(lon, lat);
    canvas.drawCircle(m, 14, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawCircle(m, 8, Paint()..color = const Color(0x66FFFFFF));
    canvas.drawCircle(m, 4.5, Paint()..color = Colors.white);

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(color: Color(0xFF0A0C12), fontSize: 11, fontWeight: FontWeight.w800, fontFamily: 'Roboto'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var lx = m.dx + 12;
    if (lx + tp.width + 12 > size.width) lx = m.dx - 12 - tp.width - 12;
    var ly = m.dy - tp.height - 10;
    if (ly < 4) ly = m.dy + 10;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(lx, ly, tp.width + 12, tp.height + 6),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white);
    tp.paint(canvas, Offset(lx + 6, ly + 3));
  }

  @override
  bool shouldRepaint(covariant _WorldMapPainter old) =>
      old.lat != lat || old.lon != lon || old.label != label;
}
