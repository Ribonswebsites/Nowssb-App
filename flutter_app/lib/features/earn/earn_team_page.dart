import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_haptics.dart';
import '../../screens/nwsb_sign_in_sheet.dart';
import '../../screens/ultra/ultra_kit.dart' show uText;
import '../economy/economy_api.dart';
import '../economy/reward_fx.dart' show runReward;
import '../programs/program_kit.dart' show sInt, sList, sMap, sNum;
import 'earn_start.dart';

/// NowssB Earn · Your team (Ribon, Dec 23): the "Split bill" reference
/// (Instagram DhF43S7mAPi) applied to the team and its two legs.
///  * "Your team" card with the overlapping avatar pill and a round + that
///    opens the floating "Add people" panel (search by NowssB code, Add).
///  * Team sales card with the big total, then an Equally / Amounts / Shares
///    style switch: Leg 1 · Leg 2 · Invites.
///  * Each leg: colour split bar + legend, then one row per member.
///  * Invites: the "Collected" card (joined of invited, orange bar, badges,
///    "Waiting on …"), Joined / Pending rows with a black Remind pill.
/// Everything is real server data (earnSummary); every button does something.
const _ink = Color(0xFF111111);
const _muted = Color(0xFF888A8E);
const _card = Color(0xFFF5F6F7);
const _pill = Color(0xFFEAECEB);
const _orange = Color(0xFFF25A12);
const _green = Color(0xFF1E9E55);
const _amber = Color(0xFFD9820B);
const _red = Color(0xFFE5484D);

/// Rich studio-lit avatar and split-bar colours (zero purple; Ribon's Earn rule).
const _avatarTones = [
  Color(0xFFC98355), // warm terracotta-amber
  Color(0xFF4F7FA8), // deep ocean-slate
  Color(0xFFD4A033), // sunlit ochre-gold
  Color(0xFF589167), // forest-sage
  Color(0xFFBF6D64), // rosewood-clay
  Color(0xFF6E757D), // graphite-stone
];
const _barTones = [
  Color(0xFFF25A12),
  Color(0xFFFFCE1A),
  Color(0xFF9B8380),
  Color(0xFFB5B8BC),
  Color(0xFF47A693),
  Color(0xFF5A91C7),
];

class EarnTeamPage extends StatefulWidget {
  const EarnTeamPage({super.key, this.openAdd = false});

  /// Opens with the Add people panel showing.
  final bool openAdd;

  static Future<void> open(BuildContext context, {bool openAdd = false}) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => EarnTeamPage(openAdd: openAdd)));

  @override
  State<EarnTeamPage> createState() => _EarnTeamPageState();
}

class _EarnTeamPageState extends State<EarnTeamPage> {
  Map<String, dynamic>? _r;
  Object? _error;
  var _tab = 0;
  final _addCtl = OverlayPortalController();
  final _link = LayerLink();
  final _search = TextEditingController();
  String? _rank;
  var _adding = false;
  final _reminded = <String>{};
  String? _toast;
  String? _toastWho;
  String? _toastSub;
  String? _undoId;

  @override
  void initState() {
    super.initState();
    _r = EarnData.peek('earnSummary');
    _load();
    if (widget.openAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _toggleAdd();
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (EconomyMirror.instance.uid == null) {
      if (mounted) setState(() => _r ??= const {});
      return;
    }
    try {
      final r = await EconomyApi.call('earnSummary');
      if (mounted) {
        setState(() {
          _r = r;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  // ── data ──────────────────────────────────────────────────────────────
  Map<String, dynamic> get _st => sMap(_r?['standing']);
  List<Map<String, dynamic>> get _team => sList(_r?['team']);
  List<Map<String, dynamic>> _leg(int level) => _team.where((m) => (sInt(m['level']) == 2 ? 2 : 1) == level).toList();
  List<Map<String, dynamic>> get _sent => sList(_r?['sentInvites']);
  List<Map<String, dynamic>> get _incoming => sList(_r?['invites']);
  List<String> get _appoints => ((_st['appoints'] as List?) ?? const []).map((e) => '$e').toList();
  int get _teamMax => sInt(_st['teamMax']);
  List<num> get _legPct {
    final l = (_st['leg'] as List?) ?? const [0, 0];
    return [sNum(l.isNotEmpty ? l[0] : 0), sNum(l.length > 1 ? l[1] : 0)];
  }

  String _rankTitle(String id) {
    for (final x in sList(_r?['ranks'])) {
      if ('${x['id']}' == id) return '${x['title']}';
    }
    return switch (id) {
      'assistant' => 'Assistant Officer',
      'officer' => 'Officer',
      'executive1' => 'Executive Officer I',
      'executive2' => 'Executive Officer II',
      _ => id,
    };
  }

  /// The first level that may add people, for the "not yet" note.
  ({String title, int words}) get _firstAppointLevel {
    for (final x in sList(_r?['ranks'])) {
      final a = (x['appoints'] as List?) ?? const [];
      if (a.isNotEmpty) return (title: '${x['title']}', words: sInt(x['minWords']));
    }
    return (title: 'Officer', words: 100);
  }

  // ── actions ───────────────────────────────────────────────────────────
  void _toggleAdd() {
    AppHaptics.selection();
    if (EconomyMirror.instance.uid == null) {
      NwsbSignInPage.open(context);
      return;
    }
    setState(() => _addCtl.isShowing ? _addCtl.hide() : _addCtl.show());
  }

  void _closeAdd() {
    if (_addCtl.isShowing) setState(_addCtl.hide);
  }

  Future<void> _add() async {
    final code = _search.text.trim().toUpperCase();
    if (code.length < 3 || _adding) return;
    final rank = _rank ?? (_appoints.isEmpty ? 'assistant' : _appoints.first);
    setState(() => _adding = true);
    final r = await runReward(context, () => EconomyApi.call('appoint', {'code': code, 'rank': rank}), title: 'Invite sent');
    if (!mounted) return;
    setState(() => _adding = false);
    if (r != null) {
      _search.clear();
      _addCtl.hide();
      setState(() {
        _tab = 2;
        _toast = 'Invite sent to $code';
        _toastWho = code;
        _toastSub = 'They accept it in NowssB Earn · Your team';
        _undoId = null;
      });
      _load();
    }
  }

  Future<void> _answer(String id, bool accept) async {
    final r = await runReward(context, () => EconomyApi.call('answerAppointment', {'id': id, 'accept': accept}));
    if (r != null) _load();
  }

  Future<void> _remind(Map<String, dynamic> i) async {
    await shareEarnInvite(context);
    if (!mounted) return;
    final name = _nameOf(i);
    setState(() {
      _reminded.add('${i['id']}');
      _toast = 'Reminder ready for ${_first(name)}';
      _toastWho = name;
      _toastSub = 'Your NowssB link is ready to send';
      _undoId = '${i['id']}';
    });
  }

  Future<void> _copyCode() async {
    var code = EconomyMirror.instance.code;
    if (code.isEmpty) code = (await EarnData.invite()).code;
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    AppHaptics.selection();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Code $code copied')));
  }

  String _nameOf(Map<String, dynamic> i) {
    final n = '${i['toName'] ?? i['name'] ?? ''}'.trim();
    return n.isEmpty ? 'Invite' : n;
  }

  // ── build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final r = _r;
    return Scaffold(
      key: const ValueKey('earn-team-page'),
      backgroundColor: const Color(0xFFFAFBFC),
      body: Stack(children: [
        // Subtle ambient luminous light washes behind the frosted glass cards
        // so BackdropFilter visibly refracts depth without muddying the clean canvas.
        const Positioned.fill(child: IgnorePointer(child: _GlassBackdropCanvas())),
        SafeArea(
          child: Stack(children: [
            Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                children: [
                  _header(context),
                  const SizedBox(height: 16),
                  if (r == null && _error == null)
                    const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _ink)))
                  else if (r == null)
                    _retry()
                  else ...[
                    _teamCard(),
                    const SizedBox(height: 12),
                    _salesCard(),
                    const SizedBox(height: 12),
                    _Segments(
                      labels: const ['Leg 1', 'Leg 2', 'Invites'],
                      index: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 12),
                    if (_tab < 2) ..._legView(_tab + 1) else ..._invitesView(),
                    const SizedBox(height: 12),
                    _codeCard(),
                  ],
                ],
              ),
            ),
          ),
          if (_toast != null)
            Positioned(
              left: 16,
              right: 16,
              top: 4,
              child: _Toast(
                key: ValueKey(_toast),
                title: _toast!,
                who: _toastWho ?? '',
                sub: _toastSub ?? 'They accept it in NowssB Earn · Your team',
                onUndo: _undoId == null
                    ? null
                    : () => setState(() {
                          _reminded.remove(_undoId);
                          _undoId = null;
                          _toast = null;
                        }),
                onDone: () => setState(() {
                  _toast = null;
                  _undoId = null;
                }),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _header(BuildContext context) => Row(children: [
        _RoundBtn(
          key: const ValueKey('earn-team-back'),
          icon: Icons.chevron_left_rounded,
          label: 'Back',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Text('Your team',
              key: const ValueKey('earn-team-title'),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(17, FontWeight.w600, color: _ink, spacing: -0.2)),
        ),
        _MoreMenu(
          onShare: () => shareEarnInvite(context),
          onCopy: _copyCode,
          onAdd: _toggleAdd,
          onRefresh: _load,
        ),
      ]);

  Widget _retry() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text('Your team could not load.', style: uText(15, FontWeight.w500, color: _muted)),
          const SizedBox(height: 12),
          _BlackPill(label: 'Try again', icon: Icons.refresh_rounded, onTap: _load),
        ]),
      );

  // Card 1: "Split with" → "Your team".
  Widget _teamCard() {
    final team = _team;
    final count = team.length;
    final people = <({String name, int seed})>[
      (name: 'You', seed: 0),
      for (var i = 0; i < team.length; i++) (name: '${team[i]['name'] ?? 'Team member'}', seed: i + 1),
    ];
    final shown = people.take(5).toList();
    final more = people.length - shown.length;
    return _Card(
      key: const ValueKey('earn-team-card'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Team with you', style: uText(15.5, FontWeight.w600, color: _ink, spacing: -0.2))),
          Text(count == 1 ? '1 person' : '$count people', style: uText(13.5, FontWeight.w400, color: const Color(0xFF7A7A7A))),
        ]),
        const SizedBox(height: 12),
        CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _addCtl,
            overlayChildBuilder: (context) => _addOverlay(),
            child: Container(
              key: const ValueKey('earn-team-avatars'),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: _pill, borderRadius: BorderRadius.circular(999)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(width: 6),
                for (var i = 0; i < shown.length; i++)
                  Align(
                    widthFactor: 0.76,
                    child: _Avatar(name: shown[i].name, seed: shown[i].seed, size: 50, ring: true),
                  ),
                if (more > 0)
                  Align(
                    widthFactor: 0.76,
                    child: Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: const Color(0xFFDADAD7), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                      child: Text('+$more', style: uText(14, FontWeight.w700, color: _ink)),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  widthFactor: 0.84,
                  child: Semantics(
                    button: true,
                    label: _addCtl.isShowing ? 'Close add people' : 'Add people',
                    child: GestureDetector(
                      key: const ValueKey('earn-team-add'),
                      onTap: _toggleAdd,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.09), blurRadius: 10, offset: const Offset(-1, 2)),
                          ],
                        ),
                        child: Icon(_addCtl.isShowing ? Icons.close_rounded : Icons.add_rounded, color: _ink, size: _addCtl.isShowing ? 21 : 24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  // The floating, frosted "Add people" panel under the avatar pill. A tap
  // or drag outside, or Back, closes it.
  Widget _addOverlay() {
    final w = MediaQuery.sizeOf(context).width;
    final panelW = (w * 0.82).clamp(264.0, 340.0);
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          key: const ValueKey('earn-add-barrier'),
          behavior: HitTestBehavior.opaque,
          onTap: _closeAdd,
          onVerticalDragStart: (_) => _closeAdd(),
        ),
      ),
      CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        offset: const Offset(10, 12),
        child: Align(
          alignment: Alignment.topLeft,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _closeAdd();
            },
            child: Material(
              type: MaterialType.transparency,
              child: SizedBox(width: panelW, child: _addPanel()),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _addPanel() {
    final can = _appoints.isNotEmpty;
    final full = _teamMax > 0 && _team.length >= _teamMax;
    final q = _search.text.trim().toLowerCase();
    final code = _search.text.trim().toUpperCase();
    final members = _team.where((m) => q.isEmpty || '${m['name']}'.toLowerCase().contains(q)).toList();
    final waiting = _sent.where((i) => '${i['status']}' == 'invited' && (q.isEmpty || _nameOf(i).toLowerCase().contains(q))).toList();
    final first = _firstAppointLevel;
    final rank = _rank ?? (_appoints.isEmpty ? 'assistant' : _appoints.first);
    final tight = MediaQuery.sizeOf(context).width < 380 || MediaQuery.textScalerOf(context).scale(10) > 11.5;
    final rows = <Widget>[
      if (can && !full && code.length >= 3)
        _PersonRow(
          key: const ValueKey('earn-add-code-row'),
          name: code,
          subWidget: GestureDetector(
            key: const ValueKey('earn-add-rank-cycle'),
            behavior: HitTestBehavior.opaque,
            onTap: _appoints.length < 2
                ? null
                : () {
                    AppHaptics.selection();
                    setState(() => _rank = _appoints[(_appoints.indexOf(rank) + 1) % _appoints.length]);
                  },
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: 'As ${_rankTitle(rank)}'),
                if (_appoints.length > 1)
                  const WidgetSpan(
                      alignment: PlaceholderAlignment.middle, child: Icon(Icons.unfold_more_rounded, size: 14, color: _muted)),
              ]),
              maxLines: 2,
              style: uText(12.5, FontWeight.w400, color: _muted, height: 1.25),
            ),
          ),
          seed: code.hashCode,
          trailing: _PanelPill(key: const ValueKey('earn-add-send'), label: _adding ? '…' : 'Add', onTap: _add),
        ),
      for (final m in members)
        _PersonRow(
          name: '${m['name'] ?? 'Team member'}',
          sub: tight ? 'Leg ${sInt(m['level']) == 2 ? 2 : 1}' : 'Leg ${sInt(m['level']) == 2 ? 2 : 1} · ${m['rank'] ?? 'Member'}',
          seed: _team.indexOf(m) + 1,
          trailing: const _PanelPill(label: 'In team', fg: _green, bg: Color(0x1F1E9E55)),
        ),
      for (final i in waiting)
        _PersonRow(
          name: _nameOf(i),
          sub: 'Invited ${_ago(DateTime.now().millisecondsSinceEpoch, sInt(i['at']))}'.trim(),
          seed: '${i['id']}'.hashCode,
          trailing: _PanelPill(
            key: ValueKey('earn-add-remind-${i['id']}'),
            label: _reminded.contains('${i['id']}') ? 'Sent' : 'Remind',
            onTap: () {
              _closeAdd();
              _remind(i);
            },
          ),
        ),
    ];
    return _LiquidGlassSurface(
      key: const ValueKey('earn-add-panel'),
      radius: 26,
      blurSigma: 7.5,
      fillAlphaTop: 0.72,
      fillAlphaMid: 0.58,
      fillAlphaBottom: 0.70,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
      child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text('Add people', style: uText(15.5, FontWeight.w600, color: _ink, spacing: -0.2)),
              const SizedBox(height: 9),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: const Color(0x12000000), borderRadius: BorderRadius.circular(999)),
                child: Row(children: [
                  const Icon(Icons.search_rounded, size: 17, color: _muted),
                  const SizedBox(width: 7),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('earn-add-search'),
                      controller: _search,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _add(),
                      style: uText(14, FontWeight.w500, color: _ink),
                      cursorColor: _ink,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: can ? 'Their NowssB code' : 'Search your team',
                        hintStyle: uText(14, FontWeight.w400, color: _muted),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 4),
              ...rows,
              if (!can || full) ...[
                const SizedBox(height: 6),
                Text(
                  full
                      ? 'Your team is full (${_team.length} of $_teamMax). Reach the next level for more places.'
                      : 'From ${first.title} (${first.words} words sold) you can add people by their code. Until then, share your link.',
                  style: uText(13, FontWeight.w400, color: _muted, height: 1.35),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _PanelPill(key: const ValueKey('earn-add-share'), label: 'Share my link', onTap: () => shareEarnInvite(context)),
                ),
                const SizedBox(height: 6),
              ] else if (rows.isEmpty) ...[
                const SizedBox(height: 8),
                Text('Type their NowssB code to add them. Nobody pays to join.',
                    style: uText(13, FontWeight.w400, color: _muted, height: 1.35)),
                const SizedBox(height: 8),
              ],
            ]),
          ),
        );
  }

  // Card 2: "Dinner at Grofers / Total" → "Team word sales".
  Widget _salesCard() {
    final total = _team.fold<int>(0, (a, m) => a + sInt(m['words']));
    final p = _legPct;
    String pct(num v) => v == v.roundToDouble() ? '${v.toInt()}%' : '$v%';
    return _Card(
      key: const ValueKey('earn-team-sales'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Team word sales', style: uText(15.5, FontWeight.w600, color: _ink, spacing: -0.2)),
              const SizedBox(height: 3),
              Text('Leg 1 pays you ${pct(p[0])} · Leg 2 ${pct(p[1])}', style: uText(13, FontWeight.w400, color: _muted)),
            ]),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Share my link',
            child: GestureDetector(
              key: const ValueKey('earn-team-share'),
              onTap: () => shareEarnInvite(context),
              child: Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Text('Share', style: uText(14, FontWeight.w500, color: _orange)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 26),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('Total', style: uText(13.5, FontWeight.w400, color: _muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: _fmt(total), style: uText(44, FontWeight.w700, color: _ink, spacing: -1.8, height: 0.98)),
                  TextSpan(text: ' words', style: uText(19, FontWeight.w600, color: const Color(0xFF96989C), spacing: -0.3)),
                ]),
                key: const ValueKey('earn-team-total'),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  // Leg 1 / Leg 2: "Each person pays" split card + rows.
  List<Widget> _legView(int level) {
    final legMembers = _leg(level);
    final words = legMembers.fold<int>(0, (a, m) => a + sInt(m['words']));
    final myWords = sInt(_r?['words']);
    final parts = <({String name, int words, Color c})>[
      for (var i = 0; i < legMembers.length; i++)
        (name: '${legMembers[i]['name'] ?? 'Team member'}', words: sInt(legMembers[i]['words']), c: _barTones[i % _barTones.length]),
    ];
    return [
      _Card(
        key: ValueKey('earn-leg-$level-split'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(level == 1 ? 'People you added' : 'People they added', style: uText(13.5, FontWeight.w400, color: const Color(0xFF6E6E6E)))),
            Text('${legMembers.length} · ${_fmt(words)} words', style: uText(15, FontWeight.w700, color: _ink)),
          ]),
          const SizedBox(height: 16),
          _SplitBar(parts: [for (final p in parts) (weight: words == 0 ? 1 : p.words, c: p.c)]),
          const SizedBox(height: 13),
          if (parts.isEmpty)
            Text(level == 1 ? 'No one in Leg 1 yet. Tap + to add people.' : 'No one in Leg 2 yet. It fills when your team adds people.',
                style: uText(13, FontWeight.w400, color: _muted))
          else
            Wrap(spacing: 12, runSpacing: 6, children: [
              for (final p in parts)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: p.c, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(_first(p.name), style: uText(13, FontWeight.w400, color: const Color(0xFF6E6E6E))),
                ]),
            ]),
        ]),
      ),
      const SizedBox(height: 8),
      if (level == 1)
        _PersonRow(
          key: const ValueKey('earn-team-you'),
          name: 'You',
          sub: '${_st['title'] ?? EconomyMirror.instance.sellerTier}',
          seed: 0,
          big: true,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            const _Tag(label: 'Leader', icon: Icons.lock_outline_rounded, bg: Color(0xFFF0F0EC), fg: Color(0xFF7A7A7A)),
            const SizedBox(width: 16),
            Text(_fmt(myWords), style: uText(15.5, FontWeight.w700, color: const Color(0xFF8E8E8E))),
            const SizedBox(width: 2),
          ]),
        ),
      for (final m in legMembers)
        _PersonRow(
          name: '${m['name'] ?? 'Team member'}',
          sub: '${m['rank'] ?? 'Member'}',
          seed: _team.indexOf(m) + 1,
          big: true,
          trailing: _AmountPill(words: sInt(m['words'])),
        ),
      if (legMembers.isEmpty && level == 1) ...[
        const SizedBox(height: 8),
        Center(child: _BlackPill(key: const ValueKey('earn-leg-add'), label: 'Add people', icon: Icons.person_add_alt_1_rounded, onTap: _toggleAdd)),
      ],
    ];
  }

  // Invites: the "Collected · 2 of 3 paid" card + Joined / Pending rows.
  List<Widget> _invitesView() {
    final sent = _sent;
    final joined = sent.where((i) => '${i['status']}' == 'accepted').length;
    final pending = sent.where((i) => '${i['status']}' == 'invited').toList();
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      _Card(
        key: const ValueKey('earn-invites-card'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Joined', style: uText(13.5, FontWeight.w400, color: const Color(0xFF6E6E6E)))),
            Text('$joined of ${sent.length} joined', style: uText(14, FontWeight.w500, color: _green)),
          ]),
          const SizedBox(height: 14),
          Text.rich(TextSpan(children: [
            TextSpan(text: '$joined', style: uText(44, FontWeight.w700, color: _ink, spacing: -1.8, height: 0.98)),
            TextSpan(text: '  of ${sent.length} invited', style: uText(15.5, FontWeight.w500, color: const Color(0xFF8A8C90))),
          ])),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                value: sent.isEmpty ? 0 : joined / sent.length,
                backgroundColor: const Color(0xFFEAEAE4),
                valueColor: const AlwaysStoppedAnimation(_orange),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            for (var i = 0; i < sent.length && i < 4; i++)
              Align(
                widthFactor: 0.78,
                child: _Avatar(
                  name: _nameOf(sent[i]),
                  seed: '${sent[i]['id']}'.hashCode,
                  size: 42,
                  ring: true,
                  badge: '${sent[i]['status']}' == 'accepted' ? _green : ('${sent[i]['status']}' == 'invited' ? _amber : const Color(0xFFB4B4B4)),
                  badgeIcon: '${sent[i]['status']}' == 'accepted'
                      ? Icons.check_rounded
                      : ('${sent[i]['status']}' == 'invited' ? Icons.schedule_rounded : Icons.close_rounded),
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                sent.isEmpty
                    ? 'No invites sent yet'
                    : pending.isEmpty
                        ? 'Everyone answered'
                        : 'Waiting on ${pending.map(_nameOf).map(_first).take(2).join(', ')}${pending.length > 2 ? ' +${pending.length - 2}' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: uText(13.5, FontWeight.w400, color: const Color(0xFF8A8A8A)),
              ),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 8),
      for (final i in _incoming)
        _PersonRow(
          key: ValueKey('earn-incoming-${i['id']}'),
          name: '${i['fromName'] ?? 'A NowssB officer'}',
          subWidget: Text('Asks you to join as ${_rankTitle('${i['rank']}')}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(13.5, FontWeight.w400, color: _muted)),
          seed: '${i['id']}'.hashCode,
          big: true,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            _SmallPill(label: 'No', onTap: () => _answer('${i['id']}', false)),
            const SizedBox(width: 6),
            _BlackPill(label: 'Join', icon: Icons.check_rounded, onTap: () => _answer('${i['id']}', true)),
          ]),
        ),
      for (final i in sent)
        _PersonRow(
          key: ValueKey('earn-sent-${i['id']}'),
          name: _nameOf(i),
          subWidget: _StatusLine(status: '${i['status']}', ago: _ago(now, sInt(i['at']))),
          seed: '${i['id']}'.hashCode,
          big: true,
          trailing: '${i['status']}' == 'invited'
              ? (_reminded.contains('${i['id']}')
                  ? _SmallPill(key: ValueKey('earn-sent-done-${i['id']}'), label: 'Sent', icon: Icons.check_rounded, onTap: () => _remind(i))
                  : _BlackPill(key: ValueKey('earn-remind-${i['id']}'), label: 'Remind', icon: Icons.notifications_none_rounded, onTap: () => _remind(i)))
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 112),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(_rankTitle('${i['rank']}'), style: uText(14.5, FontWeight.w700, color: _ink)),
                  ),
                ),
        ),
      if (sent.isEmpty && _incoming.isEmpty) ...[
        const SizedBox(height: 8),
        Center(child: _BlackPill(key: const ValueKey('earn-invites-add'), label: 'Add people', icon: Icons.person_add_alt_1_rounded, onTap: _toggleAdd)),
      ],
    ];
  }

  // Bottom strip: "Your share · covered" → your code + Copy.
  Widget _codeCard() => ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (context, _) {
          final code = EconomyMirror.instance.code;
          return Semantics(
            button: true,
            label: 'Copy your code',
            child: GestureDetector(
              key: const ValueKey('earn-team-code'),
              behavior: HitTestBehavior.opaque,
              onTap: _copyCode,
              child: _Card(
                padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
                child: Row(children: [
                  const _Avatar(name: 'You', seed: 0, size: 40, ring: true, elevate: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(code.isEmpty ? 'Your code · being made' : 'Your code · $code',
                          maxLines: 1, style: uText(15, FontWeight.w500, color: const Color(0xFF6E6E6E))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Copy', style: uText(15.5, FontWeight.w600, color: const Color(0xFF8E8E8E))),
                ]),
              ),
            ),
          );
        },
      );
}

// ── pieces ────────────────────────────────────────────────────────────

String _fmt(int n) {
  final s = '$n';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String _first(String name) => name.trim().split(RegExp(r'\s+')).first;

String _ago(int now, int at) {
  if (at <= 0) return '';
  final m = ((now - at) / 60000).floor();
  if (m < 1) return 'just now';
  if (m < 60) return '$m min ago';
  final h = (m / 60).floor();
  if (h < 24) return '${h}h ago';
  final d = (h / 24).floor();
  return d == 1 ? '1 day ago' : '$d days ago';
}

/// Ultra-soft luminous ambient radial washes so frosted glass cards visibly
/// refract light and depth instead of looking like flat grey boxes.
class _GlassBackdropCanvas extends StatelessWidget {
  const _GlassBackdropCanvas();
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFAFBFD), Color(0xFFF4F6F8), Color(0xFFFAF9F7)],
          ),
        ),
        child: Stack(children: [
          Positioned(
            top: -80,
            left: -70,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x28F6D8BC), Color(0x00F6D8BC)]),
              ),
            ),
          ),
          Positioned(
            top: 210,
            right: -90,
            child: Container(
              width: 320,
              height: 320,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x26BFDDF8), Color(0x00BFDDF8)]),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x22E8DFD5), Color(0x00E8DFD5)]),
              ),
            ),
          ),
        ]),
      );
}

/// True iOS 26 Liquid Glass floating surface (outer multi-layer shadow outside
/// ClipRRect + translucent BackdropFilter blur + prismatic cyan/amber/white
/// specular rim highlight).
class _LiquidGlassSurface extends StatelessWidget {
  const _LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 24,
    this.blurSigma = 7.5,
    this.fillAlphaTop = 0.72,
    this.fillAlphaMid = 0.58,
    this.fillAlphaBottom = 0.70,
    this.padding,
    this.constraints,
  });

  final Widget child;
  final double radius;
  final double blurSigma;
  final double fillAlphaTop;
  final double fillAlphaMid;
  final double fillAlphaBottom;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return Container(
      constraints: constraints,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.11), blurRadius: 38, spreadRadius: -2, offset: const Offset(0, 14)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.045), blurRadius: 12, spreadRadius: -1, offset: const Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: CustomPaint(
            foregroundPainter: _LiquidGlassRimPainter(radius: radius),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: br,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0.0, 0.48, 1.0],
                  colors: [
                    Colors.white.withValues(alpha: fillAlphaTop),
                    const Color(0xFFF6F8FA).withValues(alpha: fillAlphaMid),
                    Colors.white.withValues(alpha: fillAlphaBottom),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Prismatic specular inner highlight rim matching the DhF43S7mAPi Liquid Glass
/// modals: delicate cool-ice & warm-apricot chromatic edge refraction + crisp
/// pure-white top/left specular highlight (no purple).
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(rect.deflate(0.75), Radius.circular(radius - 0.75));

    // Soft chromatic refraction edge halo (cool cyan-ice to warm amber-peach)
    final chromaPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x4288CEFF),
          Color(0x14FFFFFF),
          Color(0x36FFB888),
          Color(0x389BD4FF),
        ],
        stops: [0.0, 0.35, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(1.6), Radius.circular(radius - 1.6)), chromaPaint);

    // Crisp pure-white specular glass rim
    final specPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.96),
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.88),
        ],
      ).createShader(rect);
    canvas.drawRRect(outer, specPaint);

    // Subtle outer hairline for crisp separation on bright white backgrounds
    final hairline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.black.withValues(alpha: 0.035);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(0.3), Radius.circular(radius - 0.3)), hairline);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) => oldDelegate.radius != radius;
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 16)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(24);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.032), blurRadius: 16, spreadRadius: -2, offset: const Offset(0, 4)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.018), blurRadius: 3, offset: const Offset(0, 1)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.82),
                  const Color(0xFFF2F3F5).withValues(alpha: 0.74),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.92), width: 1.15),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 10, spreadRadius: -1, offset: const Offset(0, 3)),
            ],
          ),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Material(
                color: Colors.white.withValues(alpha: 0.76),
                shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.94), width: 1.1)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    AppHaptics.selection();
                    onTap();
                  },
                  child: SizedBox(width: 42, height: 42, child: Icon(icon, color: _ink, size: 24)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The round ⋯ button and its frosted menu (slide 2): grey filled icons,
/// one line each, closes on an outside tap, a swipe or Back.
class _MoreMenu extends StatefulWidget {
  const _MoreMenu({required this.onShare, required this.onCopy, required this.onAdd, required this.onRefresh});
  final VoidCallback onShare;
  final VoidCallback onCopy;
  final VoidCallback onAdd;
  final VoidCallback onRefresh;
  @override
  State<_MoreMenu> createState() => _MoreMenuState();
}

class _MoreMenuState extends State<_MoreMenu> {
  final _ctl = OverlayPortalController();
  final _link = LayerLink();

  void _close() {
    if (_ctl.isShowing) setState(_ctl.hide);
  }

  void _pick(VoidCallback f) {
    AppHaptics.selection();
    _close();
    f();
  }

  @override
  Widget build(BuildContext context) {
    Widget item(String key, IconData icon, String label, VoidCallback f) => Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            key: ValueKey('earn-more-$key'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _pick(f),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(children: [
                Icon(icon, size: 21, color: const Color(0xFF5E5E5E)),
                const SizedBox(width: 14),
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(15.5, FontWeight.w400, color: _ink))),
              ]),
            ),
          ),
        );
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _ctl,
        overlayChildBuilder: (context) => Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              onVerticalDragStart: (_) => _close(),
            ),
          ),
          CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            offset: const Offset(0, 10),
            child: Align(
              alignment: Alignment.topRight,
              child: PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) _close();
                },
                child: Material(
                  type: MaterialType.transparency,
                  child: SizedBox(
                    width: 214,
                    child: _LiquidGlassSurface(
                      key: const ValueKey('earn-more-menu'),
                      radius: 26,
                      blurSigma: 7.5,
                      fillAlphaTop: 0.74,
                      fillAlphaMid: 0.62,
                      fillAlphaBottom: 0.72,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        item('add', Icons.person_add_alt_1_rounded, 'Add people', widget.onAdd),
                        item('share', Icons.send_rounded, 'Share my link', widget.onShare),
                        item('copy', Icons.content_copy_rounded, 'Copy my code', widget.onCopy),
                        const Divider(height: 10, thickness: 0.8, color: Color(0x22000000)),
                        item('refresh', Icons.refresh_rounded, 'Refresh team', widget.onRefresh),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
        child: Semantics(
          button: true,
          label: 'More',
          child: GestureDetector(
            key: const ValueKey('earn-team-more'),
            onTap: () {
              AppHaptics.selection();
              setState(() => _ctl.isShowing ? _ctl.hide() : _ctl.show());
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 10, spreadRadius: -1, offset: const Offset(0, 3)),
                ],
              ),
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.76),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.94), width: 1.1),
                    ),
                    child: const Icon(Icons.more_horiz_rounded, color: _ink, size: 22),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One tone per person everywhere on the page (team pill, rows, invites,
/// panel, banner): picked from the name, "You" always the first tone.
Color _toneFor(String name) {
  if (name == 'You') return _avatarTones[0];
  var h = 0;
  for (final c in name.trim().toLowerCase().codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return _avatarTones[1 + h % (_avatarTones.length - 1)];
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.name,
    required this.seed,
    this.size = 44,
    this.ring = false,
    this.elevate = false,
    this.badge,
    this.badgeIcon,
  });
  final String name;
  // Kept for call sites; the tone comes from the name so a person looks the same everywhere.
  final int seed;
  final double size;
  final bool ring;
  final bool elevate;
  final Color? badge;
  final IconData? badgeIcon;

  @override
  Widget build(BuildContext context) {
    final tone = _toneFor(name);
    final hi = Color.lerp(tone, Colors.white, 0.46)!;
    final deep = Color.lerp(tone, const Color(0xFF141618), 0.28)!;
    final you = name == 'You';
    final initials = you
        ? 'You'
        : name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(2).map((s) => s[0].toUpperCase()).join();
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.34, -0.38),
          radius: 0.95,
          stops: const [0.0, 0.56, 1.0],
          colors: [hi, tone, deep],
        ),
        border: ring ? Border.all(color: Colors.white, width: 2.5) : Border.all(color: Colors.white.withValues(alpha: 0.72), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevate ? 0.14 : 0.09),
            blurRadius: elevate ? 8 : 6,
            offset: const Offset(0, 2.5),
          ),
        ],
      ),
      child: Stack(alignment: Alignment.center, children: [
        Positioned(
          top: size * 0.08,
          left: size * 0.16,
          right: size * 0.16,
          height: size * 0.32,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white.withValues(alpha: 0.38), Colors.white.withValues(alpha: 0.0)],
              ),
            ),
          ),
        ),
        Text(
          initials.isEmpty ? '•' : initials,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: uText(
            you ? size * 0.27 : size * 0.31,
            FontWeight.w700,
            color: Colors.white,
            spacing: -0.2,
          ).copyWith(shadows: [Shadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 3, offset: const Offset(0, 1))]),
        ),
      ]),
    );
    if (badge == null) return circle;
    return SizedBox(
      width: size + 4,
      height: size + 4,
      child: Stack(clipBehavior: Clip.none, children: [
        circle,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.42,
            height: size * 0.42,
            decoration: BoxDecoration(
              color: badge,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 4, offset: const Offset(0, 1.5))],
            ),
            child: Icon(badgeIcon, size: size * 0.22, color: Colors.white),
          ),
        ),
      ]),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({super.key, required this.name, this.sub, this.subWidget, required this.seed, required this.trailing, this.big = false});
  final String name;
  final String? sub;
  final Widget? subWidget;
  final int seed;
  final Widget trailing;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final tight = MediaQuery.sizeOf(context).width < 380 || MediaQuery.textScalerOf(context).scale(10) > 11.5;
    return Padding(
        padding: EdgeInsets.symmetric(vertical: big ? 10 : 7, horizontal: big && !tight ? 6 : 0),
        child: Row(children: [
          _Avatar(name: name, seed: seed, size: big ? 40 : 34),
          SizedBox(width: big ? 14 : 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: uText(big ? 15.5 : 15, FontWeight.w500, color: _ink, height: 1.2)),
              const SizedBox(height: 3),
              subWidget ??
                  Text(sub ?? '',
                      maxLines: tight ? 3 : 2, overflow: TextOverflow.ellipsis, style: uText(big ? 13 : 12.5, FontWeight.w400, color: _muted, height: 1.25)),
            ]),
          ),
          const SizedBox(width: 8),
          trailing,
        ]),
      );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.status, required this.ago});
  final String status;
  final String ago;
  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      'accepted' => ('Joined', _green, Icons.check_rounded),
      'invited' => ('Pending', _amber, Icons.schedule_rounded),
      'declined' => ('Declined', _red, Icons.close_rounded),
      _ => (status, _muted, Icons.circle_outlined),
    };
    return Text.rich(
      TextSpan(children: [
        WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(icon, size: 13, color: color)),
        TextSpan(text: ' $label', style: uText(13, FontWeight.w600, color: color)),
        if (ago.isNotEmpty) TextSpan(text: '  $ago', style: uText(13, FontWeight.w400, color: _muted)),
      ]),
      maxLines: 2,
    );
  }
}

/// Right-hand words pill on a member row: one line, bold number, grey unit.
class _AmountPill extends StatelessWidget {
  const _AmountPill({required this.words});
  final int words;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 37),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFFF2F2EE), borderRadius: BorderRadius.circular(15)),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: _fmt(words), style: uText(15.5, FontWeight.w700, color: _ink, spacing: -0.2)),
            TextSpan(text: ' words', style: uText(12.5, FontWeight.w600, color: const Color(0xFF9A9A9A))),
          ]),
          maxLines: 1,
        ),
      );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.bg, required this.fg, this.icon});
  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 5)],
          Text(label, style: uText(12.5, FontWeight.w500, color: fg)),
        ]),
      );
}

/// The crisp pills inside the Add people panel ("Remove" / "Add" in the
/// reference): grey by default, or tinted for a state.
class _PanelPill extends StatelessWidget {
  const _PanelPill({super.key, required this.label, this.onTap, this.fg = _ink, this.bg = const Color(0x14000000)});
  final String label;
  final VoidCallback? onTap;
  final Color fg;
  final Color bg;
  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, maxLines: 1, style: uText(13.5, FontWeight.w500, color: fg)),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          onTap!();
        },
        child: pill,
      ),
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({super.key, required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: const Color(0xFFEDEDEA),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 16, color: _ink), const SizedBox(width: 7)],
                Text(label, style: uText(14, FontWeight.w600, color: _ink)),
              ]),
            ),
          ),
        ),
      );
}

class _BlackPill extends StatelessWidget {
  const _BlackPill({super.key, required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: _ink,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 16, color: Colors.white), const SizedBox(width: 7)],
                Text(label, style: uText(14, FontWeight.w600, color: Colors.white)),
              ]),
            ),
          ),
        ),
      );
}

class _Segments extends StatelessWidget {
  const _Segments({required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xC8E8EAEB),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1),
            ),
            child: Row(children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: labels[i],
                    child: GestureDetector(
                      key: ValueKey('earn-team-tab-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        AppHaptics.selection();
                        onChanged(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == index ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          border: i == index ? Border.all(color: Colors.white, width: 1) : null,
                          boxShadow: i == index
                              ? [
                                  BoxShadow(color: Colors.black.withValues(alpha: 0.075), blurRadius: 8, spreadRadius: -1, offset: const Offset(0, 2)),
                                  BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 2, offset: const Offset(0, 1)),
                                ]
                              : null,
                        ),
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          style: uText(14, i == index ? FontWeight.w700 : FontWeight.w500, color: i == index ? _ink : const Color(0xFF6B6E72)),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.parts});
  final List<({int weight, Color c})> parts;
  @override
  Widget build(BuildContext context) {
    if (parts.isEmpty) {
      return Container(height: 10, decoration: BoxDecoration(color: const Color(0xFFE2E2E0), borderRadius: BorderRadius.circular(999)));
    }
    return Row(children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (i > 0) const SizedBox(width: 3),
        Expanded(
          flex: parts[i].weight <= 0 ? 1 : parts[i].weight,
          child: Container(height: 10, decoration: BoxDecoration(color: parts[i].c, borderRadius: BorderRadius.circular(999))),
        ),
      ],
    ]);
  }
}

/// The frosted banner that drops over the header (slide 4's "Reminder
/// sent to Hannah · Undo"); it leaves on its own, on a tap or on a swipe.
class _Toast extends StatefulWidget {
  const _Toast({super.key, required this.title, required this.who, required this.sub, required this.onDone, this.onUndo});
  final String title;
  final String who;
  final String sub;
  final VoidCallback onDone;
  final VoidCallback? onUndo;
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: widget.onDone,
        onVerticalDragEnd: (_) => widget.onDone(),
        child: _LiquidGlassSurface(
          key: const ValueKey('earn-team-toast'),
          radius: 26,
          blurSigma: 9.0,
          fillAlphaTop: 0.78,
          fillAlphaMid: 0.66,
          fillAlphaBottom: 0.76,
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Stack(children: [
                    _Avatar(name: widget.who, seed: 0, size: 44, ring: true),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 19,
                        height: 19,
                        decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.white, width: 1.5)),
                        child: const Icon(Icons.notifications_rounded, size: 11, color: Colors.white),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(15, FontWeight.w600, color: _ink)),
                    const SizedBox(height: 2),
                    Text(widget.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(13, FontWeight.w400, color: _muted)),
                  ]),
                ),
                if (widget.onUndo != null) ...[
                  const SizedBox(width: 10),
                  Semantics(
                    button: true,
                    label: 'Undo',
                    child: GestureDetector(
                      key: const ValueKey('earn-team-toast-undo'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        AppHaptics.selection();
                        widget.onUndo!();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text('Undo', style: uText(15, FontWeight.w600, color: _orange)),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          );
}
