/// Request Words — rebuilt in the DhK882ltxsf Store reel look used by the
/// Meaning Store and Word Store (soft pastel header with "< NowssB", search
/// and bag, bold two-line title, floating liquid-glass orb with no white
/// box, pastel cards and count pills).
///
/// Requests are prepaid orders: the person picks Word or Meaning, types the
/// word, sees the prepaid price and pays through the real NowssB checkout
/// (server-priced request:word / request:meaning). Only after the payment
/// is confirmed is the request written to Firestore requests, where the
/// admin sees it. Fulfilling lives in admin mode (lib/admin/requests_admin.dart).
library;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/cart_bag.dart';
import '../../data/firebase.dart';
import '../../data/store_prices.dart';
import '../../data/word_requests.dart';
import '../../features/economy/economy_api.dart';
import '../../features/economy/play_billing.dart';
import '../../widgets/liquid_glass_orb.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;
import '../nwsb_sign_in_sheet.dart';
import '../poster/poster_kit.dart' show inr;
import '../ultra/ultra_bag.dart';

void openRequestWords(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RequestWordsScreen()),
  );
}

class RequestWordsScreen extends StatefulWidget {
  const RequestWordsScreen({super.key});

  /// Test hook: pretend someone is signed in.
  @visibleForTesting
  static bool? debugSignedIn;

  /// Test hook: stands in for the real checkout payment.
  @visibleForTesting
  static Future<Map<String, dynamic>> Function(Map<String, dynamic> checkout)?
      debugPay;

  @override
  State<RequestWordsScreen> createState() => _RequestWordsScreenState();
}

const _ink = TopPicks3dPalette.ink;
const _muted = Color(0xFF6F7480);

class _RequestWordsScreenState extends State<RequestWordsScreen> {
  final _word = TextEditingController();
  final _notes = TextEditingController();
  final _search = TextEditingController();
  String _kind = 'word';
  bool _busy = false;
  bool _searchOpen = false;
  String _query = '';
  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();
    WordRequestStore.instance.ensureLoaded();
    unawaited(WordRequestStore.instance.refreshStatuses());
  }

  @override
  void dispose() {
    _word.dispose();
    _notes.dispose();
    _search.dispose();
    super.dispose();
  }

  String get _itemId => 'request:$_kind';

  num get _price => StorePrices.instance.priceFor(
        _itemId,
        kind: _kind == 'meaning' ? 'meaning' : 'word',
      );

  bool get _signedIn {
    final d = RequestWordsScreen.debugSignedIn;
    if (d != null) return d;
    if (!NwsbFirebase.ready) return false;
    try {
      final u = FirebaseAuth.instance.currentUser;
      return u != null && !u.isAnonymous;
    } catch (_) {
      return false;
    }
  }

  Future<void> _payAndSend() async {
    final word = _word.text.trim();
    if (word.isEmpty) {
      setState(() => _error = _kind == 'meaning'
          ? 'Type the word whose meaning you want.'
          : 'Type the word you want.');
      return;
    }
    if (!_signedIn) {
      await NwsbSignInPage.open(context);
      if (mounted) setState(() {});
      return;
    }
    AppHaptics.selection();
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    final price = _price;
    final notes = _notes.text.trim();
    final kind = _kind;
    try {
      final checkout = <String, dynamic>{
        'kind': 'cart',
        'items': [
          {
            'id': _itemId,
            'title': kind == 'meaning'
                ? 'Meaning request: $word'
                : 'Word request: $word',
            'price': price,
            'qty': 1,
          },
        ],
      };
      final pay = RequestWordsScreen.debugPay ?? PlayCheckout.purchase;
      await pay(checkout);
      // Paid: the prepaid order goes straight to the admin Requests queue.
      await WordRequestStore.instance.submit(
        word: word,
        notes: notes,
        kind: kind,
        paid: true,
        price: price,
      );
      if (!mounted) return;
      _word.clear();
      _notes.clear();
      setState(() => _done = 'Paid. Your request was sent to the NowssB team.');
    } on EconomyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on ArgumentError catch (e) {
      if (mounted) setState(() => _error = '${e.message}');
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not complete the payment. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const UltraCartPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('request-words-page'),
      backgroundColor: Colors.white,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          WordRequestStore.instance,
          StorePrices.instance,
          CartBag.instance,
        ]),
        builder: (context, _) {
          return LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            final heroHeight = (w * 0.84).clamp(290.0, 360.0);
            final orbSize = (w * 0.56).clamp(185.0, 240.0);
            final all = WordRequestStore.instance.items;
            final q = _query.trim().toLowerCase();
            final recent = [
              for (final r in all)
                if (q.isEmpty ||
                    r.word.toLowerCase().contains(q) ||
                    r.notes.toLowerCase().contains(q))
                  r,
            ].take(8).toList();
            final wordCount = all.where((r) => r.kind != 'meaning').length;
            final meaningCount = all.where((r) => r.kind == 'meaning').length;
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(context, w, heroHeight, orbSize),
                      Transform.translate(
                        offset: const Offset(0, -11),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _typePill('word', 'Word', wordCount),
                              const SizedBox(width: 28),
                              _typePill('meaning', 'Meaning', meaningCount),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
                  sliver: SliverList.list(children: [
                    _formCard(),
                    const SizedBox(height: 16),
                    _checkoutCard(),
                    const SizedBox(height: 26),
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Text(
                        'Your recent requests',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          q.isEmpty
                              ? 'No requests yet. Your prepaid requests show up here.'
                              : 'No requests match "$_query".',
                          style: const TextStyle(color: _muted, fontSize: 14),
                        ),
                      )
                    else
                      for (var i = 0; i < recent.length; i++) ...[
                        _recentRow(recent[i], i),
                        const SizedBox(height: 12),
                      ],
                  ]),
                ),
              ],
            );
          });
        },
      ),
    );
  }

  Widget _hero(
      BuildContext context, double w, double heroHeight, double orbSize) {
    final canPop = Navigator.of(context).canPop();
    final cartCount = CartBag.instance.cartCount;
    return Container(
      key: const ValueKey('request-words-hero'),
      height: heroHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        color: kLiquidGlassOrbs[0].card,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: _searchOpen ? 82 : 46,
              right: (w * 0.05).clamp(12.0, 38.0),
              child: LiquidGlassOrb(
                key: const ValueKey('request-words-hero-orb'),
                look: kLiquidGlassOrbs[0],
                size: orbSize,
              ),
            ),
            Positioned(
              top: 8,
              left: 16,
              right: 18,
              child: Row(
                children: [
                  if (canPop)
                    IconButton(
                      key: const ValueKey('request-words-back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.chevron_left_rounded,
                          color: _ink, size: 26),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 36),
                    ),
                  const Text(
                    'NowssB',
                    key: ValueKey('request-words-brand'),
                    style: TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    key: const ValueKey('request-words-search'),
                    tooltip: 'Search your requests',
                    onPressed: () => setState(() {
                      _searchOpen = !_searchOpen;
                      if (!_searchOpen) {
                        _search.clear();
                        _query = '';
                      }
                    }),
                    icon: Icon(
                      _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                      color: _ink,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('request-words-bag'),
                      onTap: _openCart,
                      customBorder: const CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.shopping_bag_outlined,
                                color: _ink, size: 20),
                          ),
                          if (cartCount > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: _ink,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  '$cartCount',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_searchOpen)
              Positioned(
                top: 56,
                left: 22,
                right: 22,
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  child: TextField(
                    key: const ValueKey('request-words-search-field'),
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(
                        color: _ink, fontSize: 14, fontWeight: FontWeight.w500),
                    cursorColor: _ink,
                    decoration: const InputDecoration(
                      hintText: 'Search your requests',
                      hintStyle: TextStyle(color: _muted, fontSize: 14),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 24,
              bottom: 30,
              child: Text(
                'Request\nwords',
                key: const ValueKey('request-words-title'),
                style: TextStyle(
                  color: _ink,
                  fontSize: (w * 0.118).clamp(38.0, 48.0),
                  fontWeight: FontWeight.w700,
                  height: 1.02,
                  letterSpacing: -1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typePill(String kind, String label, int count) {
    final selected = _kind == kind;
    return GestureDetector(
      key: ValueKey('request-words-type-$kind'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        setState(() {
          _kind = kind;
          _error = null;
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            constraints: const BoxConstraints(minWidth: 26, minHeight: 20),
            decoration: BoxDecoration(
              color: selected ? _ink : const Color(0xFFB9BCC4),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              '$count',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.1),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: selected ? _ink : TopPicks3dPalette.muted,
              fontSize: 20,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF8B8F99)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.78),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _ink, width: 1.2),
        ),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          t,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _ink,
              letterSpacing: -0.1),
        ),
      );

  Widget _formCard() {
    final meaning = _kind == 'meaning';
    final look = meaning ? kLiquidGlassOrbs[2] : kLiquidGlassOrbs[1];
    return Container(
      key: const ValueKey('request-words-form'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            meaning ? 'Request a meaning' : 'Request a word',
            style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: _ink,
                letterSpacing: -0.3),
          ),
          const SizedBox(height: 4),
          Text(
            meaning
                ? 'Tell us the word. The NowssB team adds its meaning for you.'
                : 'Tell us the word you need. The NowssB team makes it for you.',
            style: const TextStyle(fontSize: 13.5, height: 1.35, color: _muted),
          ),
          const SizedBox(height: 16),
          _label('Word'),
          TextField(
            key: const ValueKey('request-words-word-field'),
            controller: _word,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: _ink, fontSize: 16),
            cursorColor: _ink,
            decoration: _field('e.g. Serenity, Courage, Ananda…'),
          ),
          const SizedBox(height: 14),
          _label('Language or notes (optional)'),
          TextField(
            key: const ValueKey('request-words-notes-field'),
            controller: _notes,
            maxLines: 3,
            style: const TextStyle(color: _ink, fontSize: 14),
            cursorColor: _ink,
            decoration:
                _field('Language, how it is used, anything we should know…'),
          ),
        ],
      ),
    );
  }

  Widget _checkoutCard() {
    final meaning = _kind == 'meaning';
    final look = kLiquidGlassOrbs[3];
    final price = _price;
    final signedIn = _signedIn;
    Widget row(String l, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(l,
                    style: TextStyle(
                        fontSize: strong ? 15 : 13.5,
                        color: strong ? _ink : _muted,
                        fontWeight:
                            strong ? FontWeight.w700 : FontWeight.w500)),
              ),
              const SizedBox(width: 8),
              Text(v,
                  style: TextStyle(
                      fontSize: strong ? 18 : 14,
                      color: _ink,
                      fontWeight: strong ? FontWeight.w800 : FontWeight.w600)),
            ],
          ),
        );
    return Container(
      key: const ValueKey('request-words-checkout'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
          color: look.card, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Checkout',
            style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: _ink,
                letterSpacing: -0.3),
          ),
          const SizedBox(height: 10),
          row(meaning ? 'Prepaid meaning request' : 'Prepaid word request',
              price <= 0 ? 'Free' : inr(price)),
          row('Order type', 'Prepaid'),
          Divider(color: look.cardDeep, height: 22),
          row('You pay', price <= 0 ? 'Free' : inr(price), strong: true),
          const SizedBox(height: 6),
          const Text(
            'Your request goes to the NowssB team as soon as the payment is done.',
            style: TextStyle(fontSize: 12, height: 1.35, color: _muted),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                key: const ValueKey('request-words-error'),
                style:
                    const TextStyle(color: Color(0xFFB3261E), fontSize: 12.5)),
          ],
          if (_done != null) ...[
            const SizedBox(height: 10),
            Text(_done!,
                key: const ValueKey('request-words-done'),
                style: const TextStyle(
                    color: Color(0xFF1E6B3A),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const ValueKey('request-words-pay'),
              onPressed: _busy ? null : _payAndSend,
              style: FilledButton.styleFrom(
                backgroundColor: _ink,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _ink.withValues(alpha: 0.6),
                shape: const StadiumBorder(),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white))
                  : Text(
                      signedIn ? 'Pay now' : 'Sign in to pay',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15.5),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentRow(WordRequest r, int i) {
    final look = kLiquidGlassOrbs[(i + 1) % kLiquidGlassOrbs.length];
    final status = r.fulfilled
        ? 'Fulfilled'
        : r.paid
            ? 'Paid · In review'
            : 'In review';
    final kindLabel = r.kind == 'meaning' ? 'Meaning request' : 'Word request';
    final priceLabel =
        r.price != null && r.price! > 0 ? ' · ${inr(r.price!)}' : '';
    return Container(
      key: ValueKey('request-words-recent-${r.id}'),
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
      decoration: BoxDecoration(
          color: look.card, borderRadius: BorderRadius.circular(26)),
      child: Row(
        children: [
          LiquidGlassOrb(look: look, size: 58),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.word,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                      letterSpacing: -0.2),
                ),
                const SizedBox(height: 2),
                Text(
                  '$kindLabel$priceLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5,
                      color: _muted,
                      fontWeight: FontWeight.w500),
                ),
                if (r.notes.isNotEmpty)
                  Text(
                    r.notes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: r.fulfilled ? const Color(0xFF1E6B3A) : _ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
