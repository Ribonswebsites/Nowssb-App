/// The card that sits above the scores in Practice: "Want to know the
/// meaning?". If the word already has a meaning it opens it; if not, the
/// button files a real meaning request (Firestore `requests`, kind
/// 'meaning') that the admin sees under Requests.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/word_requests.dart';
import '../../widgets/glass_wrap.dart';
import '../../widgets/nwsb_icon.dart';
import 'word_meaning.dart';

enum _Ask { idle, sending, asked, waiting, ready }

class MeaningAskCard extends StatefulWidget {
  const MeaningAskCard({super.key, required this.word, this.onOpen, this.playerLook = false});

  final Word word;

  /// Test hook: replaces opening the meaning page.
  final Future<void> Function(MeaningLookup found)? onOpen;

  /// On the full-screen Practice Score: a monochrome dark-glass card that
  /// matches the Player (pure black, 1px hairline), same content and button.
  final bool playerLook;

  @override
  State<MeaningAskCard> createState() => _MeaningAskCardState();
}

class _MeaningAskCardState extends State<MeaningAskCard> {
  late final MeaningLookup _found = meaningFor(widget.word);
  _Ask _ask = _Ask.idle;
  String? _error;

  String get _name {
    final raw = widget.word.word.trim();
    return raw
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  void initState() {
    super.initState();
    if (!_found.exists) _checkEarlier();
  }

  /// Already asked (on this phone or from another one)? Show it straight away.
  Future<void> _checkEarlier() async {
    final store = WordRequestStore.instance;
    await store.ensureLoaded();
    if (!mounted) return;
    if (await store.meaningWaiting(_name)) {
      if (!mounted) return;
      setState(() => _ask = _Ask.waiting);
      store.watchMeaning(_name, () {
        if (mounted) setState(() => _ask = _Ask.asked);
      });
      return;
    }
    if (store.hasOpen(_name, 'meaning')) {
      setState(() => _ask = _Ask.asked);
      return;
    }
    final server = await store.serverStatus(_name, 'meaning');
    if (!mounted || _ask != _Ask.idle) return;
    if (server == 'done') {
      setState(() => _ask = _Ask.ready);
    } else if (server == 'new') {
      setState(() => _ask = _Ask.asked);
    }
  }

  Future<void> _open() async {
    final cb = widget.onOpen;
    if (cb != null) {
      await cb(_found);
      return;
    }
    await openMeaningFor(context, widget.word, _found);
  }

  Future<void> _request() async {
    if (_ask == _Ask.sending) return;
    setState(() {
      _ask = _Ask.sending;
      _error = null;
    });
    try {
      final r = await WordRequestStore.instance.askMeaning(word: _name, wordKey: widget.word.key);
      if (!mounted) return;
      setState(() => _ask = switch (r) {
            MeaningAsk.sent || MeaningAsk.alreadyAsked => _Ask.asked,
            MeaningAsk.ready => _Ask.ready,
            MeaningAsk.waiting => _Ask.waiting,
          });
      if (r == MeaningAsk.waiting) {
        WordRequestStore.instance.watchMeaning(_name, () {
          if (mounted) setState(() => _ask = _Ask.asked);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ask = _Ask.idle;
        _error = e is ArgumentError ? '${e.message}' : 'Could not send the request. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasIt = _found.exists || _ask == _Ask.ready;
    final String line;
    if (hasIt) {
      line = 'The meaning of $_name is ready for you.';
    } else {
      line = switch (_ask) {
        _Ask.waiting => 'Saved. It will send when you are back online.',
        _Ask.asked => 'Requested. You will get a notification when the meaning of $_name is added.',
        _ => 'Ask us and we will add the meaning of $_name.',
      };
    }
    final done = !hasIt && _ask == _Ask.asked;
    final waiting = !hasIt && _ask == _Ask.waiting;
    if (widget.playerLook) {
      // Compact single row so the score dial stays the hero of the page.
      final label = hasIt ? 'See meaning' : done ? 'Requested' : waiting ? 'Saved' : 'Request';
      final sending = _ask == _Ask.sending;
      return Container(
        key: const ValueKey('meaning-card'),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E11),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x14FFFFFF),
                border: Border.all(color: const Color(0x26FFFFFF)),
              ),
              alignment: Alignment.center,
              child: const NwsbIcon(NwsbMarks.book, size: 17, color: Color(0xFFF5F5F7)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Want to know the meaning?',
                    key: ValueKey('meaning-title'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Color(0xFFF5F5F7), fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: -0.2, height: 1.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _error ?? line,
                    key: const ValueKey('meaning-line'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _error != null ? const Color(0xFFFFB4AB) : const Color(0xB3FFFFFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: hasIt ? 'See meaning' : 'Request the meaning',
              child: GestureDetector(
                key: const ValueKey('meaning-button'),
                behavior: HitTestBehavior.opaque,
                onTap: done || waiting || sending ? null : (hasIt ? _open : _request),
                child: Container(
                  height: 36,
                  constraints: const BoxConstraints(minWidth: 76),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: done || waiting ? const Color(0x14FFFFFF) : const Color(0xFFF5F5F7),
                    border: Border.all(color: done || waiting ? const Color(0x26FFFFFF) : const Color(0xFFF5F5F7)),
                  ),
                  alignment: Alignment.center,
                  child: sending
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0C0C0E)),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (done) ...[
                              const IconlyIcon(Icons.check_rounded, size: 14, color: Color(0xFFF5F5F7)),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              label,
                              style: TextStyle(
                                color: done || waiting ? const Color(0xFFF5F5F7) : const Color(0xFF0C0C0E),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return GlassWrap(
      key: const ValueKey('meaning-card'),
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(6),
      radius: 32,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0xF00C0C0E),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x22FFFFFF)),
        ),
        child: LayoutBuilder(builder: (context, c) {
          // Narrow phones or big text: the button goes under the words.
          final stacked = c.maxWidth < 330 || MediaQuery.textScalerOf(context).scale(14) > 17;
          final head = Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x14FFFFFF),
                  border: Border.all(color: const Color(0x26FFFFFF)),
                ),
                alignment: Alignment.center,
                child: const NwsbIcon(NwsbMarks.book, size: 20, color: Color(0xFFF5F5F7)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Want to know the meaning?',
                      key: ValueKey('meaning-title'),
                      style: TextStyle(color: Color(0xFFF5F5F7), fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.2, height: 1.2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _error ?? line,
                      key: const ValueKey('meaning-line'),
                      style: TextStyle(
                        color: _error != null ? const Color(0xFFFFB4AB) : const Color(0xB3FFFFFF),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          if (stacked) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [head, const SizedBox(height: 12), _button(hasIt: hasIt, done: done, waiting: waiting, wide: true)],
            );
          }
          return Row(
            children: [
              Expanded(child: head),
              const SizedBox(width: 10),
              _button(hasIt: hasIt, done: done, waiting: waiting),
            ],
          );
        }),
      ),
    );
  }

  Widget _button({required bool hasIt, required bool done, bool waiting = false, bool wide = false}) {
    final sending = _ask == _Ask.sending;
    final label = hasIt ? 'See meaning' : done ? 'Requested' : waiting ? 'Saved' : 'Request the meaning';
    return SizedBox(
      width: wide ? double.infinity : 104,
      child: Material(
        color: done || waiting ? const Color(0x1AFFFFFF) : const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: const ValueKey('meaning-button'),
          borderRadius: BorderRadius.circular(18),
          onTap: done || waiting || sending ? null : (hasIt ? _open : _request),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Center(
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0C0C0E)),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (done) ...[
                          const IconlyIcon(Icons.check_rounded, size: 15, color: Color(0xFFF5F5F7)),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: done || waiting ? const Color(0xFFF5F5F7) : const Color(0xFF0C0C0E),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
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
