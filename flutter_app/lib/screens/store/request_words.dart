/// Request Words — styled dot-to-dot on Instagram Df7drROjDf6 (Plaud, by
/// rondesignlab): a moody navy canvas with a dot-matrix field, thin white
/// typography, frosted dark glass cards, mint-to-cyan gradient pill buttons,
/// dark outlined pills and pink highlight chips.
///
/// Step by step (Ribon, Dec 28): top tabs New request / My requests; New
/// request is Step 1 of 2 (details) then Step 2 of 2 (checkout), then a
/// confirmation. Each step fits one screen; nothing is stacked.
///
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/firebase.dart';
import '../../data/store_prices.dart';
import '../../data/word_requests.dart';
import '../../features/economy/economy_api.dart';
import '../../features/economy/play_billing.dart';
import '../nwsb_sign_in_sheet.dart';
import '../poster/poster_kit.dart' show inr;

void openRequestWords(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RequestWordsScreen()));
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

const _navy = Color(0xFF070E1C);
const _white = Color(0xFFF6F8FC);
const _muted = Color(0xA6FFFFFF);
const _pink = Color(0xFFB5486A);
const _mintGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFF4FB3D9), Color(0xFF4FC3B0), Color(0xFF7FD3A6)],
);

TextStyle _t(
  double size, {
  FontWeight weight = FontWeight.w300,
  Color color = _white,
  double? height,
  double letterSpacing = 0,
}) => TextStyle(
  fontFamily: 'Outfit',
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
);

class _RequestWordsScreenState extends State<RequestWordsScreen> {
  final _word = TextEditingController();
  final _notes = TextEditingController();
  final _search = TextEditingController();
  String _kind = 'word';
  bool _busy = false;
  String _query = '';
  String? _error;

  /// 0 = New request, 1 = My requests.
  int _tab = 0;

  /// 1 = details, 2 = checkout, 3 = paid confirmation.
  int _step = 1;
  String _paidWord = '';
  String _paidKind = 'word';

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

  void _continue() {
    FocusScope.of(context).unfocus();
    if (_word.text.trim().isEmpty) {
      setState(
        () => _error = _kind == 'meaning'
            ? 'Type the word whose meaning you want.'
            : 'Type the word you want.',
      );
      return;
    }
    AppHaptics.selection();
    setState(() {
      _error = null;
      _step = 2;
    });
  }

  void _editDetails() {
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  void _back() {
    if (_tab == 0 && _step == 2) {
      _editDetails();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _payAndSend() async {
    final word = _word.text.trim();
    if (word.isEmpty) {
      _editDetails();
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
      _paidWord = word;
      _paidKind = kind;
      _word.clear();
      _notes.clear();
      setState(() => _step = 3);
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

  void _requestAnother() {
    setState(() {
      _tab = 0;
      _step = 1;
      _kind = 'word';
      _error = null;
    });
  }

  void _viewMine() {
    setState(() {
      _tab = 1;
      _step = 1;
      _query = '';
      _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !(_tab == 0 && _step == 2),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _editDetails();
      },
      child: Scaffold(
        key: const ValueKey('request-words-page'),
        backgroundColor: _navy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _Df7Backdrop(),
            ListenableBuilder(
              listenable: Listenable.merge([
                WordRequestStore.instance,
                StorePrices.instance,
              ]),
              builder: (context, _) {
                final canPop = Navigator.of(context).canPop();
                final showBack = canPop || (_tab == 0 && _step == 2);
                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 48,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 44,
                                child: showBack
                                    ? GestureDetector(
                                        key: const ValueKey(
                                          'request-words-back',
                                        ),
                                        behavior: HitTestBehavior.opaque,
                                        onTap: _back,
                                        child: const Align(
                                          alignment: Alignment.centerLeft,
                                          child: Icon(
                                            Icons.west_rounded,
                                            size: 22,
                                            color: _white,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              Expanded(
                                child: Text(
                                  'NowssB',
                                  key: const ValueKey('request-words-brand'),
                                  textAlign: TextAlign.center,
                                  style: _t(16, color: const Color(0xE6FFFFFF)),
                                ),
                              ),
                              const SizedBox(width: 44),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Request',
                                    key: const ValueKey('request-words-title'),
                                    style: _t(
                                      38,
                                      weight: FontWeight.w200,
                                      height: 1.02,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                  Text(
                                    'words',
                                    style: _t(
                                      38,
                                      weight: FontWeight.w400,
                                      height: 1.02,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _tabPill(0, 'New request', null)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _tabPill(
                                1,
                                'My requests',
                                WordRequestStore.instance.items.length,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: _tab == 1
                              ? _myRequests()
                              : switch (_step) {
                                  2 => _stepCheckout(),
                                  3 => _confirmation(),
                                  _ => _stepDetails(),
                                },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabPill(int tab, String label, int? count) {
    final selected = _tab == tab;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: ValueKey('request-words-tab-$tab'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          FocusScope.of(context).unfocus();
          setState(() {
            _tab = tab;
            if (tab == 0 && _step == 3) _step = 1;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: selected ? _mintGradient : null,
            color: selected ? null : const Color(0x4D0A1222),
            border: selected
                ? null
                : Border.all(color: const Color(0x40FFFFFF)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(15.5, weight: FontWeight.w400),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  constraints: const BoxConstraints(minWidth: 22),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: selected
                        ? const Color(0x33FFFFFF)
                        : const Color(0x1AFFFFFF),
                  ),
                  child: Text(
                    '$count',
                    style: _t(11.5, weight: FontWeight.w500),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepLabel(int step) => Row(
    children: [
      Text(
        'Step $step of 2',
        key: ValueKey('request-words-step-$step'),
        style: _t(13, color: _muted, letterSpacing: 0.2),
      ),
      const SizedBox(width: 12),
      for (var i = 1; i <= 2; i++) ...[
        Expanded(
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: i <= step ? _mintGradient : null,
              color: i <= step ? null : const Color(0x26FFFFFF),
            ),
          ),
        ),
        if (i == 1) const SizedBox(width: 6),
      ],
    ],
  );

  Widget _mintButton({
    required Key key,
    required String label,
    required VoidCallback? onTap,
    bool busy = false,
  }) {
    final enabled = onTap != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: enabled || busy ? 1 : 0.45,
          child: Container(
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: _mintGradient,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x5536B7B0),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(label, style: _t(16, weight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }

  Widget _outlineButton({
    required Key key,
    required String label,
    required VoidCallback onTap,
  }) => GestureDetector(
    key: key,
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: const Color(0x4D0A1222),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
      child: Text(label, style: _t(15.5, weight: FontWeight.w400)),
    ),
  );

  /// Scrolls only if the keyboard or a very short screen leaves no room.
  Widget _fit(Widget child) => LayoutBuilder(
    builder: (context, c) => SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight),
        child: IntrinsicHeight(child: child),
      ),
    ),
  );

  Widget _stepDetails() {
    final meaning = _kind == 'meaning';
    final hasWord = _word.text.trim().isNotEmpty;
    return _fit(
      Column(
        key: const ValueKey('request-words-step1'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepLabel(1),
          const SizedBox(height: 14),
          _glass(
            key: const ValueKey('request-words-form'),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Details',
                  style: _t(20, weight: FontWeight.w300, letterSpacing: -0.2),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _typePill('word', 'Word')),
                    const SizedBox(width: 10),
                    Expanded(child: _typePill('meaning', 'Meaning')),
                  ],
                ),
                const SizedBox(height: 16),
                _label('Word'),
                TextField(
                  key: const ValueKey('request-words-word-field'),
                  controller: _word,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _error = null),
                  style: _t(16),
                  cursorColor: _white,
                  decoration: _field('e.g. Serenity, Courage, Ananda…'),
                ),
                const SizedBox(height: 12),
                _label('Language or notes (optional)'),
                TextField(
                  key: const ValueKey('request-words-notes-field'),
                  controller: _notes,
                  maxLines: 2,
                  style: _t(14.5),
                  cursorColor: _white,
                  decoration: _field(
                    'Language, how it is used, anything we should know…',
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  meaning
                      ? 'Tell us the word. The NowssB team adds its meaning for you.'
                      : 'Tell us the word you need. The NowssB team makes it for you.',
                  style: _t(12.5, color: _muted, height: 1.35),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    key: const ValueKey('request-words-error'),
                    style: _t(12.5, color: const Color(0xFFFFA3B5)),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 14),
          _mintButton(
            key: const ValueKey('request-words-continue'),
            label: 'Continue',
            onTap: hasWord ? _continue : () => _continue(),
          ),
        ],
      ),
    );
  }

  Widget _stepCheckout() {
    final meaning = _kind == 'meaning';
    final price = _price;
    final priceText = price <= 0 ? 'Free' : inr(price);
    final notes = _notes.text.trim();
    Widget row(String l, String v, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              l,
              style: _t(
                strong ? 15 : 13.5,
                color: strong ? _white : _muted,
                weight: strong ? FontWeight.w500 : FontWeight.w300,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _t(
                strong ? 20 : 14.5,
                weight: strong ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
    return _fit(
      Column(
        key: const ValueKey('request-words-step2'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepLabel(2),
          const SizedBox(height: 14),
          _glass(
            key: const ValueKey('request-words-checkout'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Checkout',
                        style: _t(
                          20,
                          weight: FontWeight.w300,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    GestureDetector(
                      key: const ValueKey('request-words-edit'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _editDetails,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Text(
                          'Edit',
                          style:
                              _t(
                                14,
                                weight: FontWeight.w500,
                                color: const Color(0xFF9FF0D8),
                              ).copyWith(
                                decoration: TextDecoration.underline,
                                decorationColor: const Color(0xFF9FF0D8),
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                row('Word', _word.text.trim()),
                row('Type', meaning ? 'Meaning request' : 'Word request'),
                if (notes.isNotEmpty) row('Notes', notes),
                const Divider(color: Color(0x1FFFFFFF), height: 20),
                row(
                  meaning ? 'Prepaid meaning request' : 'Prepaid word request',
                  priceText,
                ),
                row('Order type', 'Prepaid'),
                const Divider(color: Color(0x1FFFFFFF), height: 20),
                row('You pay', priceText, strong: true),
                const SizedBox(height: 6),
                Text(
                  'Your request goes to the NowssB team as soon as the payment is done.',
                  style: _t(12, color: _muted, height: 1.35),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    key: const ValueKey('request-words-error'),
                    style: _t(12.5, color: const Color(0xFFFFA3B5)),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 14),
          _mintButton(
            key: const ValueKey('request-words-pay'),
            label: _signedIn ? 'Pay now' : 'Sign in to pay',
            onTap: _payAndSend,
            busy: _busy,
          ),
        ],
      ),
    );
  }

  Widget _confirmation() {
    return _fit(
      Column(
        key: const ValueKey('request-words-confirmation'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: _mintGradient,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Request sent',
            textAlign: TextAlign.center,
            style: _t(28, weight: FontWeight.w300, letterSpacing: -0.4),
          ),
          const SizedBox(height: 8),
          Text(
            'Paid. Your ${_paidKind == 'meaning' ? 'meaning' : 'word'} request for "$_paidWord" was sent to the NowssB team.',
            key: const ValueKey('request-words-done'),
            textAlign: TextAlign.center,
            style: _t(14.5, color: _muted, height: 1.4),
          ),
          const Spacer(),
          _mintButton(
            key: const ValueKey('request-words-view-mine'),
            label: 'View in My requests',
            onTap: _viewMine,
          ),
          const SizedBox(height: 10),
          _outlineButton(
            key: const ValueKey('request-words-another'),
            label: 'Request another',
            onTap: _requestAnother,
          ),
        ],
      ),
    );
  }

  Widget _myRequests() {
    final all = WordRequestStore.instance.items;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final r in all)
        if (q.isEmpty ||
            r.word.toLowerCase().contains(q) ||
            r.notes.toLowerCase().contains(q))
          r,
    ];
    return Column(
      key: const ValueKey('request-words-mine'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _searchField(),
        const SizedBox(height: 14),
        Expanded(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    q.isEmpty
                        ? 'No requests yet. Your prepaid requests show up here.'
                        : 'No requests match "$_query".',
                    style: _t(14, color: _muted),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _recentRow(shown[i]),
                ),
        ),
      ],
    );
  }

  Widget _glass({
    required Widget child,
    Key? key,
    EdgeInsets padding = const EdgeInsets.all(20),
    double radius = 32,
  }) {
    return ClipRRect(
      key: key,
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xB31B2740), Color(0xCC0E1729)],
            ),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _searchField() => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 18),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      color: const Color(0x660A1222),
      border: Border.all(color: const Color(0x33FFFFFF)),
    ),
    child: TextField(
      key: const ValueKey('request-words-search-field'),
      controller: _search,
      onChanged: (v) => setState(() => _query = v),
      style: _t(14),
      cursorColor: _white,
      decoration: InputDecoration(
        hintText: 'Search your requests',
        hintStyle: _t(14, color: _muted),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    ),
  );

  Widget _typePill(String kind, String label) {
    final selected = _kind == kind;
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: selected ? _mintGradient : null,
            color: selected ? null : const Color(0x4D0A1222),
            border: selected
                ? null
                : Border.all(color: const Color(0x40FFFFFF)),
          ),
          child: Text(label, style: _t(15.5, weight: FontWeight.w400)),
        ),
      ),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: _t(14.5, color: const Color(0x66FFFFFF)),
    filled: true,
    fillColor: const Color(0x66070E1C),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: Color(0x1FFFFFFF)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: Color(0x1FFFFFFF)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: Color(0xAA8FE3D0), width: 1.2),
    ),
  );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(t, style: _t(13, color: _muted)),
  );

  Widget _recentRow(WordRequest r) {
    final status = r.fulfilled
        ? 'Fulfilled'
        : r.paid
        ? 'Paid · In review'
        : 'In review';
    final kindLabel = r.kind == 'meaning' ? 'Meaning request' : 'Word request';
    return _glass(
      key: ValueKey('request-words-recent-${r.id}'),
      radius: 28,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x66070E1C),
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
            child: Icon(
              r.fulfilled
                  ? Icons.check_rounded
                  : r.kind == 'meaning'
                  ? Icons.menu_book_rounded
                  : Icons.edit_note_rounded,
              size: 20,
              color: _white,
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
                  style: _t(16, weight: FontWeight.w400),
                ),
                const SizedBox(height: 2),
                Text(
                  kindLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.5, color: _muted),
                ),
                if (r.notes.isNotEmpty)
                  Text(
                    r.notes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(12, color: const Color(0x66FFFFFF)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: r.fulfilled
                  ? const Color(0x5536B7B0)
                  : _pink.withValues(alpha: 0.85),
            ),
            child: Text(status, style: _t(11.5, weight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

/// Moody navy canvas with the reference's dot-matrix field fading down
/// from the top, plus soft pink and mint glows.
class _Df7Backdrop extends StatelessWidget {
  const _Df7Backdrop();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B1730), Color(0xFF070E1C), Color(0xFF050A14)],
        ),
      ),
      child: CustomPaint(painter: _Df7DotsPainter(), child: SizedBox.expand()),
    );
  }
}

class _Df7DotsPainter extends CustomPainter {
  const _Df7DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final glowPink = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.95, size.height * 0.18),
        size.width * 0.7,
        [const Color(0x33E0457B), const Color(0x00E0457B)],
      );
    canvas.drawRect(Offset.zero & size, glowPink);
    final glowMint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.0, size.height * 0.85),
        size.width * 0.8,
        [const Color(0x2E3FC7B1), const Color(0x003FC7B1)],
      );
    canvas.drawRect(Offset.zero & size, glowMint);

    const step = 14.0;
    final dot = Paint();
    for (var y = step / 2; y < size.height; y += step) {
      final fade = (1 - y / (size.height * 0.75)).clamp(0.0, 1.0);
      if (fade <= 0) break;
      for (var x = step / 2; x < size.width; x += step) {
        // Dots grow toward the upper right, like the reference halftone.
        final side = 0.55 + 0.45 * (x / size.width);
        dot.color = const Color(0xFFB9C8E6)
            .withValues(alpha: 0.22 * fade * side);
        canvas.drawCircle(Offset(x, y), 1.1 + 1.3 * fade * side, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Df7DotsPainter oldDelegate) => false;
}
