/// Request Words — two-reel design (Ribon, Dec 29):
/// - Request section (landing hub & My Requests): matched to Instagram
///   Dhf4kPTpNsW (HubSpot CRM by rondesignlab) — warm alabaster canvas,
///   circular back button + date + avatar header, "Your Requests" title with
///   count, pill tabs, and luminous multi-tone aurora liquid-glass cards
///   (Ocean Blue & Warm Amber/Olive-Moss/Coral & Rose-Peach) with 3D frosted
///   icon circles, top-right glass bell/arrow controls, and bottom frosted
///   Status pill + circular action buttons.
/// - Act of requesting (step-by-step flow): matched to Instagram Df7drROjDf6
///   (Plaud by rondesignlab) — deep midnight-navy dot-matrix canvas, top-right
///   outlined step-dots pill, ultra-thin glowing white step/price numerals,
///   glowing coral-pink frosted capsule, rose-pink highlighted text chips,
///   mint-to-cyan halftone-dot gradient primary pill, and dark outlined
///   secondary pill.
///
/// Step by step: one tab or step per screen, no long scrolling pages.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../../data/firebase.dart';
import '../../data/store_prices.dart';
import '../../data/word_requests.dart';
import '../../widgets/nowssb_icon.dart';
import '../../widgets/user_avatar.dart';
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

// ── Dhf4kPTpNsW palette (Request Section) ────────────────────────────────────
const _alabaster = Color(0xFFF1F2EE);
const _ink = Color(0xFF17191E);
const _inkMuted = Color(0xFF8C908D);
const _coralDot = Color(0xFFFF5A79);

// ── Df7drROjDf6 palette (Act of Requesting) ──────────────────────────────────
const _navy = Color(0xFF060C18);
const _white = Color(0xFFF6F8FC);
const _muted = Color(0xA6FFFFFF);
const _pinkHighlight = Color(0xFFB84B6E);
const _mintGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFF4AA8CF), Color(0xFF4BC4B2), Color(0xFF78D3A8)],
);

enum _AuroraTone { oceanBlue, amberMoss, rosePeach }

enum _MyFilter { all, active, delivered }

TextStyle _t(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = _white,
  double? height,
  double letterSpacing = 0,
  List<Shadow>? shadows,
  String fontFamily = 'Outfit',
}) => TextStyle(
  fontFamily: fontFamily,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
  shadows: shadows,
);

String _todayLabel() {
  final now = DateTime.now();
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${now.day} ${months[now.month - 1]}';
}

String _shortDate(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]}';
}

class _RequestWordsScreenState extends State<RequestWordsScreen> {
  final _word = TextEditingController();
  final _notes = TextEditingController();
  final _search = TextEditingController();

  /// 0 = Request hub (Dhf4kPTpNsW), 1 = My requests (Dhf4kPTpNsW).
  int _tab = 0;

  /// Filter inside My Requests.
  _MyFilter _filter = _MyFilter.all;

  /// Whether the user is currently inside the Df7drROjDf6 requesting flow.
  bool _inFlow = false;

  /// 1 = details, 2 = review & pay, 3 = request sent confirmation.
  int _step = 1;

  String _kind = 'word';
  bool _busy = false;
  String _query = '';
  String? _error;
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

  num _priceFor(String kind) => StorePrices.instance.priceFor(
    'request:$kind',
    kind: kind == 'meaning' ? 'meaning' : 'word',
  );

  num get _price => _priceFor(_kind);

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

  String get _avatarInitial {
    if (!NwsbFirebase.ready) return 'R';
    try {
      final u = FirebaseAuth.instance.currentUser;
      final name = (u?.displayName ?? u?.email ?? '').trim();
      if (name.isNotEmpty) return name[0].toUpperCase();
    } catch (_) {}
    return 'R';
  }

  void _openFlow(String kind) {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    setState(() {
      _kind = kind;
      _inFlow = true;
      _step = 1;
      _error = null;
    });
  }

  void _closeFlow() {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    setState(() {
      _inFlow = false;
      _step = 1;
      _error = null;
    });
  }

  void _continueToReview() {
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
    AppHaptics.selection();
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  void _handleBack() {
    if (_inFlow) {
      if (_step == 2) {
        _editDetails();
      } else {
        _closeFlow();
      }
      return;
    }
    if (_tab == 1) {
      setState(() => _tab = 0);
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
    AppHaptics.selection();
    setState(() {
      _inFlow = true;
      _step = 1;
      _kind = 'word';
      _error = null;
    });
  }

  void _viewMine() {
    AppHaptics.selection();
    setState(() {
      _inFlow = false;
      _tab = 1;
      _step = 1;
      _query = '';
      _filter = _MyFilter.all;
      _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_inFlow && _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([
          WordRequestStore.instance,
          StorePrices.instance,
        ]),
        builder: (context, _) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _inFlow
                ? _buildRequestingFlow(context)
                : _buildRequestSection(context),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PART 1 — REQUEST SECTION (Instagram Dhf4kPTpNsW — HubSpot CRM look)
  // ═══════════════════════════════════════════════════════════════════════════

  TextStyle _hubText(
    double size, {
    FontWeight weight = FontWeight.w300,
    Color color = _ink,
    double? height,
    double letterSpacing = 0,
  }) =>
      _t(
        size,
        weight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFamily: 'Inter',
      );

  Widget _buildRequestSection(BuildContext context) {
    final items = WordRequestStore.instance.items;
    final countText = items.length == 1
        ? '1 request'
        : '${items.length} requests';

    return Scaffold(
      key: const ValueKey('request-words-page'),
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _alabaster,
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 46,
                    child: Row(
                      children: [
                        GestureDetector(
                          key: const ValueKey('request-words-back'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleBack,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const NowssbIcon(
                              'arrow_left',
                              size: 20,
                              color: _ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _todayLabel(),
                            key: const ValueKey('request-words-brand'),
                            style: _hubText(
                              16,
                              weight: FontWeight.w400,
                              color: const Color(0xFF3C403E),
                            ),
                          ),
                        ),
                        const _HeaderProfilePhoto(size: 44),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _tab == 0 ? 'Your Requests' : 'My Requests',
                        key: const ValueKey('request-words-title'),
                        style: _hubText(
                          32,
                          weight: FontWeight.w300,
                          letterSpacing: -0.8,
                          height: 1.02,
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        key: ValueKey(
                          _tab == 0
                              ? 'request-words-tab-1'
                              : 'request-words-tab-0',
                        ),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _tab = _tab == 0 ? 1 : 0);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            countText,
                            style: _hubText(
                              14,
                              weight: FontWeight.w300,
                              color: groveOn ? const Color(0xFFB0B4B1) : const Color(0xFF454D49),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _tab == 0
                        ? _buildHubCards(context)
                        : _buildMyRequestsTab(context),
                  ),
                ],
              ),
            ),
          ),
        ),
          ),
        ],
      ),
    );
  }

  /// Tab 0: Exact Dhf4kPTpNsW Slide 3 two-card aurora stack — fits 100% on one screen!
  Widget _buildHubCards(BuildContext context) {
    final wordPrice = inr(_priceFor('word'));
    final meaningPrice = inr(_priceFor('meaning'));
    final activeWordCount = WordRequestStore.instance.items
        .where((r) => r.kind != 'meaning' && !r.fulfilled)
        .length;
    final activeMeaningCount = WordRequestStore.instance.items
        .where((r) => r.kind == 'meaning' && !r.fulfilled)
        .length;

    return Column(
      key: const ValueKey('request-words-hub'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _DhfAuroraTaskCard(
            key: const ValueKey('request-words-card-word'),
            tone: _AuroraTone.oceanBlue,
            photoAsset: 'assets/request/avatar_word_header.jpg',
            statusPhotoAsset: 'assets/request/avatar_word_status.jpg',
            headerName: 'NowssB Studio',
            headerRole: 'Custom Word · Made for you',
            heroIcon: 'text',
            heroTitle: 'Request a Word',
            heroSubtitle: 'Prepaid · $wordPrice · 2 steps',
            statusLabel: activeWordCount > 0
                ? '$activeWordCount in queue'
                : 'Start request',
            hasNotifDot: false,
            showSecondAction: true,
            onTap: () => _openFlow('word'),
            onSecondaryTap: () => setState(() => _tab = 1),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _DhfAuroraTaskCard(
            key: const ValueKey('request-words-card-meaning'),
            tone: _AuroraTone.amberMoss,
            photoAsset: 'assets/request/avatar_meaning_header.jpg',
            statusPhotoAsset: 'assets/request/avatar_meaning_status.jpg',
            headerName: 'NowssB Studio',
            headerRole: 'Word Meaning · Deep guide',
            heroIcon: 'book',
            heroTitle: 'Request Meaning',
            heroSubtitle: 'Prepaid · $meaningPrice · 2 steps',
            statusLabel: activeMeaningCount > 0
                ? '$activeMeaningCount in queue'
                : 'Start request',
            hasNotifDot: false,
            showSecondAction: false,
            onTap: () => _openFlow('meaning'),
            onSecondaryTap: () => setState(() => _tab = 1),
          ),
        ),
      ],
    );
  }

  /// Tab 1: My Requests — Dhf4kPTpNsW light alabaster + filter pills + aurora cards.
  Widget _buildMyRequestsTab(BuildContext context) {
    final all = WordRequestStore.instance.items;
    final q = _query.trim().toLowerCase();
    final shown = all.where((r) {
      if (_filter == _MyFilter.active && r.fulfilled) return false;
      if (_filter == _MyFilter.delivered && !r.fulfilled) return false;
      if (q.isEmpty) return true;
      return r.word.toLowerCase().contains(q) ||
          r.notes.toLowerCase().contains(q) ||
          r.kind.toLowerCase().contains(q);
    }).toList();

    return Column(
      key: const ValueKey('request-words-mine'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search pill
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              const NowssbIcon('search', size: 19, color: _inkMuted),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: const ValueKey('request-words-search-field'),
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  style: _hubText(14, weight: FontWeight.w300, color: _ink),
                  cursorColor: _ink,
                  decoration: InputDecoration(
                    hintText: 'Search your requests',
                    hintStyle: _hubText(14, weight: FontWeight.w300, color: _inkMuted),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                  child: const NowssbIcon(
                    'close',
                    size: 18,
                    color: _inkMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Filter pills (Dhf4kPTpNsW Slide 5 style)
        Row(
          children: [
            _filterPill(_MyFilter.all, 'All', null),
            const SizedBox(width: 8),
            _filterPill(_MyFilter.active, 'In progress', null),
            const SizedBox(width: 8),
_filterPill(_MyFilter.delivered, 'Delivered', null),
          ],
        ),
        const SizedBox(height: 12),

        // Request cards list
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          all.isEmpty
                              ? 'No requests yet'
                              : 'No matching requests',
                          style: _t(18, weight: FontWeight.w500, color: _ink),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          all.isEmpty
                              ? 'Start a custom word or meaning request and track it here.'
                              : 'Try another search term or filter.',
                          textAlign: TextAlign.center,
                          style: _t(13.5, color: _inkMuted, height: 1.4),
                        ),
                        if (all.isEmpty) ...[
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => _openFlow('word'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: _ink,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Text(
                                'Request a Word',
                                style: _t(14, weight: FontWeight.w500),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _buildRequestItemCard(shown[i], i),
                ),
        ),
      ],
    );
  }

  Widget _filterPill(_MyFilter f, String label, Color? dotColor) {
    final selected = _filter == f;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        setState(() => _filter = f);
      },
      child: Padding(
        padding: const EdgeInsets.only(right: 16, top: 4, bottom: 6),
        child: Text(
          label,
          style: _hubText(
            14,
            weight: selected ? FontWeight.w400 : FontWeight.w300,
            color: selected ? _ink : (groveOn ? const Color(0xFFB0B4B1) : const Color(0xFF454D49)),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestItemCard(WordRequest r, int index) {
    final tone = r.fulfilled
        ? _AuroraTone.rosePeach
        : (r.kind == 'meaning'
              ? _AuroraTone.amberMoss
              : _AuroraTone.oceanBlue);
    final kindLabel = r.kind == 'meaning' ? 'Meaning' : 'Custom Word';
    final statusText = r.fulfilled ? 'Delivered' : 'In progress';
    final priceText = r.price != null ? ' · ${inr(r.price!)}' : '';

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(
        painter: _AuroraCardPainter(tone: tone),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _PhotoDot(
                    asset: _requestRowPhoto(index),
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kindLabel,
                          style: _hubText(13, weight: FontWeight.w400),
                        ),
                        Text(
                          '${_shortDate(r.createdAt)}$priceText',
                          style: _hubText(
                            11.5,
                            weight: FontWeight.w300,
                            color: Colors.white.withValues(alpha: 0.80),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          statusText,
                          style: _hubText(11.5, weight: FontWeight.w300),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                r.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _hubText(24, weight: FontWeight.w300, letterSpacing: -0.4),
              ),
              if (r.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  r.notes.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _hubText(13, weight: FontWeight.w300, color: Colors.white.withValues(alpha: 0.82)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PART 2 — ACT OF REQUESTING (Instagram Df7drROjDf6 — Plaud step-by-step)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildRequestingFlow(BuildContext context) {
    final activeDot = _step.clamp(1, 3);
    return Scaffold(
      key: const ValueKey('request-words-flow'),
      backgroundColor: _navy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _Df7Backdrop(),
          const _FlowCenterpiece(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar (exact Df7drROjDf6 Slide 1: wordmark left, outlined step-dots pill right)
                      SizedBox(
                        height: 46,
                        child: Row(
                          children: [
                            GestureDetector(
                              key: const ValueKey('request-words-flow-back'),
                              behavior: HitTestBehavior.opaque,
                              onTap: _handleBack,
                              child: Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.centerLeft,
                                child: const Icon(
                                  Icons.west_rounded,
                                  size: 22,
                                  color: _white,
                                ),
                              ),
                            ),
                            Text(
                              'Request',
                              key: const ValueKey('request-words-flow-brand'),
                              style: _t(
                                19,
                                weight: FontWeight.w300,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const Spacer(),
                            // Outlined top-right dots pill (exact Df7drROjDf6 Slide 1!)
                            Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: Colors.white.withValues(alpha: 0.04),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(3, (i) {
                                  final on = (i + 1) == activeDot;
                                  final done = (i + 1) < activeDot;
                                  return Container(
                                    margin: EdgeInsets.only(
                                      left: i == 0 ? 0 : 6,
                                    ),
                                    width: on ? 6 : 4,
                                    height: on ? 6 : 4,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: on
                                          ? Colors.white
                                          : Colors.white.withValues(
                                              alpha: done ? 0.65 : 0.30,
                                            ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: switch (_step) {
                          2 => _buildStepCheckout(),
                          3 => _buildStepConfirmation(),
                          _ => _buildStepDetails(),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Step 1 of 2 — Enter word & optional notes (fits 100% on one screen).
  Widget _buildStepDetails() {
    final isMeaning = _kind == 'meaning';
    return Column(
      key: const ValueKey('request-words-step1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero strip: huge thin numeral on the left, pendant stays visible
        SizedBox(
          height: 168,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '01',
                        style: _t(
                          86,
                          weight: FontWeight.w200,
                          height: 1.0,
                          letterSpacing: -2,
                          shadows: const [
                            Shadow(color: Color(0x66FFFFFF), blurRadius: 16),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/02',
                        style: _t(
                          18,
                          weight: FontWeight.w200,
                          color: Colors.white.withValues(alpha: 0.42),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isMeaning ? 'Word meaning' : 'Custom word',
                    style: _t(13, weight: FontWeight.w300, color: _muted),
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 168,
                child: Row(
                  children: [
                    Expanded(child: _kindPill('word', 'Word')),
                    const SizedBox(width: 8),
                    Expanded(child: _kindPill('meaning', 'Meaning')),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Spacer(),

        // Compact input card, kept low over the lower pendant
        _Df7GlassCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('request-words-word-field'),
                controller: _word,
                textCapitalization: TextCapitalization.words,
                style: _t(18, weight: FontWeight.w400),
                cursorColor: const Color(0xFF4BC4B2),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: 'e.g. Ananda, Serenity',
                  hintStyle: _t(
                    16,
                    weight: FontWeight.w300,
                    color: Colors.white.withValues(alpha: 0.34),
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: Color(0xFF4BC4B2),
                      width: 1.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('request-words-notes-field'),
                controller: _notes,
                maxLines: 1,
                minLines: 1,
                style: _t(14.5, weight: FontWeight.w300),
                cursorColor: const Color(0xFF4BC4B2),
                decoration: InputDecoration(
                  hintText: 'Notes (optional)',
                  hintStyle: _t(
                    14,
                    weight: FontWeight.w300,
                    color: Colors.white.withValues(alpha: 0.34),
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: Color(0xFF4BC4B2),
                      width: 1.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 10),
          _pinkHighlightChip(
            _error!,
            key: const ValueKey('request-words-error'),
          ),
        ],

        const SizedBox(height: 12),

        // Bottom dual pills (EXACT Df7drROjDf6 Slide 1 & 4!)
        _Df7MintPrimaryButton(
          key: const ValueKey('request-words-continue'),
          label: 'Continue',
          onTap: _continueToReview,
        ),
        const SizedBox(height: 12),
        _Df7DarkOutlineButton(
          label: 'Back to Requests',
          onTap: _closeFlow,
        ),
      ],
    );
  }

  /// Step 2 of 2 — Review & Prepaid Checkout (fits 100% on one screen).
  Widget _buildStepCheckout() {
    final word = _word.text.trim();
    final notes = _notes.text.trim();
    final isMeaning = _kind == 'meaning';
    final priceText = inr(_price);

    return Column(
      key: const ValueKey('request-words-step2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero strip: thin price on the left, pendant stays visible
        SizedBox(
          height: 168,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    priceText,
                    style: _t(
                      54,
                      weight: FontWeight.w200,
                      height: 1.0,
                      letterSpacing: -1.5,
                      shadows: const [
                        Shadow(color: Color(0x66FFFFFF), blurRadius: 16),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Step 2 of 2 · Prepaid',
                    style: _t(13, weight: FontWeight.w300, color: _muted),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),

        // Compact summary, kept low so the pendant stays mostly visible
        _Df7GlassCard(
          key: const ValueKey('request-words-checkout'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Request summary',
                    style: _t(13, weight: FontWeight.w400, color: _muted),
                  ),
                  const Spacer(),
                  GestureDetector(
                    key: const ValueKey('request-words-edit'),
                    onTap: _busy ? null : _editDetails,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        'Edit',
                        style: _t(12.5, weight: FontWeight.w400),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _pinkHighlightChip(
                    '${isMeaning ? "Meaning" : "Word"}: $word',
                  ),
                  const Spacer(),
                  Text(
                    priceText,
                    style: _t(18, weight: FontWeight.w500),
                  ),
                ],
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  notes,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, weight: FontWeight.w300, color: _muted),
                ),
              ],
            ],
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 12),
          _pinkHighlightChip(
            _error!,
            key: const ValueKey('request-words-error'),
          ),
        ],

        const SizedBox(height: 12),

        // Bottom dual pills (EXACT Df7drROjDf6 Slide 1 & 4!)
        _Df7MintPrimaryButton(
          key: const ValueKey('request-words-pay'),
          label: _busy
              ? 'Processing...'
              : (_signedIn
                    ? 'Pay $priceText'
                    : 'Sign in to pay $priceText'),
          onTap: _busy ? null : _payAndSend,
        ),
        const SizedBox(height: 12),
        _Df7DarkOutlineButton(
          label: 'Edit details',
          onTap: _busy ? null : _editDetails,
        ),
      ],
    );
  }

  /// Step 3 — Confirmation (fits 100% on one screen).
  Widget _buildStepConfirmation() {
    final isMeaning = _paidKind == 'meaning';
    return Column(
      key: const ValueKey('request-words-confirmation'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(flex: 8),
        // Small readout beside the pendant, not a badge over it.
        Align(
          alignment: Alignment.centerLeft,
          child: Row(
            key: const ValueKey('request-words-done'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Sent',
                style: _t(16, weight: FontWeight.w300, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Request sent',
          textAlign: TextAlign.center,
          style: _t(
            34,
            weight: FontWeight.w200,
            color: Colors.white,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Your ${isMeaning ? "meaning" : "word"} request for $_paidWord is in our studio queue.',
          textAlign: TextAlign.center,
          style: _t(15, weight: FontWeight.w300, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          'Track its status anytime in My requests.',
          textAlign: TextAlign.center,
          style: _t(
            14,
            weight: FontWeight.w300,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
        const SizedBox(height: 16),
        _Df7MintPrimaryButton(
          key: const ValueKey('request-words-view-mine'),
          label: 'View in My requests',
          onTap: _viewMine,
        ),
        const SizedBox(height: 12),
        _Df7DarkOutlineButton(
          label: 'Request another',
          onTap: _requestAnother,
        ),
      ],
    );
  }

  Widget _kindPill(String kind, String label) {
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          color: selected
              ? _pinkHighlight.withValues(alpha: 0.90)
              : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.20),
          ),
        ),
        child: Text(
          label,
          style: _t(
            14.5,
            weight: selected ? FontWeight.w500 : FontWeight.w300,
          ),
        ),
      ),
    );
  }

  /// Rose-pink highlighted pill from Df7drROjDf6 Slide 7.
  Widget _pinkHighlightChip(String text, {Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _pinkHighlight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: _t(14, weight: FontWeight.w400, height: 1.3),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Dhf4kPTpNsW COMPONENTS — Multi-tone Aurora Liquid-Glass Task Cards
// ═════════════════════════════════════════════════════════════════════════════

class _HeaderProfilePhoto extends StatelessWidget {
  const _HeaderProfilePhoto({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfilePhoto.instance,
      builder: (context, _) {
        final path = ProfilePhoto.instance.filePath;
        final url = ProfilePhoto.instance.networkUrl;
        Widget image;
        if (path != null && path.startsWith('assets/')) {
          image = Image.asset(path, fit: BoxFit.cover);
        } else if (path != null) {
          image = Image.file(File(path), fit: BoxFit.cover);
        } else if (url != null) {
          image = Image.network(url, fit: BoxFit.cover);
        } else {
          image = Image.asset(
            'assets/request/avatar_profile_fallback.jpg',
            fit: BoxFit.cover,
          );
        }
        return Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(size * 0.32),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.26),
            child: image,
          ),
        );
      },
    );
  }
}


String _requestRowPhoto(int index) {
  const photos = [
    'assets/request/avatar_row_meaning.jpg',
    'assets/request/avatar_row_delivered.jpg',
    'assets/request/avatar_row_progress.jpg',
  ];
  return photos[index % photos.length];
}

class _PhotoDot extends StatelessWidget {
  const _PhotoDot({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.72), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

class _DhfAuroraTaskCard extends StatelessWidget {
  const _DhfAuroraTaskCard({
    super.key,
    required this.tone,
    required this.photoAsset,
    required this.statusPhotoAsset,
    required this.headerName,
    required this.headerRole,
    required this.heroIcon,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.statusLabel,
    required this.hasNotifDot,
    required this.showSecondAction,
    required this.onTap,
    required this.onSecondaryTap,
  });

  final _AuroraTone tone;
  final String photoAsset;
  final String statusPhotoAsset;
  final String headerName;
  final String headerRole;
  final String heroIcon;
  final String heroTitle;
  final String heroSubtitle;
  final String statusLabel;
  final bool hasNotifDot;
  final bool showSecondAction;
  final VoidCallback onTap;
  final VoidCallback onSecondaryTap;

  TextStyle _cardText(
    double size, {
    FontWeight weight = FontWeight.w300,
    Color color = Colors.white,
    double? height,
    double letterSpacing = 0,
  }) =>
      _t(
        size,
        weight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFamily: 'Inter',
      );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: CustomPaint(
            painter: _AuroraCardPainter(tone: tone),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.38),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _PhotoDot(asset: photoAsset, size: 42),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              headerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _cardText(15, weight: groveOn ? FontWeight.w400 : FontWeight.w500, color: (!groveOn && (tone == _AuroraTone.amberMoss || tone == _AuroraTone.rosePeach)) ? const Color(0xFF2B2115) : Colors.white),
                            ),
                            Text(
                              headerRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _cardText(
                                12,
                                color: (!groveOn && (tone == _AuroraTone.amberMoss || tone == _AuroraTone.rosePeach)) ? const Color(0xFF2B2115) : (groveOn ? Colors.white.withValues(alpha: 0.78) : Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _FrostedCircleBtn(
                        icon: 'bell',
                        showDot: hasNotifDot,
                        onTap: onSecondaryTap,
                      ),
                      const SizedBox(width: 8),
                      _FrostedCircleBtn(
                        icon: 'arrow_up_right',
                        onTap: onTap,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: const Alignment(-0.35, -0.4),
                            radius: 0.95,
                            colors: [
                              Colors.white.withValues(alpha: 0.34),
                              Colors.white.withValues(alpha: 0.12),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.46),
                            width: 1.1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: NowssbIcon(
                          heroIcon,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              heroTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _cardText(
                                26,
                                weight: FontWeight.w300,
                                letterSpacing: -0.5,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              heroSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _cardText(
                                13,
                                color: Colors.white.withValues(alpha: 0.82),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Status',
                    style: _cardText(
                      11.5,
                      weight: groveOn ? FontWeight.w300 : FontWeight.w500,
                      color: (!groveOn && (tone == _AuroraTone.amberMoss || tone == _AuroraTone.rosePeach)) ? const Color(0xFF2B2115) : (groveOn ? Colors.white.withValues(alpha: 0.72) : Colors.white),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: Colors.white.withValues(alpha: 0.16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.42),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              _PhotoDot(asset: statusPhotoAsset, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  statusLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _cardText(14, weight: FontWeight.w300, color: (!groveOn && (tone == _AuroraTone.amberMoss || tone == _AuroraTone.rosePeach)) ? const Color(0xFF2B2115) : Colors.white),
                                ),
                              ),
                              const NowssbIcon(
                                'chevron_down',
                                size: 18,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _FrostedCircleBtn(
                        size: 48,
                        icon: 'mail',
                        onTap: onTap,
                      ),
                      if (showSecondAction) ...[
                        const SizedBox(width: 8),
                        _FrostedCircleBtn(
                          size: 48,
                          icon: 'video',
                          onTap: onTap,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedCircleBtn extends StatelessWidget {
  const _FrostedCircleBtn({
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.showDot = false,
  });

  final String icon;
  final VoidCallback onTap;
  final double size;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.36),
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            NowssbIcon(icon, size: size * 0.46, color: Colors.white),
            if (showDot)
              Positioned(
                top: size * 0.22,
                right: size * 0.24,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: _coralDot,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Paints the rich multi-tone blurred atmospheric aurora gradients from
/// Dhf4kPTpNsW Slides 1, 3, 6 & 7.
class _AuroraCardPainter extends CustomPainter {
  const _AuroraCardPainter({required this.tone});

  final _AuroraTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (tone) {
      case _AuroraTone.oceanBlue:
        // Sampled from Dhf4kPTpNsW slide 3 top card / ref_blue.png.
        canvas.drawRect(rect, Paint()..color = const Color(0xFF3A74B8));
        // cooler crown, still blue, not grey wash
        _blob(canvas, size, const Offset(0.38, -0.04), 0.62, const Color(0xFF8EADC8), 0.78);
        _blob(canvas, size, const Offset(0.06, 0.04), 0.40, const Color(0xFF6E9AD0), 0.70);
        // saturated blue left
        _blob(canvas, size, const Offset(-0.04, 0.34), 0.56, const Color(0xFF2F6FCB), 1.0);
        _blob(canvas, size, const Offset(0.14, 0.46), 0.40, const Color(0xFF2C68B4), 0.82);
        // cyan upper right
        _blob(canvas, size, const Offset(0.98, 0.08), 0.50, const Color(0xFF3AA4BE), 0.92);
        // distinct green-teal band running through the middle
        _blob(canvas, size, const Offset(0.62, 0.42), 0.36, const Color(0xFF1E7C74), 0.78);
        _blob(canvas, size, const Offset(0.86, 0.46), 0.40, const Color(0xFF146E6C), 0.95);
        _blob(canvas, size, const Offset(1.04, 0.52), 0.38, const Color(0xFF0F6668), 0.98);
        _blob(canvas, size, const Offset(0.96, 0.64), 0.30, const Color(0xFF18746C), 0.70);
        // brighter milky-white glass sheen, kept as a band rather than a wash
        _blob(canvas, size, const Offset(0.42, 0.74), 0.34, const Color(0xFFF8FCFD), 0.78);
        _blob(canvas, size, const Offset(0.50, 0.78), 0.22, const Color(0xFFFFFFFF), 0.55);
        // deeper blue bottom left, teal bottom right
        _blob(canvas, size, const Offset(0.00, 1.04), 0.46, const Color(0xFF245888), 0.94);
        _blob(canvas, size, const Offset(0.48, 1.06), 0.36, const Color(0xFF3A6E92), 0.40);
        _blob(canvas, size, const Offset(1.02, 1.02), 0.44, const Color(0xFF14646C), 0.94);
      case _AuroraTone.amberMoss:
        // Sampled from Dhf4kPTpNsW slide 3 bottom card.
        canvas.drawRect(rect, Paint()..color = const Color(0xFFE6CC8C));
        _blob(canvas, size, const Offset(0.20, -0.02), 0.55, const Color(0xFFF0DCAA), 0.95);
        _blob(canvas, size, const Offset(0.92, 0.02), 0.48, const Color(0xFFF0C888), 0.88);
        _blob(canvas, size, const Offset(0.06, 0.30), 0.42, const Color(0xFFE8D090), 0.75);
        // olive-green centre
        _blob(canvas, size, const Offset(0.46, 0.46), 0.40, const Color(0xFF3A6A02), 1.0);
        _blob(canvas, size, const Offset(0.52, 0.50), 0.30, const Color(0xFF355C02), 0.90);
        _blob(canvas, size, const Offset(0.36, 0.42), 0.26, const Color(0xFF6E7A10), 0.55);
        // golden sides
        _blob(canvas, size, const Offset(0.04, 0.58), 0.36, const Color(0xFFD4A84A), 0.55);
        _blob(canvas, size, const Offset(0.96, 0.46), 0.36, const Color(0xFFE0B86A), 0.62);
        // amber lower middle
        _blob(canvas, size, const Offset(0.50, 0.72), 0.42, const Color(0xFFD48420), 0.78);
        _blob(canvas, size, const Offset(0.78, 0.78), 0.34, const Color(0xFFC87418), 0.55);
        // richer coral bottom, sampled from ref_amber.png
        _blob(canvas, size, const Offset(0.50, 1.02), 0.62, const Color(0xFFF08A58), 1.0);
        _blob(canvas, size, const Offset(0.42, 0.92), 0.40, const Color(0xFFE87848), 0.72);
        _blob(canvas, size, const Offset(0.16, 1.00), 0.40, const Color(0xFFE89062), 0.80);
        _blob(canvas, size, const Offset(0.88, 0.98), 0.40, const Color(0xFFE07A4E), 0.78);
      case _AuroraTone.rosePeach:
        canvas.drawRect(
          rect,
          Paint()..color = const Color(0xFFE7A184),
        );
        _blob(canvas, size, const Offset(0.12, 0.08), 0.55, const Color(0xFFF6C7A4), 0.90);
        _blob(canvas, size, const Offset(0.55, 0.42), 0.50, const Color(0xFFD46A7D), 0.78);
        _blob(canvas, size, const Offset(0.88, 0.86), 0.58, const Color(0xFFB33E6D), 0.86);
        _blob(canvas, size, const Offset(0.30, 0.80), 0.42, const Color(0xFFE8B0A0), 0.55);
    }
  }

  void _blob(
    Canvas canvas,
    Size size,
    Offset relCenter,
    double relRadius,
    Color color,
    double opacity,
  ) {
    final center = Offset(size.width * relCenter.dx, size.height * relCenter.dy);
    final radius = math.max(size.width, size.height) * relRadius;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraCardPainter oldDelegate) =>
      oldDelegate.tone != tone;
}

// ═════════════════════════════════════════════════════════════════════════════
// Df7drROjDf6 COMPONENTS — Plaud Dark Navy Dot-Matrix Flow
// ═════════════════════════════════════════════════════════════════════════════

class _Df7Backdrop extends StatelessWidget {
  const _Df7Backdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/request/flow_backdrop.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        const ColoredBox(color: Color(0x33040A16)),
      ],
    );
  }
}

class _FlowCenterpiece extends StatelessWidget {
  const _FlowCenterpiece();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0.06, -0.42),
        child: Image.asset(
          WidgetsBinding.instance.runtimeType.toString().contains('Test')
              ? 'assets/request/centerpiece_poster.webp'
              : 'assets/request/centerpiece_loop.webp',
          height: MediaQuery.sizeOf(context).height * 0.52,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/request/centerpiece_poster.webp',
            height: MediaQuery.sizeOf(context).height * 0.52,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

class _Df7BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1426), Color(0xFF060C18), Color(0xFF040811)],
        ).createShader(rect),
    );

    // Soft atmospheric cobalt glow behind upper-center
    final glowCenter = Offset(size.width * 0.52, size.height * 0.22);
    canvas.drawCircle(
      glowCenter,
      size.width * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x571F3B68),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: glowCenter, radius: size.width * 0.72),
        ),
    );

    // Radial-faded dot-matrix field across the upper third (exact Df7drROjDf6 Slide 1 & 2)
    final dotCenter = Offset(size.width * 0.5, size.height * 0.16);
    const spacing = 14.0;
    final maxR = size.width * 0.52;
    for (double y = 44; y < size.height * 0.36; y += spacing) {
      for (double x = 14; x < size.width - 14; x += spacing) {
        final d = (Offset(x, y) - dotCenter).distance;
        final t = (1.0 - d / maxR).clamp(0.0, 1.0);
        if (t <= 0.04) continue;
        final r = 0.8 + t * 2.1;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = Colors.white.withValues(alpha: 0.04 + t * 0.22),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Df7GlassCard extends StatelessWidget {
  const _Df7GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: const Color(0xFF0E1A30).withValues(alpha: 0.62),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Glowing coral-pink frosted capsule with subtle dashed divider (Df7drROjDf6 Slides 1, 2, 4).
class _Df7PinkCapsuleBadge extends StatelessWidget {
  const _Df7PinkCapsuleBadge({
    super.key,
    required this.icon,
    required this.label,
    this.large = false,
  });

  final IconData icon;
  final String label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final w = large ? 104.0 : 84.0;
    final h = large ? 132.0 : 108.0;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(w / 2),
        gradient: const RadialGradient(
          center: Alignment(0, 0.25),
          radius: 0.85,
          colors: [
            Color(0xFFFF4949),
            Color(0xFFFF5E9A),
            Color(0xFFE58EB4),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF548D).withValues(alpha: 0.42),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: large ? 42 : 34,
            height: large ? 42 : 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: large ? 22 : 17, color: Colors.white),
          ),
          const SizedBox(height: 10),
          // Signature subtle dashed divider from Df7drROjDf6 Slide 1
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              4,
              (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: 6,
                height: 1.2,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: _t(
              large ? 14 : 12.5,
              weight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mint-to-cyan gradient primary pill button with subtle halftone dot-matrix
/// edges (EXACT Df7drROjDf6 Slide 1 & Slide 4 "Start Session" button!).
class _Df7MintPrimaryButton extends StatelessWidget {
  const _Df7MintPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: CustomPaint(
            painter: _HalftonePillPainter(),
            child: Container(
              height: 58,
              alignment: Alignment.center,
              child: Text(
                label,
                style: _t(16, weight: FontWeight.w400, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HalftonePillPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = _mintGradient.createShader(rect),
    );
    // Subtle halftone dots fading in from left and right edges (Slide 4 detail!)
    const step = 9.0;
    for (double y = step * 0.6; y < size.height; y += step) {
      for (double x = step * 0.6; x < size.width; x += step) {
        final edgeDist = math.min(x, size.width - x);
        final t = (1.0 - edgeDist / (size.width * 0.28)).clamp(0.0, 1.0);
        if (t <= 0.05) continue;
        canvas.drawCircle(
          Offset(x, y),
          1.2 + t * 2.1,
          Paint()..color = Colors.white.withValues(alpha: t * 0.22),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dark translucent outlined secondary pill button (EXACT Df7drROjDf6 Slide 1 & 4 "Skip Selected"!).
class _Df7DarkOutlineButton extends StatelessWidget {
  const _Df7DarkOutlineButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: Container(
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(29),
            color: const Color(0xFF0A1120).withValues(alpha: 0.70),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.30),
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: _t(15.5, weight: FontWeight.w400, color: _white),
          ),
        ),
      ),
    );
  }
}
