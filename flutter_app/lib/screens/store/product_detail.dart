/// Product detail sheets for Store catalogue items (Word / Meaning / Ebook).
/// Mirrors website rmd-* / ms-detail / ebd layouts without inventing copy.
library;
import 'package:nowssb/widgets/nowssb_icon.dart';
import '../ultra/ultra_detail.dart';
import '../ultra/ultra_kit.dart' show ultraSimpleOn;

import '../../shell/tablet.dart';
import '../../features/stage_practice/stage_pack.dart';
import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store_catalog.dart';
import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/store_prices.dart';
import '../poster/poster_kit.dart' show inr;
import '../reader/reader_book.dart' show ReaderBookScreen, ReaderKind;
import '../../data/word_art.dart';
import '../../widgets/page_shell.dart';
import 'store_routes.dart';
import 'store_select_sheet.dart';
import '../../media/nwsb_video.dart';
import '../../media/video_pool.dart';
import '../../theme/tokens.dart';
import '../../widgets/nwsb_icon.dart';
import '../word_detail.dart';
import 'bag_ui.dart';
import 'store_actions.dart';
import 'store_cards.dart';
import 'normal_store/normal_store_svg.dart';
import 'normal_store/normal_store_theme.dart';
import 'store_word_page.dart';
import '../../admin/template/editable.dart';

void openAtelierWord(
  BuildContext context, {
  required String word,
  required String root,
  required String img,
  bool signature = false,
  num price = 0,
}) {
  final key = word.toLowerCase();
  final found = ContentStore.instance.library
      .where((w) => w.key == key || w.word.toLowerCase() == key)
      .toList();
  // A library word opens straight in Word Detail only when this account can
  // already open it; otherwise the product page with its Buy button.
  // Words that ship with the client's recorded stages always open the Store
  // word page: its "Practice · Stages" card lists the stages and opens
  // Listen → Your turn → Score, and its buy card sells the word when this
  // account does not own it yet.
  final staged = !signature && found.isNotEmpty && StagePack.forWord(found.first) != null;
  final open = !staged && found.isNotEmpty &&
      (signature
          ? Entitlements.instance.canOpenStoreWord(word, signature: true, price: price > 0 ? price : StorePrices.instance.priceFor('signature:$key', kind: 'signature'))
          : Entitlements.instance.canOpenWord(found.first));
  if (open) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WordDetail(word: found.first)),
    );
    return;
  }
  PageRoute<void> wordRoute(WidgetBuilder b) => isNormalStore(context)
      ? NormalStoreRevealRoute<void>(builder: b)
      : MaterialPageRoute<void>(builder: b);
  Navigator.of(context).push(
    wordRoute(
      (_) => StoreProductPage(
        kind: signature ? 'Signature Word' : 'Natural Origin',
        title: _titleCase(word),
        root: root,
        img: img,
        price: signature && price <= 0 ? StorePrices.instance.priceFor('signature:$key', kind: 'signature') : price,
        about: staged && found.first.description.trim().isNotEmpty
            ? found.first.description.trim()
            : signature
            ? 'The rarest word in its collection. One signature exists per collection, it is never discounted on its own, and it is never restocked.'
            : (found.isNotEmpty ? found.first.meaning.trim() : ''),
        highlights: staged
            ? [
                '${StagePack.forWord(found.first)!.stages.length} stages, voice only or with music',
                'Scored on your phone with what to fix',
                'Permanent access — owned words never expire',
              ]
            : const [
                'Native pronunciation audio, generated on demand',
                'Full phonetic root breakdown and origin story',
                'Permanent access — owned words never expire',
              ],
      ),
    ),
  );
}

void openMeaningDetail(
  BuildContext context,
  MsMeaning m, {
  bool signature = false,
}) {
  final blurb =
      kMsWordBlurb[m.key] ??
      'Every word carries a vibration that predates its dictionary definition. Unlock the true phonetic origin of ${m.word}.';
  PageRoute<void> meaningRoute(WidgetBuilder b) => isNormalStore(context)
      ? NormalStoreRevealRoute<void>(builder: b)
      : MaterialPageRoute<void>(builder: b);
  Navigator.of(context).push(
    meaningRoute(
      (_) => StoreProductPage(
        kind: signature ? 'Signature Meaning' : 'Meaning · ${m.category}',
        title: signature ? m.word : m.word,
        root: m.root,
        // Always prefer catalogue / caller img — do not let live overlay swap art.
        img: signature ? kMsSignatureImg : m.img,
        price: signature ? StorePrices.instance.priceFor('meaning:${m.word.toLowerCase()}', kind: 'signature', shown: m.price > 0 ? m.price : null) : m.price,
        about: plainText(blurb),
        heroVideo: nwsbVideo(kMsMeaningVidFile),
        highlights: const [
          'Decoded phonetic origin',
          'Organ & vibration notes',
          'Owned forever once unlocked',
        ],
      ),
    ),
  );
}

void openEbookDetail(BuildContext context, EbBook b) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StoreProductPage(
        kind: 'NowssB Ebook',
        title: b.title,
        root: b.sub,
        img: b.cover,
        price: b.price,
        about: b.about,
        highlights: b.contents,
        disclaimer: kEbDisclaimer,
        ebook: b,
      ),
    ),
  );
}

String _titleCase(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

class StoreProductPage extends StatefulWidget {
  const StoreProductPage({
    super.key,
    required this.kind,
    required this.title,
    required this.root,
    required this.img,
    required this.price,
    required this.about,
    required this.highlights,
    this.disclaimer,
    this.heroVideo,
    this.itemId,
    this.ebook,
  });

  /// The ebook behind this page, when it is one: "Read now" opens it.
  final EbBook? ebook;

  /// Bag / ownership id (word:x, signature:x, meaning:x, ebook:x). Derived
  /// from [kind] when not given.
  final String? itemId;

  final String kind, title, root, img, about;
  final num price;
  final List<String> highlights;
  final String? disclaimer;

  /// Meaning detail hero clip (MS_MEANING_VID) — remote HTTPS URL.
  final String? heroVideo;

  @override
  State<StoreProductPage> createState() => _StoreProductPageState();
}

class _StoreProductPageState extends State<StoreProductPage> {
  final _addCartKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WordArt.instance.addListener(_onArt);
  }

  @override
  void dispose() {
    WordArt.instance.removeListener(_onArt);
    super.dispose();
  }

  void _onArt() {
    if (mounted) setState(() {});
  }

  String get kind => widget.kind;
  String get title => widget.title;
  String get root => widget.root;
  String get img => WordArt.instance.imageFor(title, widget.img);
  String get _id {
    if (widget.itemId != null) return widget.itemId!;
    final k = kind.toLowerCase();
    final t = title.toLowerCase();
    if (k.contains('ebook')) return 'ebook:$t';
    if (k.contains('meaning')) return 'meaning:$t';
    if (k.contains('signature')) return 'signature:$t';
    return 'word:$t';
  }

  /// What Google Play charges for this item (admin price, else default).
  num get price => StorePrices.instance.priceFor(_id, shown: widget.price);
  bool get _open => Entitlements.instance.ownsOrIncluded(_id, price: price);
  String get about => widget.about;
  List<String> get highlights => widget.highlights;
  String? get disclaimer => widget.disclaimer;
  String? get heroVideo => widget.heroVideo;

  /// Words and meanings get the picture page; ebooks and collection
  /// signatures keep their own layout.
  bool get _wordPage {
    final k = kind.toLowerCase();
    return widget.ebook == null && !k.contains('ebook') && !k.contains('signature');
  }

  bool get _meaning => kind.toLowerCase().contains('meaning');

  /// The word's own picture (poster or photograph) on the word page.
  String get _picture => storeWordPicture(title, img);

  BagItem get _bagItem => BagItem(
    id: _id,
    title: title,
    subtitle: root,
    image: _wordPage ? _picture : img,
    price: price,
    kind: kind,
  );

  @override
  Widget build(BuildContext context) {
    // Same Store shell as the departments, cart and checkout.
    return ListenableBuilder(
      listenable: Listenable.merge([StorePrices.instance, Entitlements.instance]),
      builder: (context, _) => ultraSimpleOn
          ? UltraProductDetail(
              kind: kind,
              title: title,
              root: root,
              picture: _wordPage ? _picture : img,
              about: about,
              highlights: highlights,
              open: _open,
              price: price,
              itemId: _id,
              item: () => _bagItem,
              onAddToCart: () => _addToCart(context),
              onBuy: () => storeBuyNow(context, _bagItem, origin: _addCartKey),
              onOpenOwned: () => _openOwnedItem(context),
            )
          : _wordPage ? _wordScreen(context) : PageShell(
      eyebrow: '',
      title: 'NowssB Store',
      subtitle: title,
      film: 'assets/video/subscription-bg.mp4',
      usePageFilm: true,
      onBack: () => Navigator.of(context).pop(),
      onStorePicker: () => showStoreSelectSheet(
        context,
        onSelect: (id) => openStoreFromPicker(context, id, current: ''),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 40),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
                [
                  if (heroVideo != null) ...[
                    TabletAspectRatio(
                      aspectRatio: 16 / 9,
                      child: NwsbVideo(
                        asset: heroVideo!,
                        priority: ClipPriority.feature,
                        slot: 'product_detail.StoreProductPage',
                      ),
                    ),
                    const SizedBox(height: 0),
                  ],
                  TabletAspectRatio(
                    aspectRatio: 1,
                    child: StoreNetImage(url: img, word: title),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kind.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 2.2,
                            color: Color(0x8CC8E8F5),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        EditableLabel('product_detail.StoreProductPage',
                          title,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          root,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0x61FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _open ? (price <= 0 ? 'Free' : (Entitlements.instance.ownsItem(_id) ? 'Owned' : 'Included in your plan')) : inr(price, sku: _id),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _ActBtn(
                                label: 'Wishlist',
                                mark: NwsbMarks.wishlist,
                                filled: false,
                                onTap: () {
                                  CartBag.instance.addWishlist(_bagItem);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Saved $title to wishlist'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ActBtn(
                                key: _addCartKey,
                                label: 'Add to Cart',
                                mark: NwsbMarks.cart,
                                filled: false,
                                onTap: () {
                                  if (_open) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('$title is already yours — no need to buy it again'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    return;
                                  }
                                  storeAddToCart(
                                    context,
                                    _bagItem,
                                    origin: _addCartKey,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added $title to cart'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _ActBtn(
                          label: _open ? (widget.ebook != null ? 'Yours — read it now' : 'Yours — open it in the Library') : 'Buy now',
                          mark: NwsbMarks.bag,
                          filled: true,
                          onTap: () {
                            if (_open) {
                              final book = widget.ebook;
                              if (book != null) {
                                Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => ReaderBookScreen(kind: ReaderKind.ebook, initialBook: book),
                                ));
                                return;
                              }
                              Navigator.of(context).pop();
                              return;
                            }
                            storeBuyNow(
                              context,
                              _bagItem,
                              origin: _addCartKey,
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                        const EditableLabel('product_detail.StoreProductPage',
                          'ABOUT',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                            color: Color(0x66FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          about,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.7,
                            color: Color(0xA6FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const EditableLabel('product_detail.StoreProductPage',
                          "WHAT'S INCLUDED",
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                            color: Color(0x66FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final h in highlights)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const IconlyIcon(
                                  Icons.check,
                                  size: 15,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    h,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0x9EFFFFFF),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (disclaimer != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            disclaimer!,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.5,
                              color: Color(0x66FFFFFF),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
            ),
          ),
        ),
      ],
      ),
    );
  }

  void _addToCart(BuildContext context) {
    if (_open) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title is already yours — no need to buy it again'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    storeAddToCart(context, _bagItem, origin: _addCartKey);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added $title to cart'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openOwnedItem(BuildContext context) {
    final key = title.trim().toLowerCase();
    final matches = ContentStore.instance.library
        .where((w) => w.key.toLowerCase() == key || w.word.toLowerCase() == key)
        .toList();
    final word = matches.isNotEmpty
        ? matches.first
        : Word(
            key: key,
            word: title,
            deva: '',
            translit: '',
            phonetic: '',
            parts: const [],
            audioMale: '',
            audioFemale: '',
            organ: '',
            origin: root,
            benefit: '',
            meaning: about,
            mouthPos: '',
            resonance: '',
            mistake: '',
            tip: '',
            categories: [_meaning ? 'Meanings' : 'Words'],
            gender: 'both',
            time: 'any',
            price: 0,
            img: '',
          );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WordDetail(word: word)),
    );
  }

  /// The word / meaning page, one-to-one on Ribon's Nov 23 reference.
  Widget _wordScreen(BuildContext context) {
    return StoreWordScreen(
      title: title,
      meaning: _meaning,
      facts: StoreWordFacts.of(title, root, meaning: _meaning),
      picture: _picture,
      about: about,
      highlights: highlights,
      open: _open,
      price: price,
      itemId: _id,
      item: () => _bagItem,
      cartKey: _addCartKey,
      onAddToCart: () => _addToCart(context),
      onBuy: () => storeBuyNow(context, _bagItem, origin: _addCartKey),
      onOpenOwned: () => _openOwnedItem(context),
      onStorePicker: () => showStoreSelectSheet(
        context,
        onSelect: (id) => openStoreFromPicker(context, id, current: ''),
      ),
      onOpenLink: (l) {
        final m = l.meaning;
        if (m != null) {
          openMeaningDetail(context, m);
        } else {
          openAtelierWord(context,
              word: l.word, root: l.root, img: kNowssbWordFallback, price: StorePrices.instance.priceFor(l.id));
        }
      },
    );
  }
}

class _ActBtn extends StatelessWidget {
  const _ActBtn({
    super.key,
    required this.label,
    required this.mark,
    required this.filled,
    required this.onTap,
  });
  final String label;
  final String mark;
  final bool filled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final ink = filled ? NwsbColors.ink : const Color(0xB8FFFFFF);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          vertical: filled ? 8 : 15,
          horizontal: filled ? 8 : 0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: filled ? Colors.white : const Color(0x14FFFFFF),
          border: filled ? null : Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: Row(
          mainAxisAlignment: filled
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: [
            if (filled) const SizedBox(width: 8),
            if (!filled) NwsbIcon(mark, size: 16, color: ink),
            if (!filled) const SizedBox(width: 8),
            Flexible(
              child: EditableLabel('product_detail.ActBtn',
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: filled ? NwsbColors.ink : const Color(0xB8FFFFFF),
                ),
              ),
            ),
            if (!filled) const SizedBox.shrink(),
            if (filled)
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: NwsbIcon(mark, size: 16, color: NwsbColors.ink),
              ),
          ],
        ),
      ),
    );
  }
}
