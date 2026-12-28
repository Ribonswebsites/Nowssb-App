/// Player Meaning: the "Meaning" and "Request Meaning" tabs under the
/// Player's DYCp Meaning card (Ribon, Dec 28).
///
/// Meaning: the full meaning when this account has it, else a locked preview
/// that jumps to Request Meaning (or opens the Store meaning page).
/// Request Meaning: a prepaid order. Pay now runs the real NowssB checkout
/// (beginCheckout kind 'meaningRequest' → Play → server settle). Only the
/// server writes the paid request into `requests`, which the admin Requests
/// queue reads. The phone never marks a request paid itself.
library;

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/entitlements.dart';
import '../data/store_catalog.dart';
import '../data/word_requests.dart';
import '../data/firebase.dart';
import '../data/models.dart';
import '../data/store_prices.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/play_billing.dart';
import '../features/meaning/word_meaning.dart';
import 'player_dycp_kit.dart';
import 'poster/poster_kit.dart' show inr;

/// One prepaid meaning request as the person sees it.
class MeaningRequestRow {
  const MeaningRequestRow({
    required this.id,
    required this.word,
    required this.notes,
    required this.amount,
    required this.currency,
    required this.delivered,
    required this.at,
    this.orderId = '',
  });

  final String id;
  final String word;
  final String notes;
  final num amount;
  final String currency;
  final bool delivered;
  final int at;
  final String orderId;

  String get statusLabel => delivered ? 'Delivered' : 'Paid · Sent to admin';
}

class PlayerMeaningTabs extends StatefulWidget {
  const PlayerMeaningTabs({super.key, required this.word, required this.title});

  final Word? word;
  final String title;

  /// Test hook: replaces the real checkout. Receives the beginCheckout
  /// payload and returns the settled result (throws to fail).
  @visibleForTesting
  static Future<Map<String, dynamic>> Function(Map<String, dynamic> checkout)? debugPay;

  /// Test hook: recent requests instead of Firestore.
  @visibleForTesting
  static List<MeaningRequestRow>? debugRecent;

  /// Test hook: forces owned / not owned.
  @visibleForTesting
  static bool? debugOwned;

  @override
  State<PlayerMeaningTabs> createState() => _PlayerMeaningTabsState();
}

class _PlayerMeaningTabsState extends State<PlayerMeaningTabs> {
  int _tab = 0;
  late final TextEditingController _word = TextEditingController(text: widget.title);
  final TextEditingController _notes = TextEditingController();
  bool _paying = false;
  String? _error;
  MeaningRequestRow? _confirmed;
  List<MeaningRequestRow> _recent = const [];

  /// A prepaid meaning request for this word that the admin has fulfilled.
  bool _delivered = false;

  @override
  void initState() {
    super.initState();
    Entitlements.instance.addListener(_changed);
    WordRequestStore.instance.addListener(_changed);
    unawaited(_loadRecent());
    unawaited(_checkDelivered());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Entitlements.instance.removeListener(_changed);
    WordRequestStore.instance.removeListener(_changed);
    _word.dispose();
    _notes.dispose();
    super.dispose();
  }

  String get _name => widget.title.trim().isEmpty ? (widget.word?.word ?? '') : widget.title.trim();

  MeaningLookup? get _found => widget.word == null ? null : meaningFor(widget.word!);

  num get _meaningPrice {
    final page = _found?.page;
    if (page == null) return StorePrices.instance.defaultFor('meaning');
    return StorePrices.instance.priceFor('meaning:${page.word.toLowerCase()}', kind: 'meaning');
  }

  static String _norm(String w) => w.trim().toLowerCase();

  /// Bought in the Meaning Store (or included in a plan that opens meanings).
  bool get _ownsStoreMeaning {
    final page = _found?.page;
    if (page == null) return false;
    final e = Entitlements.instance;
    final k = page.word.toLowerCase();
    if (e.ownsItem('meaning:$k') || e.ownsItem('meaning:' + page.key.toLowerCase())) return true;
    return e.hasTier('frequency');
  }

  bool get _deliveredHere {
    if (_delivered) return true;
    final n = _norm(_name);
    return WordRequestStore.instance.items.any(
        (r) => r.kind == 'meaning' && r.fulfilled && _norm(r.word) == n);
  }

  /// Real meaning text, only from the Meaning Store purchase or an
  /// admin-delivered request. Never the bundled catalogue blurb otherwise.
  String? get _realMeaning => playerRealMeaning(word: widget.word, title: _name, delivered: _delivered);

  bool get _owned => _realMeaning != null;

  Future<void> _checkDelivered() async {
    if (!NwsbFirebase.ready) return;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('requests')
          .where('uid', isEqualTo: u.uid)
          .limit(100)
          .get()
          .timeout(const Duration(seconds: 10));
      final n = _norm(_name);
      final hit = snap.docs.any((d) {
        final r = d.data();
        final st = '${r['status'] ?? ''}';
        return '${r['kind'] ?? ''}' == 'meaning' &&
            (st == 'done' || st == 'fulfilled') &&
            _norm('${r['word'] ?? ''}') == n;
      });
      if (hit && mounted) setState(() => _delivered = true);
    } catch (_) {}
  }

  num get _requestPrice => StorePrices.instance.priceFor('request:meaning', kind: 'meaning');

  Future<void> _loadRecent() async {
    final hook = PlayerMeaningTabs.debugRecent;
    if (hook != null) {
      if (mounted) setState(() => _recent = hook);
      return;
    }
    if (!NwsbFirebase.ready) return;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('requests')
          .where('uid', isEqualTo: u.uid)
          .limit(100)
          .get()
          .timeout(const Duration(seconds: 10));
      final rows = <MeaningRequestRow>[
        for (final d in snap.docs)
          if ((d.data()['prepaid'] == true || d.data()['price'] != null) && '${d.data()['kind'] ?? ''}' == 'meaning')
            MeaningRequestRow(
              id: d.id,
              word: '${d.data()['word'] ?? ''}',
              notes: '${d.data()['notes'] ?? ''}',
              amount: d.data()['amount'] is num ? d.data()['amount'] as num : (d.data()['price'] is num ? d.data()['price'] as num : 0),
              currency: '${d.data()['currency'] ?? 'INR'}',
              delivered: '${d.data()['status'] ?? ''}' == 'done',
              at: d.data()['at'] is num ? (d.data()['at'] as num).toInt() : 0,
              orderId: '${d.data()['orderId'] ?? ''}',
            ),
      ]..sort((a, b) => b.at.compareTo(a.at));
      if (mounted) setState(() => _recent = rows.take(10).toList());
    } catch (_) {}
  }

  void _select(int i) {
    if (_tab == i) return;
    AppHaptics.selection();
    setState(() => _tab = i);
  }

  Future<void> _pay() async {
    final word = _word.text.trim();
    if (word.isEmpty) {
      setState(() => _error = 'Enter the word you want the meaning of.');
      return;
    }
    AppHaptics.selection();
    setState(() {
      _paying = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'kind': 'meaningRequest',
      'word': word.length > 80 ? word.substring(0, 80) : word,
      'notes': _notes.text.trim().length > 500 ? _notes.text.trim().substring(0, 500) : _notes.text.trim(),
    };
    try {
      final pay = PlayerMeaningTabs.debugPay ?? PlayCheckout.purchase;
      final r = await pay(payload);
      final checkout = r['checkout'] is Map ? Map<String, dynamic>.from(r['checkout'] as Map) : const <String, dynamic>{};
      final row = MeaningRequestRow(
        id: '${checkout['checkoutId'] ?? r['orderId'] ?? ''}',
        word: word,
        notes: '${payload['notes']}',
        amount: checkout['payINR'] is num ? checkout['payINR'] as num : _requestPrice,
        currency: 'INR',
        delivered: false,
        at: DateTime.now().millisecondsSinceEpoch,
        orderId: '${r['orderId'] ?? ''}',
      );
      if (!mounted) return;
      setState(() {
        _confirmed = row;
        _notes.clear();
        _recent = [row, ..._recent.where((e) => e.id != row.id || row.id.isEmpty)];
      });
      if (PlayerMeaningTabs.debugRecent == null) unawaited(_loadRecent());
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is EconomyException ? e.message : 'The payment did not finish. If you were charged, your request will appear here.');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('player-meaning-tabs'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: const Color(0xE61A1A1C),
            border: Border.all(color: const Color(0x14FFFFFF)),
          ),
          child: Row(
            children: [
              Expanded(child: _seg('Meaning', 0, 'player-meaning-tab-meaning')),
              Expanded(child: _seg('Request Meaning', 1, 'player-meaning-tab-request')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_tab == 0) ..._meaningTab() else ..._requestTab(),
      ],
    );
  }

  Widget _seg(String label, int i, String key) {
    final on = _tab == i;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: ValueKey(key),
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: on
                ? const RadialGradient(
                    center: Alignment(0, -.2),
                    radius: 1.8,
                    colors: [Color(0xFF1C3F68), Color(0xFF2A69B0)],
                  )
                : null,
            border: on ? Border.all(color: const Color(0x3D8DBBFF)) : null,
            boxShadow: on ? [BoxShadow(color: kDycpBlue.withOpacity(.45), blurRadius: 18)] : null,
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dycpText(13.5, weight: on ? FontWeight.w600 : FontWeight.w400, color: on ? kDycpInk : kDycpMuted)),
        ),
      ),
    );
  }

  Widget _card(String label, Widget body, {Key? key}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DycpTile(
        key: key,
        radius: 24,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: dycpText(10.5, weight: FontWeight.w600, color: kDycpFaint, letterSpacing: 1.8)),
            const SizedBox(height: 6),
            body,
          ],
        ),
      ),
    );
  }

  Widget _body(String text) =>
      Text(text, style: dycpText(13.5, weight: FontWeight.w300, color: const Color(0xD9FFFFFF), height: 1.5));

  List<Widget> _meaningTab() {
    final w = widget.word;
    if (!_owned) {
      final page = _found?.page;
      return [
        DycpTile(
          key: const ValueKey('player-meaning-locked'),
          radius: 26,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Icon(Icons.lock_outline_rounded, color: kDycpMuted, size: 26)),
              const SizedBox(height: 10),
              Text(
                "You don't have the meaning for $_name yet.",
                textAlign: TextAlign.center,
                style: dycpText(16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                _found?.page != null
                    ? 'Unlock it in the Meaning Store, or ask our team for the true meaning.'
                    : 'Send a prepaid request and our team will write the true meaning and send it to your account.',
                textAlign: TextAlign.center,
                style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted, height: 1.45),
              ),
              const SizedBox(height: 16),
              DycpGlowButton(
                key: const ValueKey('player-meaning-goto-request'),
                label: 'Request Meaning',
                height: 52,
                onTap: () => _select(1),
              ),
              if (page != null && widget.word != null) ...[
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    key: const ValueKey('player-meaning-unlock-store'),
                    onPressed: () => openMeaningFor(context, widget.word!, _found!),
                    child: Text('Unlock in Meaning Store · ${inr(_meaningPrice)}',
                        style: dycpText(13, weight: FontWeight.w500, color: const Color(0xFF9CC4FF))),
                  ),
                ),
              ],
            ],
          ),
        ),
      ];
    }
    final meaning = _realMeaning ?? '';
    final delivered = PlayerMeaningTabs.debugOwned == true || _deliveredHere;
    final origin = delivered
        ? [
            (w?.origin ?? '').trim(),
            (_found?.page?.root ?? '').trim(),
          ].where((s) => s.isNotEmpty).toSet().join(' · ')
        : (_found?.page?.root ?? '').trim();
    final pron = !delivered
        ? ''
        : [
            if ((w?.phonetic ?? '').trim().isNotEmpty) (w!.phonetic).trim(),
            if ((w?.tip ?? '').trim().isNotEmpty) w!.tip.trim(),
          ].join('\n');
    final parts = !delivered
        ? ''
        : (w?.parts ?? const <WordPart>[])
            .map((p) => p.roman.isNotEmpty ? p.roman : p.deva)
            .where((s) => s.trim().isNotEmpty)
            .join('  ·  ');
    final notes = delivered ? (w?.notes ?? '').trim() : '';
    return [
      Column(
        key: const ValueKey('player-meaning-owned'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card('Meaning', _body(meaning)),
          if (origin.isNotEmpty) _card('Origin', _body(origin)),
          if (pron.isNotEmpty || parts.isNotEmpty)
            _card('Pronunciation', _body([if (pron.isNotEmpty) pron, if (parts.isNotEmpty) parts].join('\n'))),
          if (notes.isNotEmpty) _card('Reflection', _body(notes)),
        ],
      ),
    ];
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: dycpText(13.5, weight: FontWeight.w300, color: kDycpFaint),
        filled: true,
        fillColor: const Color(0xFF121213),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0x14FFFFFF))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0x14FFFFFF))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0x668DBBFF))),
      );

  List<Widget> _requestTab() {
    final confirmed = _confirmed;
    return [
      if (confirmed != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DycpTile(
            key: const ValueKey('player-meaning-request-confirmed'),
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF9CC4FF), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Paid. Your request for the true meaning of ${confirmed.word} was sent to the NowssB team. It will arrive in your account.',
                    style: dycpText(12.5, weight: FontWeight.w300, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
      DycpTile(
        radius: 26,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('WORD', style: dycpText(10.5, weight: FontWeight.w600, color: kDycpFaint, letterSpacing: 1.8)),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('player-meaning-request-word'),
              controller: _word,
              textCapitalization: TextCapitalization.words,
              cursorColor: const Color(0xFF9CC4FF),
              style: dycpText(15),
              decoration: _dec('e.g. Ananda'),
            ),
            const SizedBox(height: 14),
            Text('NOTES OR LANGUAGE (OPTIONAL)', style: dycpText(10.5, weight: FontWeight.w600, color: kDycpFaint, letterSpacing: 1.8)),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('player-meaning-request-notes'),
              controller: _notes,
              maxLines: 3,
              maxLength: 500,
              cursorColor: const Color(0xFF9CC4FF),
              style: dycpText(13.5, weight: FontWeight.w300),
              decoration: _dec('Language, context, what you want to know…').copyWith(counterText: ''),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      DycpGlowCard(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('PREPAID ORDER ONLY',
                      style: dycpText(10.5, weight: FontWeight.w600, color: const Color(0xB39CC4FF), letterSpacing: 1.8)),
                ),
                Text(inr(_requestPrice),
                    key: const ValueKey('player-meaning-request-price'),
                    style: dycpText(22, weight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Once paid, our team sends the true meaning directly to your NowssB account.',
              style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted, height: 1.45),
            ),
            const SizedBox(height: 16),
            _paying
                ? const SizedBox(
                    height: 54,
                    child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
                  )
                : DycpGlowButton(
                    key: const ValueKey('player-meaning-request-pay'),
                    label: 'Pay now',
                    height: 54,
                    onTap: _pay,
                  ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  key: const ValueKey('player-meaning-request-error'),
                  textAlign: TextAlign.center,
                  style: dycpText(12, weight: FontWeight.w400, color: const Color(0xFFFFB4AB), height: 1.4)),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text('YOUR MEANING REQUESTS', style: dycpText(10.5, weight: FontWeight.w600, color: kDycpFaint, letterSpacing: 1.8)),
      const SizedBox(height: 10),
      if (_recent.isEmpty)
        Text('No meaning requests yet.',
            key: const ValueKey('player-meaning-request-empty'),
            style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted))
      else
        for (final r in _recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DycpTile(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.word, maxLines: 1, overflow: TextOverflow.ellipsis, style: dycpText(14, weight: FontWeight.w500)),
                        if (r.notes.isNotEmpty)
                          Text(r.notes, maxLines: 1, overflow: TextOverflow.ellipsis, style: dycpText(11.5, weight: FontWeight.w300, color: kDycpMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(r.statusLabel,
                        textAlign: TextAlign.right,
                        style: dycpText(11.5, weight: FontWeight.w500, color: r.delivered ? const Color(0xFF9BE7C4) : const Color(0xFF9CC4FF))),
                  ),
                ],
              ),
            ),
          ),
    ];
  }
}

/// The meaning line on the Player Meaning card. Shows the real meaning only
/// when this account bought it in the Meaning Store or the admin delivered
/// it; otherwise nothing (never the bundled catalogue blurb).
class PlayerMeaningCardLine extends StatefulWidget {
  const PlayerMeaningCardLine({super.key, required this.word, required this.title});
  final Word? word;
  final String title;

  @override
  State<PlayerMeaningCardLine> createState() => _PlayerMeaningCardLineState();
}

class _PlayerMeaningCardLineState extends State<PlayerMeaningCardLine> {
  bool _delivered = false;

  @override
  void initState() {
    super.initState();
    Entitlements.instance.addListener(_changed);
    WordRequestStore.instance.addListener(_changed);
    unawaited(_check());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Entitlements.instance.removeListener(_changed);
    WordRequestStore.instance.removeListener(_changed);
    super.dispose();
  }

  String get _name => widget.title.trim().isEmpty ? (widget.word?.word ?? '') : widget.title.trim();

  Future<void> _check() async {
    if (!NwsbFirebase.ready) return;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('requests')
          .where('uid', isEqualTo: u.uid)
          .limit(100)
          .get()
          .timeout(const Duration(seconds: 10));
      final n = _name.trim().toLowerCase();
      final hit = snap.docs.any((d) {
        final r = d.data();
        final st = '${r['status'] ?? ''}';
        return '${r['kind'] ?? ''}' == 'meaning' &&
            (st == 'done' || st == 'fulfilled') &&
            '${r['word'] ?? ''}'.trim().toLowerCase() == n;
      });
      if (hit && mounted) setState(() => _delivered = true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final text = playerRealMeaning(
      word: widget.word,
      title: _name,
      delivered: _delivered,
    );
    if (text == null || text.isEmpty) return const SizedBox.shrink(key: ValueKey('player-meaning-text-empty'));
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Text(
        text,
        key: const ValueKey('player-meaning-text'),
        textAlign: TextAlign.center,
        style: dycpText(13.5, weight: FontWeight.w300, color: const Color(0xC7FFFFFF), height: 1.5),
      ),
    );
  }
}

/// Shared rule for the card and the Meaning tab.
String? playerRealMeaning({required Word? word, required String title, required bool delivered}) {
  final forced = PlayerMeaningTabs.debugOwned;
  if (forced == false) return null;
  final found = word == null ? null : meaningFor(word);
  final page = found?.page;
  final e = Entitlements.instance;
  var store = false;
  if (page != null) {
    final k = page.word.toLowerCase();
    store = e.ownsItem('meaning:$k') || e.ownsItem('meaning:' + page.key.toLowerCase()) || e.hasTier('frequency');
  }
  final n = title.trim().toLowerCase();
  final localDelivered = WordRequestStore.instance.items.any(
      (r) => r.kind == 'meaning' && r.fulfilled && r.word.trim().toLowerCase() == n);
  store = forced == true || store;
  final del = forced == true || delivered || localDelivered;
  if (!store && !del) return null;
  if (store && page != null) {
    final blurb = (kMsWordBlurb[page.key] ?? '').trim();
    if (blurb.isNotEmpty) return blurb.replaceAll('&rsquo;', '\u2019');
  }
  if (del && word != null) {
    final parts = <String>[
      if (word.meaning.trim().isNotEmpty) word.meaning.trim(),
      for (final m in word.meanings)
        if (m.trim().isNotEmpty && m.trim() != word.meaning.trim()) m.trim(),
    ];
    if (parts.isNotEmpty) return parts.join('\n\n');
  }
  return null;
}
