/// The Store word / meaning detail page.
///
/// Clean NowssB black glass + pure white word-text card, plain consumer wording,
/// and an obvious Wishlist + Cart + Buy / Open action bar.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/cart_bag.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../data/word_art.dart';
import '../../data/word_backgrounds.dart';
import '../../data/word_photos.dart';
import '../../data/word_posters.dart';
import '../../features/stage_practice/stage_pack.dart';
import '../../theme/tokens.dart';
import '../../widgets/faint_film.dart';
import '../../widgets/routine_deck.dart' show StoreWordTextCard;
import '../poster/poster_kit.dart' show inr;
import 'bag_ui.dart';
import 'store_actions.dart';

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
  final String origin;
  final String rootForm;
  final String line;
  final List<StoreWordLink> related;

  static StoreWordFacts of(String title, String root, {required bool meaning}) {
    final key = WordArt.keyOf(title);
    final parts = root.split('·');
    final origin = parts.first.trim();
    final rootForm = parts.length > 1 ? parts.sublist(1).join('·').trim() : '';
    if (meaning) {
      final allowed = wordStoreKeys();
      MsMeaning? m;
      for (final e in kMsBaseMeanings) {
        if (e.key == key) m = e;
      }
      final cat = m?.category ?? 'Meanings';
      return StoreWordFacts(
        category: cat,
        categorySub: kMsCatSub[cat] ?? 'Word meanings',
        origin: origin,
        rootForm: rootForm,
        line: plainText(kMsWordBlurb[key] ?? kMsCatSub[cat] ?? ''),
        related: [
          for (final e in wordStoreEntries())
            if (e.word.trim().toLowerCase() != key &&
                allowed.contains(e.word.trim().toLowerCase()))
              StoreWordLink(
                word: e.word,
                root: e.root,
                meaning: MsMeaning(
                  word: e.word,
                  key: e.word.trim().toLowerCase(),
                  root: e.root,
                  category: 'Meanings',
                  price: StorePrices.instance.priceFor('meaning:${e.word.trim().toLowerCase()}'),
                  img: '',
                ),
              ),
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
      category: cat?.label ?? 'Words',
      categorySub: cat?.sub ?? 'Listen and practise stage by stage',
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

/// Drops marks the app font cannot draw.
String drawableRoot(String s) => s
    .replaceAll('\u0325', '')
    .replaceAll('\u0329', '')
    .replaceAllMapped(RegExp('[₀-₉]'), (m) => '${m[0]!.codeUnitAt(0) - 0x2080}');

/// The source language in plain words a normal reader knows.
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

const kRecordedStagesLabel = 'Words';
const kRecordedStagesSub = 'Listen and practise stage by stage';

const _kBg = Color(0xFF07090F);
const _kGlass = Color(0x1AFFFFFF);
const _kLine = Color(0x33FFFFFF);
const _kMuted = Color(0xA6FFFFFF);

const kNowssbWordFallback = 'assets/store/nowssb-store-mark.png';

/// Words whose replacement photos were rejected and must never be used.
const kBannedWordPhotos = {'shield', 'honor', 'clan', 'sovereign', 'space'};

List<String> wordPageBackgrounds(String word, [String fallback = kNowssbWordFallback]) {
  final key = WordArt.keyOf(word);
  final out = <String>[];
  void add(String? p) {
    if (p == null || p.isEmpty) return;
    final low = p.toLowerCase();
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

enum StoreWordMode { meaning, listen, practice }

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
  String get _collection =>
      _f.category.isNotEmpty ? _f.category : (widget.meaning ? 'Meanings' : 'Words');

  String get _priceLabel => widget.open ? 'Yours' : inr(widget.price, sku: widget.itemId);

  String get _heroBody {
    final about = widget.about.trim();
    if (about.isEmpty) return _f.line.trim();
    final stop = about.indexOf(RegExp(r'[.!?]'));
    if (stop > 24) return about.substring(0, stop + 1).trim();
    return about;
  }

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
        return ('Hear $_title said clearly',
            'Listen to $_title in the Player, then say it back at your own pace.');
      case StoreWordMode.practice:
        return ('Practise $_title daily',
            'Repeat it in the Player and keep your streak, one word at a time.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              key: const ValueKey('store-word-list'),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 36 + bottomInset),
              children: [
                _topRow(context),
                const SizedBox(height: 18),
                _OriginLabel(_origin.isEmpty ? _collection : _origin),
                const SizedBox(height: 6),
                Text(
                  _title,
                  key: const ValueKey('word-title'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    letterSpacing: -1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.meaning ? 'Meaning Store' : (_pack != null ? '${_pack!.stages.length} stages · Listen and practise' : _collection),
                  style: const TextStyle(color: _kMuted, fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                _modeRow(),
                const SizedBox(height: 16),
                _hero(),
                const SizedBox(height: 16),
                _actionBar(),
                const SizedBox(height: 18),
                _detailCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topRow(BuildContext context) {
    return Row(children: [
      StoreWordCircle(
        key: const ValueKey('word-back'),
        icon: Icons.arrow_back_rounded,
        label: 'Back',
        onTap: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Text(
          'NowssB Store',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(width: 8),
      const StoreBagBar(),
    ]);
  }

  Widget _modeRow() {
    const modes = [
      (StoreWordMode.meaning, 'Meaning', Icons.menu_book_rounded),
      (StoreWordMode.listen, 'Listen', Icons.graphic_eq_rounded),
      (StoreWordMode.practice, 'Practice', Icons.self_improvement_rounded),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final m in modes)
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
      ],
    );
  }

  Widget _hero() {
    final (head, body) = _panel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xCC14161E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _kLine, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StoreWordTextCard(
            word: _title,
            subtitle: widget.meaning ? 'Meaning' : null,
            height: 200,
            radius: 18,
            fontSize: 40,
          ),
          const SizedBox(height: 16),
          Text(
            head,
            key: const ValueKey('word-hero-title'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              if (_origin.isNotEmpty) _Stat(icon: Icons.public_rounded, label: _origin),
              if (_letters > 0) _Stat(icon: Icons.text_fields_rounded, label: '$_letters letters'),
              const _Stat(icon: Icons.all_inclusive_rounded, label: 'Forever'),
            ],
          ),
        ],
      ),
    );
  }

  /// Clear, non-overlapping action bar for Wishlist, Cart, and Buy / Open.
  Widget _actionBar() {
    return ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) {
        final it = widget.item();
        final wished = CartBag.instance.inWish(it.id);
        final inCart = CartBag.instance.inCart(it.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _GlassActionButton(
                    key: const ValueKey('word-wish'),
                    icon: wished ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    label: wished ? 'Saved' : 'Wishlist',
                    active: wished,
                    onTap: () {
                      AppHaptics.selection();
                      if (wished) {
                        CartBag.instance.removeWishlist(it.id);
                      } else {
                        CartBag.instance.addWishlist(it);
                        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                          SnackBar(
                            content: Text('Saved ${it.title} to wishlist'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
                if (!widget.open) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GlassActionButton(
                      key: widget.cartKey,
                      icon: inCart ? Icons.check_rounded : Icons.shopping_cart_outlined,
                      label: inCart ? 'In Cart' : 'Add to Cart',
                      active: inCart,
                      onTap: () {
                        AppHaptics.selection();
                        widget.onAddToCart();
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            GestureDetector(
              key: const ValueKey('word-buy'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.selection();
                if (widget.open) {
                  widget.onOpenOwned();
                } else {
                  widget.onBuy();
                }
              },
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.open ? Icons.play_arrow_rounded : Icons.shopping_bag_outlined,
                      size: 19,
                      color: const Color(0xFF0A0C12),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.open ? 'Yours · Open in Library' : 'Buy Now · $_priceLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF0A0C12),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detailCard() {
    return Container(
      key: const ValueKey('word-detail-card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xCC14161E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _kLine, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OriginLabel(_origin.isEmpty ? _collection : _origin),
          const SizedBox(height: 6),
          Text(
            widget.meaning ? 'Discover what $_title means' : 'Discover the sound of $_title',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.15,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SmallPill(icon: Icons.sell_outlined, label: _priceLabel),
              const _SmallPill(icon: Icons.all_inclusive_rounded, label: 'Owned forever'),
              _SmallPill(
                icon: Icons.collections_bookmark_outlined,
                label: widget.meaning ? 'Meaning' : _collection,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.about,
            style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 13.5, height: 1.5),
          ),
          const SizedBox(height: 12),
          for (final h in widget.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.check_rounded, size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      h,
                      style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xCCFFFFFF)),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          _buyCard(),
        ],
      ),
    );
  }

  Widget _buyCard() {
    return Container(
      key: const ValueKey('word-buy-card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x8C000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 52,
                child: StoreWordTextCard(
                  word: _title,
                  radius: 12,
                  fontSize: 13,
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.meaning ? 'NowssB Store · Meaning' : 'NowssB Store · $_collection',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _kMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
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
                label: widget.open ? 'Open' : 'Buy Now',
                onTap: widget.open ? widget.onOpenOwned : widget.onBuy,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  const _GlassActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? Colors.white : _kGlass,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: active ? Colors.white : _kLine),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: active ? const Color(0xFF0A0C12) : Colors.white),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? const Color(0xFF0A0C12) : Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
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
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Color(0xB3FFFFFF),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : _kGlass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? Colors.white : _kLine),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: selected ? const Color(0xFF0A0C12) : Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF0A0C12) : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xCCFFFFFF)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: _kGlass,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: _kLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _WhitePill extends StatelessWidget {
  const _WhitePill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Color(0xFF0A0C12), fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class StoreWordCircle extends StatelessWidget {
  const StoreWordCircle({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.light = false,
    this.size = 42,
  });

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

class StoreWordStar extends StatelessWidget {
  const StoreWordStar({
    super.key,
    required this.item,
    this.size = 40,
    this.onDark = true,
    this.badge = false,
  });

  final BagItem Function() item;
  final double size;
  final bool onDark;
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
                color: badge || on ? Colors.white : _kGlass,
                shape: BoxShape.circle,
                border: Border.all(color: badge || on ? Colors.white : _kLine),
              ),
              child: Icon(
                on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: size * 0.46,
                color: badge || on ? NwsbColors.ink : Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}

BagItem storeWordLinkItem(StoreWordLink l) => l.meaning != null
    ? meaningBagItem(
        word: l.word,
        root: l.root,
        img: kNowssbWordFallback,
        price: StorePrices.instance.priceFor(l.id),
      )
    : wordBagItem(
        name: l.title,
        root: l.root,
        img: kNowssbWordFallback,
        price: StorePrices.instance.priceFor(l.id),
      );
