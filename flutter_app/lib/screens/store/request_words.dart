/// Request Words — styled in the DYCp1ScDMvB dark dot-matrix glass look used
/// by the Player sub-views (near-black canvas with a faint dot grid and blue
/// edge glow, "← Request Words ○" header, light + bold two-line title, dark
/// rounded tiles, blue-rimmed glass card and the glowing blue pill button).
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
import '../../data/firebase.dart';
import '../../data/store_prices.dart';
import '../../data/word_requests.dart';
import '../../features/economy/economy_api.dart';
import '../../features/economy/play_billing.dart';
import '../player_dycp_kit.dart';
import '../nwsb_sign_in_sheet.dart';
import '../poster/poster_kit.dart' show inr;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('request-words-page'),
      backgroundColor: kDycpBg,
      body: DycpBackdrop(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            WordRequestStore.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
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
            final canPop = Navigator.of(context).canPop();
            return SafeArea(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                    sliver: SliverList.list(children: [
                      DycpHeader(
                        title: 'Request Words',
                        backKey: const ValueKey('request-words-back'),
                        onBack: canPop
                            ? () => Navigator.of(context).maybePop()
                            : null,
                        trailing: Semantics(
                          button: true,
                          label: 'Search your requests',
                          child: GestureDetector(
                            key: const ValueKey('request-words-search'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() {
                              _searchOpen = !_searchOpen;
                              if (!_searchOpen) {
                                _search.clear();
                                _query = '';
                              }
                            }),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: _searchOpen
                                    ? const Icon(Icons.close_rounded,
                                        size: 21, color: kDycpInk)
                                    : Container(
                                        width: 19,
                                        height: 19,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: kDycpInk, width: 1.6),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const DycpHeroTitle(
                        key: ValueKey('request-words-title'),
                        light: 'Request a',
                        bold: 'word or meaning',
                      ),
                      const SizedBox(height: 6),
                      DycpGoalVisual(
                        key: const ValueKey('request-words-hero-visual'),
                        height: 168,
                        lens: DycpLens(
                          size: 86,
                          child: Icon(
                            _kind == 'meaning'
                                ? Icons.menu_book_rounded
                                : Icons.edit_note_rounded,
                            color: kDycpInk,
                            size: 30,
                          ),
                        ),
                      ),
                      if (_searchOpen) ...[
                        const SizedBox(height: 8),
                        _searchField(),
                      ],
                      const SizedBox(height: 18),
                      // Request type: two dark tiles, the chosen one lit blue.
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(34),
                          color: const Color(0xB31A1A1C),
                          border: Border.all(color: const Color(0x0FFFFFFF)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                child: _typePill('word', 'Word', wordCount)),
                            const SizedBox(width: 6),
                            Expanded(
                                child: _typePill(
                                    'meaning', 'Meaning', meaningCount)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _formCard(),
                      const SizedBox(height: 16),
                      _checkoutCard(),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          'Your recent requests',
                          style: dycpText(20,
                              weight: FontWeight.w600, letterSpacing: -0.3),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (recent.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text(
                            q.isEmpty
                                ? 'No requests yet. Your prepaid requests show up here.'
                                : 'No requests match "$_query".',
                            style: dycpText(14, color: kDycpMuted),
                          ),
                        )
                      else
                        for (var i = 0; i < recent.length; i++) ...[
                          _recentRow(recent[i], i),
                          const SizedBox(height: 10),
                        ],
                    ]),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _searchField() => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(23),
          color: const Color(0xE61A1A1C),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: TextField(
          key: const ValueKey('request-words-search-field'),
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          style: dycpText(14),
          cursorColor: kDycpInk,
          decoration: InputDecoration(
            hintText: 'Search your requests',
            hintStyle: dycpText(14, color: kDycpMuted),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );

  Widget _typePill(String kind, String label, int count) {
    final selected = _kind == kind;
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: dycpText(15,
                weight: FontWeight.w500,
                color: selected ? kDycpInk : kDycpMuted),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          constraints: const BoxConstraints(minWidth: 22),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: selected ? const Color(0x33FFFFFF) : const Color(0x14FFFFFF),
          ),
          child: Text('$count', style: dycpText(11.5, weight: FontWeight.w600)),
        ),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: ValueKey('request-words-type-$kind'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          setState(() {
            _kind = kind;
            _error = null;
          });
        },
        child: selected
            ? Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: const RadialGradient(
                    center: Alignment(0, -.2),
                    radius: 1.6,
                    colors: [Color(0xFF1C3F68), Color(0xFF2A69B0)],
                  ),
                  border: Border.all(color: const Color(0x3D8DBBFF)),
                  boxShadow: [
                    BoxShadow(
                        color: kDycpBlue.withValues(alpha: .45),
                        blurRadius: 20,
                        spreadRadius: 1),
                  ],
                ),
                child: content,
              )
            : SizedBox(height: 50, child: Center(child: content)),
      ),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: dycpText(14.5, color: kDycpFaint),
        filled: true,
        fillColor: const Color(0xFF121213),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: Color(0x14FFFFFF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: Color(0x14FFFFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: Color(0x998DBBFF), width: 1.2),
        ),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(t, style: dycpText(13, color: kDycpMuted)),
      );

  Widget _formCard() {
    final meaning = _kind == 'meaning';
    return DycpTile(
      key: const ValueKey('request-words-form'),
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            meaning ? 'Request a meaning' : 'Request a word',
            style: dycpText(19, weight: FontWeight.w600, letterSpacing: -0.2),
          ),
          const SizedBox(height: 4),
          Text(
            meaning
                ? 'Tell us the word. The NowssB team adds its meaning for you.'
                : 'Tell us the word you need. The NowssB team makes it for you.',
            style: dycpText(13.5, color: kDycpMuted, height: 1.35),
          ),
          const SizedBox(height: 18),
          _label('Word'),
          TextField(
            key: const ValueKey('request-words-word-field'),
            controller: _word,
            textCapitalization: TextCapitalization.words,
            style: dycpText(16),
            cursorColor: kDycpInk,
            decoration: _field('e.g. Serenity, Courage, Ananda…'),
          ),
          const SizedBox(height: 14),
          _label('Language or notes (optional)'),
          TextField(
            key: const ValueKey('request-words-notes-field'),
            controller: _notes,
            maxLines: 3,
            style: dycpText(14.5),
            cursorColor: kDycpInk,
            decoration:
                _field('Language, how it is used, anything we should know…'),
          ),
        ],
      ),
    );
  }

  Widget _checkoutCard() {
    final meaning = _kind == 'meaning';
    final price = _price;
    final signedIn = _signedIn;
    final priceText = price <= 0 ? 'Free' : inr(price);
    Widget row(String l, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l,
                  style: dycpText(strong ? 15 : 13.5,
                      color: strong ? kDycpInk : kDycpMuted,
                      weight: strong ? FontWeight.w600 : FontWeight.w400),
                ),
              ),
              const SizedBox(width: 8),
              Text(v,
                  style: dycpText(strong ? 19 : 14,
                      weight: strong ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        );
    return DycpGlowCard(
      key: const ValueKey('request-words-checkout'),
      radius: 32,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Checkout',
              style:
                  dycpText(19, weight: FontWeight.w600, letterSpacing: -0.2)),
          const SizedBox(height: 10),
          row(meaning ? 'Prepaid meaning request' : 'Prepaid word request',
              priceText),
          row('Order type', 'Prepaid'),
          const Divider(color: Color(0x1FFFFFFF), height: 22),
          row('You pay', priceText, strong: true),
          const SizedBox(height: 6),
          Text(
            'Your request goes to the NowssB team as soon as the payment is done.',
            style: dycpText(12, color: kDycpMuted, height: 1.35),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                key: const ValueKey('request-words-error'),
                style: dycpText(12.5, color: const Color(0xFFFF9A92))),
          ],
          if (_done != null) ...[
            const SizedBox(height: 10),
            Text(_done!,
                key: const ValueKey('request-words-done'),
                style: dycpText(12.5,
                    color: const Color(0xFF8FD3FF), weight: FontWeight.w500)),
          ],
          const SizedBox(height: 18),
          _busy
              ? const SizedBox(
                  height: 58,
                  child: Center(
                    child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white)),
                  ),
                )
              : DycpGlowButton(
                  key: const ValueKey('request-words-pay'),
                  label: signedIn ? 'Pay now' : 'Sign in to pay',
                  height: 58,
                  onTap: _payAndSend,
                ),
        ],
      ),
    );
  }

  Widget _recentRow(WordRequest r, int i) {
    final status = r.fulfilled
        ? 'Fulfilled'
        : r.paid
            ? 'Paid · In review'
            : 'In review';
    final kindLabel = r.kind == 'meaning' ? 'Meaning request' : 'Word request';
    return DycpTile(
      key: ValueKey('request-words-recent-${r.id}'),
      radius: 28,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A2A2C), Color(0xFF161617)],
              ),
              border: Border.all(
                  color: r.fulfilled
                      ? const Color(0x668FD3FF)
                      : const Color(0x1FFFFFFF)),
            ),
            child: Icon(
              r.fulfilled
                  ? Icons.check_rounded
                  : r.kind == 'meaning'
                      ? Icons.menu_book_rounded
                      : Icons.edit_note_rounded,
              size: 20,
              color: kDycpInk,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.word,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: dycpText(16, weight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(kindLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dycpText(12.5, color: kDycpMuted)),
                if (r.notes.isNotEmpty)
                  Text(r.notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: dycpText(12, color: kDycpFaint)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: r.fulfilled
                  ? const Color(0x332A69B0)
                  : const Color(0x14FFFFFF),
              border: Border.all(
                  color: r.fulfilled
                      ? const Color(0x668DBBFF)
                      : const Color(0x1AFFFFFF)),
            ),
            child: Text(status, style: dycpText(11.5, weight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
