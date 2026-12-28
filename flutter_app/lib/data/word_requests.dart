/// Word requests: kept on this phone (the person's own list) AND sent to
/// Firestore `requests` — the same collection the website writes and the
/// studio / admin mode reads. A request made while signed out (or offline)
/// is parked and goes out the next time someone is signed in.
library;

import '../admin/admin_alert_client.dart';
import 'app_control.dart';
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase.dart';

class WordRequest {
  WordRequest({
    required this.id,
    required this.word,
    required this.notes,
    required this.createdAt,
    this.kind = 'word',
    this.fulfilled = false,
    this.fulfilledAt,
    this.paid = false,
    this.price,
  });

  final String id;
  final String word;
  final String notes;
  final DateTime createdAt;

  /// 'word' (default), 'meaning', 'stages', 'healing' or 'verify'.
  final String kind;
  bool fulfilled;
  DateTime? fulfilledAt;

  /// Prepaid order: paid through checkout before it went to the admin.
  bool paid;
  num? price;

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'kind': kind,
        'fulfilled': fulfilled,
        'fulfilledAt': fulfilledAt?.toIso8601String(),
        'paid': paid,
        if (price != null) 'price': price,
      };

  factory WordRequest.fromJson(Map<String, dynamic> j) => WordRequest(
        id: j['id'] as String? ?? '',
        word: j['word'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        kind: j['kind'] as String? ?? 'word',
        fulfilled: j['fulfilled'] as bool? ?? false,
        fulfilledAt: j['fulfilledAt'] == null
            ? null
            : DateTime.tryParse(j['fulfilledAt'] as String),
        paid: j['paid'] as bool? ?? false,
        price: j['price'] as num?,
      );
}

/// What [WordRequestStore.askMeaning] did.
enum MeaningAsk {
  /// The server confirmed the write; the admin sees it in Requests.
  sent,

  /// No answer from the server yet (offline). Firestore keeps the write and
  /// sends it when the phone is back online; it is not confirmed yet.
  waiting,

  /// This person already asked for this word's meaning.
  alreadyAsked,

  /// The admin has already answered an earlier request for this word.
  ready,
}

class WordRequestStore extends ChangeNotifier {
  WordRequestStore._();
  static final WordRequestStore instance = WordRequestStore._();

  static const _prefsKey = 'nwsb_word_requests_v1';
  static const _queueKey = 'nwsb_word_requests_outbox_v1';
  static const _pendingKey = 'nwsb_meaning_requests_unconfirmed_v1';

  /// Meaning requests written while offline, not yet confirmed by the server:
  /// normalised word -> {'word', 'wordKey', 'at', 'uid'}.
  final Map<String, Map<String, dynamic>> _pending = {};
  final Set<String> _watching = {};
  bool _pendingLoaded = false;

  Future<void> _loadPending() async {
    if (_pendingLoaded) return;
    _pendingLoaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_pendingKey);
      if (raw != null && raw.isNotEmpty) {
        (jsonDecode(raw) as Map).forEach((k, v) => _pending['$k'] = Map<String, dynamic>.from(v as Map));
      }
    } catch (_) {}
  }

  Future<void> _savePending() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_pendingKey, jsonEncode(_pending));
    } catch (_) {}
  }

  /// Test hook: forgets the unconfirmed meaning requests.
  @visibleForTesting
  Future<void> debugClearPending() async {
    _pending.clear();
    _pendingLoaded = true;
    await _savePending();
  }

  /// True when a meaning request for [word] was written but the server has
  /// not confirmed it yet.
  Future<bool> meaningWaiting(String word) async {
    await _loadPending();
    return _pending.containsKey(_norm(word));
  }

  /// Starts watching an unconfirmed meaning request; [onConfirmed] runs once
  /// the server has it.
  void watchMeaning(String word, void Function() onConfirmed) {
    final n = _norm(word);
    final row = _pending[n];
    if (row == null || !_watching.add(n)) return;
    final uid = '${row['uid']}';
    final at = (row['at'] as num).toInt();
    late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>> sub;
    sub = FirebaseFirestore.instance.collection('requests').doc('${uid}_$at').snapshots(includeMetadataChanges: true).listen((snap) async {
      if (!snap.exists || snap.metadata.hasPendingWrites) return;
      await sub.cancel();
      _watching.remove(n);
      final r = _pending.remove(n);
      await _savePending();
      if (r != null) {
        _items.insert(
          0,
          WordRequest(
            id: 'wr_$at',
            word: '${r['word']}',
            notes: 'Asked for the meaning',
            createdAt: DateTime.fromMillisecondsSinceEpoch(at),
            kind: 'meaning',
          ),
        );
        await _persist();
        notifyListeners();
      }
      onConfirmed();
    }, onError: (_) {
      _watching.remove(n);
    });
  }
  StreamSubscription<User?>? _authSub;

  /// Flushes parked requests whenever someone signs in.
  void startSync() {
    if (!NwsbFirebase.ready || _authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u != null) unawaited(_flush());
    });
  }

  Map<String, dynamic> _row(User u, String word, String notes, int at, [String kind = 'word', num? price]) => {
        'kind': kind,
        'word': word.length > 80 ? word.substring(0, 80) : word,
        'notes': notes.length > 500 ? notes.substring(0, 500) : notes,
        'uid': u.uid,
        'email': u.email,
        'name': u.displayName,
        'status': 'new',
        'at': at,
        'source': 'flutter',
        if (price != null) 'price': price,
        if (price != null) 'currency': 'INR',
      };

  /// One document per request (`{uid}_{at}`), so a retry or a flush of a
  /// parked copy can never create a second request.
  DocumentReference<Map<String, dynamic>> _doc(User u, int at) =>
      FirebaseFirestore.instance.collection('requests').doc('${u.uid}_$at');

  /// Sends one request, or parks it. Never throws.
  Future<bool> _send(String word, String notes, int at, [String kind = 'word', num? price]) async {
    final u = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    if (u != null) {
      try {
        final doc = _doc(u, at);
        await doc.set(_row(u, word, notes, at, kind, price)).timeout(const Duration(seconds: 12));
        tellAdmins('request', doc.id);
        return true;
      } on TimeoutException {
        // Offline: Firestore keeps the write queued and sends it when the
        // phone is back online. Parking a copy too would send it twice.
        return true;
      } catch (e) {
        debugPrint('NowssB request not sent: $e');
      }
    }
    try {
      final p = await SharedPreferences.getInstance();
      final q = p.getStringList(_queueKey) ?? <String>[];
      // Parked under the account that made it ('' = signed out).
      q.add(jsonEncode({'word': word, 'notes': notes, 'at': at, 'kind': kind, 'uid': u?.uid ?? '', if (price != null) 'price': price}));
      await p.setStringList(_queueKey, q.length > 30 ? q.sublist(q.length - 30) : q);
    } catch (_) {}
    return false;
  }

  /// Sends parked requests that belong to the signed-in account (or were made
  /// signed out); another account's parked requests stay parked for it.
  Future<void> _flush() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final p = await SharedPreferences.getInstance();
    final q = p.getStringList(_queueKey) ?? const <String>[];
    if (q.isEmpty) return;
    await p.remove(_queueKey);
    final keep = <String>[];
    for (final raw in q) {
      try {
        final m = jsonDecode(raw) as Map;
        final owner = '${m['uid'] ?? ''}';
        if (owner.isNotEmpty && owner != u.uid) {
          keep.add(raw);
          continue;
        }
        final at = (m['at'] as num).toInt();
        final ref = _doc(u, at);
        try {
          await ref.set(_row(u, '${m['word']}', '${m['notes'] ?? ''}', at, '${m['kind'] ?? 'word'}', m['price'] as num?));
          tellAdmins('request', ref.id);
        } catch (_) {
          // Already delivered earlier (the doc exists and only admins may
          // update it): drop the parked copy. Otherwise keep it for later.
          final have = await ref.get().then((d) => d.exists, onError: (_) => false);
          if (!have) keep.add(raw);
        }
      } catch (_) {
        keep.add(raw);
      }
    }
    if (keep.isNotEmpty) {
      final now = p.getStringList(_queueKey) ?? <String>[];
      await p.setStringList(_queueKey, [...keep, ...now]);
    }
  }

  final List<WordRequest> _items = [];
  bool _loaded = false;

  List<WordRequest> get items => List.unmodifiable(_items);
  List<WordRequest> get pending =>
      _items.where((e) => !e.fulfilled).toList(growable: false);
  List<WordRequest> get fulfilled =>
      _items.where((e) => e.fulfilled).toList(growable: false);

  /// Test hook: forgets the in-memory list so the next load reads prefs.
  @visibleForTesting
  void debugReset() {
    _items.clear();
    _loaded = false;
  }

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final e in list) {
          if (e is Map<String, dynamic>) {
            _items.add(WordRequest.fromJson(e));
          } else if (e is Map) {
            _items.add(WordRequest.fromJson(Map<String, dynamic>.from(e)));
          }
        }
      } catch (_) {
        // Corrupt prefs — start fresh.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  /// [kind] 'word' (default), 'healing' or 'verify' — the admin
  /// Requests queue shows it.
  Future<WordRequest> submit({required String word, String notes = '', String kind = 'word', bool paid = false, num? price}) async {
    await ensureLoaded();
    final cleaned = word.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError('Word is required');
    }
    final stop = AppControl.instance.blockFor('requests');
    if (stop != null) throw ArgumentError(stop);
    final req = WordRequest(
      id: 'wr_${DateTime.now().millisecondsSinceEpoch}',
      word: cleaned,
      notes: notes.trim(),
      createdAt: DateTime.now(),
      kind: kind,
      paid: paid,
      price: price,
    );
    _items.insert(0, req);
    await _persist();
    notifyListeners();
    unawaited(_send(req.word, req.notes, req.createdAt.millisecondsSinceEpoch, kind, paid ? price : null));
    return req;
  }

  static String _norm(String w) => w.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// True when this phone already holds an open request of [kind] for [word].
  bool hasOpen(String word, String kind) {
    final n = _norm(word);
    return _items.any((e) => e.kind == kind && !e.fulfilled && _norm(e.word) == n);
  }

  /// Asks the server whether this account already asked: 'new', 'done',
  /// 'declined', or null (none found, offline, or signed out).
  Future<String?> serverStatus(String word, String kind) async {
    final u = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    if (u == null) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('requests')
          .where('uid', isEqualTo: u.uid)
          .where('kind', isEqualTo: kind)
          .where('word', isEqualTo: word.length > 80 ? word.substring(0, 80) : word)
          .limit(10)
          .get()
          .timeout(const Duration(seconds: 6));
      String? best;
      for (final d in snap.docs) {
        final st = '${d.data()['status'] ?? 'new'}';
        if (st == 'declined') continue;
        if (st == 'done' || st == 'fulfilled') return 'done';
        best = 'new';
      }
      return best;
    } catch (_) {
      return null;
    }
  }

  /// "Request the meaning" from the Practice results. It goes straight to
  /// Firestore `requests` (kind 'meaning'), where the admin sees it, and is
  /// never parked as if it had been sent: signed out or refused means it
  /// throws and nothing is recorded as asked. This phone's list is only
  /// used to stop a second request for the same word. One request per word
  /// per person: a repeat tap (or a second phone) finds the first one.
  Future<MeaningAsk> askMeaning({required String word, required String wordKey}) async {
    await ensureLoaded();
    final cleaned = word.trim();
    if (cleaned.isEmpty) throw ArgumentError('Word is required');
    await _loadPending();
    if (_pending.containsKey(_norm(cleaned))) return MeaningAsk.waiting;
    if (hasOpen(cleaned, 'meaning')) return MeaningAsk.alreadyAsked;
    final stop = AppControl.instance.blockFor('requests');
    if (stop != null) throw ArgumentError(stop);
    final u = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    if (u == null) throw ArgumentError('Sign in to ask for a meaning.');
    final server = await serverStatus(cleaned, 'meaning');
    if (server == 'done') return MeaningAsk.ready;
    final at = DateTime.now().millisecondsSinceEpoch;
    final req = WordRequest(
      id: 'wr_$at',
      word: cleaned,
      notes: 'Asked for the meaning after practising it (word: $wordKey).',
      createdAt: DateTime.fromMillisecondsSinceEpoch(at),
      kind: 'meaning',
    );
    if (server == 'new') {
      _items.insert(0, req);
      await _persist();
      notifyListeners();
      return MeaningAsk.alreadyAsked;
    }
    try {
      final doc = _doc(u, at);
      await doc.set(_row(u, cleaned, req.notes, at, 'meaning')).timeout(const Duration(seconds: 12));
      tellAdmins('request', doc.id);
    } on TimeoutException {
      // No answer from the server: Firestore keeps the write and sends it
      // when the phone is back online, but it is NOT confirmed, so this is
      // not reported as sent. It becomes "Requested" once the server has it.
      _pending[_norm(cleaned)] = {'word': cleaned, 'wordKey': wordKey, 'at': at, 'uid': u.uid};
      await _savePending();
      return MeaningAsk.waiting;
    } catch (e) {
      debugPrint('NowssB meaning request not sent: $e');
      throw ArgumentError('Could not send the request. Check your connection and try again.');
    }
    _items.insert(0, req);
    await _persist();
    notifyListeners();
    return MeaningAsk.sent;
  }

  /// Reads this account's requests from the server so a request the admin
  /// has answered shows as Fulfilled here.
  Future<void> refreshStatuses() async {
    await ensureLoaded();
    final u = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    if (u == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('requests')
          .where('uid', isEqualTo: u.uid)
          .limit(100)
          .get()
          .timeout(const Duration(seconds: 8));
      final done = <int>{};
      for (final d in snap.docs) {
        final st = '${d.data()['status'] ?? 'new'}';
        final at = d.data()['at'];
        if ((st == 'done' || st == 'fulfilled') && at is num) done.add(at.toInt());
      }
      var changed = false;
      for (final r in _items) {
        final at = int.tryParse(r.id.replaceFirst('wr_', ''));
        if (!r.fulfilled && at != null && done.contains(at)) {
          r.fulfilled = true;
          changed = true;
        }
      }
      if (changed) {
        await _persist();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markFulfilled(String id) async {
    await ensureLoaded();
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _items[i].fulfilled = true;
    _items[i].fulfilledAt = DateTime.now();
    await _persist();
    notifyListeners();
  }

  Future<void> reopen(String id) async {
    await ensureLoaded();
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _items[i].fulfilled = false;
    _items[i].fulfilledAt = null;
    await _persist();
    notifyListeners();
  }
}
