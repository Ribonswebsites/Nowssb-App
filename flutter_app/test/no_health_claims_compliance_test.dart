// App Store / Play Store compliance: NowssB is a word, pronunciation and
// listening practice app. Nothing the user can see may carry a health,
// healing, medical, muscle, fitness, heart-health or physical/mental benefit
// claim, and the real NowssB logo must never be swapped for a stand-in.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/compliance_text.dart';
import 'package:nowssb/data/models.dart';

/// Wider than the runtime guard: also catches body / prescription copy.
final RegExp _forbidden = RegExp(
  '${kHealthClaimPattern.pattern}|your body|the body|human body|mind and body|'
  r'body and mind|\bprescription|sleep better|deep sleep|better sleep|'
  r'boost(s)? your|activates? (your|every|cellular)|calm(s)? (your|the) mind',
  caseSensitive: false,
);

/// Internal keys and ids that are never shown to the user (JSON field names,
/// stored purchase / pref / route keys). Their text must stay as it is or
/// saved data and purchases stop matching.
const _internalIds = <String>{
  'organ',
  'benefit',
  'healer', // search route key in fashion/header.dart
  'healing', // legacy link keyword in shell/nwsb_links.dart
  'sound-healing-atlas', // ebook purchase key
  'nwsb_home_healing', // saved preference key
};

bool _isInternal(String s) {
  final v = s.trim();
  if (_internalIds.contains(v)) return true;
  // Asset paths and URLs.
  if (v.startsWith('assets/') || v.startsWith('http') || v.contains('://')) {
    return true;
  }
  // Admin template slot ids, e.g. normal_sections_top.NmTiles.begin-your-x.
  if (RegExp(r'^[a-z0-9_]+\.[A-Za-z0-9_]+(\.[a-z0-9-]+)?$').hasMatch(v)) {
    return true;
  }
  return false;
}

final _literal =
    RegExp(r"'(?:[^'\\\n]|\\.)*'" r'|"(?:[^"\\\n]|\\.)*"');

String _unquote(String lit) => lit.substring(1, lit.length - 1);

List<String> _dartHits(File f) {
  final out = <String>[];
  final lines = f.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    final t = lines[i].trimLeft();
    if (t.startsWith('//') || t.startsWith('import ') || t.startsWith('export ')) {
      continue;
    }
    for (final m in _literal.allMatches(lines[i])) {
      // Raw strings (r'...') are regex patterns such as the claim filters
      // themselves, never copy.
      if (m.start > 0 && lines[i][m.start - 1] == 'r') continue;
      // Interpolated variable names (organ, w.benefit) are code, not copy.
      final s = _unquote(m.group(0)!)
          .replaceAll(RegExp(r'\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*'), ' ');
      if (_isInternal(s)) continue;
      if (_forbidden.hasMatch(s)) out.add('${f.path}:${i + 1}  $s');
    }
  }
  return out;
}

void _walkJson(dynamic v, String where, List<String> out) {
  if (v is Map) {
    v.forEach((k, x) => _walkJson(x, '$where.$k', out));
  } else if (v is List) {
    for (var i = 0; i < v.length; i++) {
      _walkJson(v[i], '$where[$i]', out);
    }
  } else if (v is String && !_isInternal(v) && _forbidden.hasMatch(v)) {
    out.add('$where  $v');
  }
}

void main() {
  test('no health / healing / benefit claims in any Dart string', () {
    final hits = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      if (e.path.endsWith('compliance_text.dart')) continue; // the pattern itself
      hits.addAll(_dartHits(e));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('no health / healing / benefit claims in bundled content and catalogs', () {
    final hits = <String>[];
    for (final e in Directory('assets').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      if (e.path.contains('/anim/')) continue; // Lottie layer data, never shown
      _walkJson(jsonDecode(e.readAsStringSync()), e.path, hits);
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('Sound Library categories are neutral word / listening collections', () {
    final lib = jsonDecode(File('assets/content/library.json').readAsStringSync())
        as Map<String, dynamic>;
    final cats = <String>{
      for (final w in lib['items'] as List)
        for (final c in (w as Map)['categories'] as List) '$c',
    };
    expect(cats, isNotEmpty);
    for (final banned in const [
      'Heart Health',
      'Fitness & Muscle',
      'Fitness & Tone',
      'Mental Clarity',
      'Immunity Boost',
      'Gut Health',
      'Hair Health',
      'Liver Detox',
      'Hormonal Balance',
      'Reproductive Wellness',
      'Testosterone & Hormones',
      'Lung & Breath',
      'Skin & Glow',
    ]) {
      expect(cats, isNot(contains(banned)));
    }
  });

  test('a stored word with old claim text never reaches the screen', () {
    final w = Word.from({
      'word': 'TEST',
      'organ': 'Heart · Immune System',
      'benefit': 'Builds immunity and heals the heart',
      'meaning': 'Perfect health — freedom from all disease',
      'resonance': 'Feel the voice in the lips',
      'tip': 'Reduces anxiety',
      'categories': ['Heart Health', 'Daily Words', 'Fitness & Muscle'],
      'meanings': ['A healing word', 'A word to say aloud'],
    })!;
    expect(w.organ, isEmpty);
    expect(w.benefit, isEmpty);
    expect(w.meaning, isEmpty);
    expect(w.tip, isEmpty);
    expect(w.resonance, 'Feel the voice in the lips');
    expect(w.categories, ['Daily Words']);
    expect(w.meanings, ['A word to say aloud']);
  });

  test('the glass sidebar uses the real NowssB logo, not a stand-in', () {
    final src = File('lib/widgets/glass_sidebar.dart').readAsStringSync();
    final start = src.indexOf('class _Logo extends');
    expect(start, greaterThanOrEqualTo(0));
    final end = src.indexOf('\nclass ', start + 10);
    final logo = src.substring(start, end);
    // Ribon's current NowssB icon (logo v4, 9fa45780) replaced the old
    // store mark in the sidebar in 68dffae6.
    expect(logo, contains("'assets/icons/nowssb-logo-light.png'"));
    expect(File('assets/icons/nowssb-logo-light.png').existsSync(), isTrue);
    expect(logo, isNot(contains('Icons.')));
    expect(logo, isNot(contains('LinearGradient')));
    expect(File('assets/store/nowssb-store-mark.png').existsSync(), isTrue);
  });
}
