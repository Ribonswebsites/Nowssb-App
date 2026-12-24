/// Persistent Notes store for NowssB ("My Notes" section & pages).
///
/// Stores user notes, checklists, atmospheric mood themes, attached images,
/// word links, and typography formatting locally in [SharedPreferences].
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Atmospheric gradient mood for a note (shifts the background gradient).
enum NoteMood {
  forest('Forest', Color(0xFF4B6E7A), Color(0xFF5F834F), Color(0xFF070C06)),
  ocean('Ocean', Color(0xFF3E638E), Color(0xFF608AD4), Color(0xFF060B12)),
  dusk('Dusk', Color(0xFF5C4B41), Color(0xFF8C6B4F), Color(0xFF0D0906)),
  midnight('Midnight', Color(0xFF283E4A), Color(0xFF16242C), Color(0xFF060606));

  const NoteMood(this.label, this.top, this.mid, this.bottom);
  final String label;
  final Color top;
  final Color mid;
  final Color bottom;

  NoteMood get next => NoteMood.values[(index + 1) % NoteMood.values.length];

  static NoteMood fromName(String? raw) => NoteMood.values.firstWhere(
        (m) => m.name == raw,
        orElse: () => NoteMood.forest,
      );
}

/// Category of a note used for filtering and bento presentation.
enum NoteKind {
  plan('Plans'),
  image('Images'),
  lecture('Reflections'),
  reflection('Notes');

  const NoteKind(this.label);
  final String label;

  static NoteKind fromName(String? raw) => NoteKind.values.firstWhere(
        (k) => k.name == raw,
        orElse: () => NoteKind.reflection,
      );
}

/// Curated offline atmospheric images bundled in assets/notes/.
const kNotesCuratedImages = <String>[
  'assets/notes/notes_sepia_walk.jpg',
  'assets/notes/notes_cream_portrait.jpg',
  'assets/notes/notes_warm_lean.jpg',
  'assets/notes/notes_mist_glass.jpg',
  'assets/notes/notes_prism_glow.jpg',
  'assets/notes/notes_dusk_horizon.jpg',
  'assets/notes/notes_sunlit_reflection.jpg',
];

/// A single checkable item inside a note's checklist.
class NoteChecklistItem {
  const NoteChecklistItem({
    required this.id,
    required this.text,
    this.done = false,
  });

  final String id;
  final String text;
  final bool done;

  NoteChecklistItem copyWith({String? text, bool? done}) => NoteChecklistItem(
        id: id,
        text: text ?? this.text,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done};

  factory NoteChecklistItem.fromJson(Map<String, dynamic> m) =>
      NoteChecklistItem(
        id: (m['id'] ?? '').toString(),
        text: (m['text'] ?? '').toString(),
        done: m['done'] == true,
      );
}

/// A single persisted user note in NowssB.
class NowssbNote {
  const NowssbNote({
    required this.id,
    required this.title,
    required this.body,
    this.kind = NoteKind.reflection,
    this.mood = NoteMood.forest,
    this.favorite = false,
    this.checklist = const [],
    this.images = const [],
    this.wordTag = '',
    this.fontSize = 16,
    this.textAlignIndex = 0,
    this.fontWeightIndex = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final NoteKind kind;
  final NoteMood mood;
  final bool favorite;
  final List<NoteChecklistItem> checklist;
  final List<String> images;
  final String wordTag;
  final double fontSize;
  final int textAlignIndex;
  final int fontWeightIndex;
  final DateTime createdAt;
  final DateTime updatedAt;

  TextAlign get textAlign => switch (textAlignIndex) {
        1 => TextAlign.center,
        2 => TextAlign.right,
        _ => TextAlign.left,
      };

  FontWeight get fontWeight => switch (fontWeightIndex) {
        1 => FontWeight.w500,
        2 => FontWeight.w700,
        _ => FontWeight.w400,
      };

  NowssbNote copyWith({
    String? title,
    String? body,
    NoteKind? kind,
    NoteMood? mood,
    bool? favorite,
    List<NoteChecklistItem>? checklist,
    List<String>? images,
    String? wordTag,
    double? fontSize,
    int? textAlignIndex,
    int? fontWeightIndex,
    DateTime? updatedAt,
  }) =>
      NowssbNote(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        kind: kind ?? this.kind,
        mood: mood ?? this.mood,
        favorite: favorite ?? this.favorite,
        checklist: checklist ?? this.checklist,
        images: images ?? this.images,
        wordTag: wordTag ?? this.wordTag,
        fontSize: fontSize ?? this.fontSize,
        textAlignIndex: textAlignIndex ?? this.textAlignIndex,
        fontWeightIndex: fontWeightIndex ?? this.fontWeightIndex,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'kind': kind.name,
        'mood': mood.name,
        'favorite': favorite,
        'checklist': [for (final c in checklist) c.toJson()],
        'images': images,
        'wordTag': wordTag,
        'fontSize': fontSize,
        'textAlignIndex': textAlignIndex,
        'fontWeightIndex': fontWeightIndex,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory NowssbNote.fromJson(Map<String, dynamic> m) {
    final now = DateTime.now();
    return NowssbNote(
      id: (m['id'] ?? '').toString(),
      title: (m['title'] ?? '').toString(),
      body: (m['body'] ?? '').toString(),
      kind: NoteKind.fromName(m['kind']?.toString()),
      mood: NoteMood.fromName(m['mood']?.toString()),
      favorite: m['favorite'] == true,
      checklist: [
        for (final raw in (m['checklist'] as List? ?? const []))
          if (raw is Map<String, dynamic>) NoteChecklistItem.fromJson(raw),
      ],
      images: [
        for (final raw in (m['images'] as List? ?? const [])) raw.toString(),
      ],
      wordTag: (m['wordTag'] ?? '').toString(),
      fontSize: ((m['fontSize'] as num?)?.toDouble() ?? 16).clamp(14, 20),
      textAlignIndex: ((m['textAlignIndex'] as num?)?.toInt() ?? 0).clamp(0, 2),
      fontWeightIndex:
          ((m['fontWeightIndex'] as num?)?.toInt() ?? 0).clamp(0, 2),
      createdAt: DateTime.tryParse((m['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((m['updatedAt'] ?? '').toString()) ?? now,
    );
  }
}

/// Human-friendly relative timestamp ("Just now", "Updated 2m ago", etc.).
String formatNoteUpdated(DateTime dt, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final diff = ref.difference(dt);
  if (diff.inSeconds < 60) return 'Updated just now';
  if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
  if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
  if (diff.inDays < 7) return 'Updated ${diff.inDays}d ago';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]}';
}

/// Date string matching the reference header ("24 december").
(String day, String month) formatNotesHeaderDate([DateTime? now]) {
  final d = now ?? DateTime.now();
  const months = [
    'january', 'february', 'march', 'april', 'may', 'june',
    'july', 'august', 'september', 'october', 'november', 'december',
  ];
  return ('${d.day}', months[d.month - 1]);
}

/// Persistent singleton store for all NowssB notes.
class NotesStore extends ChangeNotifier {
  NotesStore._();
  static final NotesStore instance = NotesStore._();

  static const _prefsKey = 'nowssb.notes.v1';

  List<NowssbNote> _notes = [];
  bool _loaded = false;
  int _seq = 0;

  bool get loaded => _loaded;
  List<NowssbNote> get notes => List.unmodifiable(_notes);
  int get count => _notes.length;

  NowssbNote? byId(String id) {
    for (final n in _notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// Filter notes by tab ('All', 'Favorites', 'Plans', 'Images', 'Reflections')
  /// and optional free-text search query.
  List<NowssbNote> filtered({String filter = 'All', String query = ''}) {
    final q = query.trim().toLowerCase();
    return _notes.where((n) {
      final matchesFilter = switch (filter) {
        'Favorites' => n.favorite,
        'Plans' => n.kind == NoteKind.plan || n.checklist.isNotEmpty,
        'Images' => n.kind == NoteKind.image || n.images.isNotEmpty,
        'Reflections' =>
          n.kind == NoteKind.lecture || n.kind == NoteKind.reflection,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return n.title.toLowerCase().contains(q) ||
          n.body.toLowerCase().contains(q) ||
          n.wordTag.toLowerCase().contains(q) ||
          n.checklist.any((c) => c.text.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> load({DateTime? now}) async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List;
        _notes = [
          for (final item in decoded)
            if (item is Map<String, dynamic>) NowssbNote.fromJson(item),
        ];
        _loaded = true;
        notifyListeners();
        return;
      } catch (_) {
        // Fall through to seed if stored JSON is corrupted.
      }
    }
    _notes = _seedNotes(now ?? DateTime.now());
    _loaded = true;
    await _save();
    notifyListeners();
  }

  /// Reset in-memory state for deterministic widget tests.
  void resetForTest() {
    _notes = [];
    _loaded = false;
    _seq = 0;
  }

  String _nextId(String prefix) {
    _seq++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_seq';
  }

  Future<NowssbNote> addNote({
    required String title,
    String body = '',
    NoteKind kind = NoteKind.reflection,
    NoteMood mood = NoteMood.forest,
    List<NoteChecklistItem> checklist = const [],
    List<String> images = const [],
    String wordTag = '',
    double fontSize = 16,
    int textAlignIndex = 0,
    int fontWeightIndex = 0,
  }) async {
    final now = DateTime.now();
    final note = NowssbNote(
      id: _nextId('note'),
      title: title.trim().isEmpty ? 'Untitled Note' : title.trim(),
      body: body.trim(),
      kind: kind,
      mood: mood,
      checklist: checklist,
      images: images,
      wordTag: wordTag.trim(),
      fontSize: fontSize,
      textAlignIndex: textAlignIndex,
      fontWeightIndex: fontWeightIndex,
      createdAt: now,
      updatedAt: now,
    );
    _notes = [note, ..._notes];
    await _save();
    notifyListeners();
    return note;
  }

  /// Quick-record a thought from the white pill bar.
  Future<NowssbNote?> quickRecord(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return null;
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final first = lines.first.trim();
    final title = first.length > 36 ? '${first.substring(0, 36).trim()}...' : first;
    final body = lines.length > 1 ? lines.skip(1).join('\n').trim() : text;
    return addNote(
      title: title,
      body: body,
      kind: NoteKind.reflection,
      mood: NoteMood.values[_notes.length % NoteMood.values.length],
    );
  }

  Future<void> updateNote(NowssbNote updated) async {
    final idx = _notes.indexWhere((n) => n.id == updated.id);
    if (idx == -1) return;
    final next = List<NowssbNote>.of(_notes);
    next[idx] = updated.copyWith(updatedAt: DateTime.now());
    _notes = next;
    await _save();
    notifyListeners();
  }

  /// Deletes a note and returns (note, originalIndex) for Undo support.
  Future<(NowssbNote, int)?> deleteNote(String id) async {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx == -1) return null;
    final removed = _notes[idx];
    final next = List<NowssbNote>.of(_notes)..removeAt(idx);
    _notes = next;
    await _save();
    notifyListeners();
    return (removed, idx);
  }

  Future<void> restoreNote(NowssbNote note, int index) async {
    final next = List<NowssbNote>.of(_notes);
    final safeIdx = index.clamp(0, next.length);
    next.insert(safeIdx, note);
    _notes = next;
    await _save();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final n = byId(id);
    if (n == null) return;
    await updateNote(n.copyWith(favorite: !n.favorite));
  }

  Future<void> toggleChecklistItem(String noteId, String itemId) async {
    final n = byId(noteId);
    if (n == null) return;
    final updatedItems = [
      for (final item in n.checklist)
        if (item.id == itemId) item.copyWith(done: !item.done) else item,
    ];
    await updateNote(n.copyWith(checklist: updatedItems));
  }

  Future<void> addChecklistItem(String noteId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final n = byId(noteId);
    if (n == null) return;
    final updatedItems = [
      ...n.checklist,
      NoteChecklistItem(id: _nextId('chk'), text: clean),
    ];
    await updateNote(n.copyWith(checklist: updatedItems));
  }

  Future<void> removeChecklistItem(String noteId, String itemId) async {
    final n = byId(noteId);
    if (n == null) return;
    final updatedItems =
        n.checklist.where((item) => item.id != itemId).toList();
    await updateNote(n.copyWith(checklist: updatedItems));
  }

  Future<void> addImageToNote(String noteId, String imagePath) async {
    final n = byId(noteId);
    if (n == null || n.images.contains(imagePath)) return;
    await updateNote(n.copyWith(images: [...n.images, imagePath]));
  }

  Future<void> removeImageFromNote(String noteId, String imagePath) async {
    final n = byId(noteId);
    if (n == null) return;
    await updateNote(
      n.copyWith(images: n.images.where((p) => p != imagePath).toList()),
    );
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode([for (final n in _notes) n.toJson()]),
    );
  }

  List<NowssbNote> _seedNotes(DateTime now) => [
        NowssbNote(
          id: 'seed_plan_schedule',
          title: 'New plan schedule',
          body:
              'Three quiet anchors to keep the breath steady and the mind resonant across the day.',
          kind: NoteKind.plan,
          mood: NoteMood.forest,
          favorite: false,
          checklist: const [
            NoteChecklistItem(id: 'chk_1', text: 'Morning Shabd'),
            NoteChecklistItem(id: 'chk_2', text: 'Breath & Calm'),
            NoteChecklistItem(id: 'chk_3', text: 'Sound Journal'),
          ],
          wordTag: 'Prana',
          createdAt: now.subtract(const Duration(hours: 3)),
          updatedAt: now.subtract(const Duration(minutes: 12)),
        ),
        NowssbNote(
          id: 'seed_image_notes',
          title: 'Image Notes',
          body:
              'Quiet dusk light after evening sound practice. Letting every lingering thought settle like mist over the horizon.',
          kind: NoteKind.image,
          mood: NoteMood.forest,
          favorite: true,
          images: const [
            'assets/notes/notes_dusk_horizon.jpg',
            'assets/notes/notes_mist_glass.jpg',
            'assets/notes/notes_prism_glow.jpg',
          ],
          wordTag: 'Chandra',
          createdAt: now.subtract(const Duration(hours: 5)),
          updatedAt: now.subtract(const Duration(minutes: 2)),
        ),
        NowssbNote(
          id: 'seed_my_reflections',
          title: 'My Reflections',
          body:
              'When you slow the exhale before listening, the resonance of each syllable lands deeper in the chest than in the mind.',
          kind: NoteKind.lecture,
          mood: NoteMood.forest,
          favorite: false,
          images: const [
            'assets/notes/notes_cream_portrait.jpg',
            'assets/notes/notes_warm_lean.jpg',
          ],
          wordTag: 'Ananda',
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(hours: 1)),
        ),
        NowssbNote(
          id: 'seed_ocean_stillness',
          title: 'Evening sound ritual',
          body:
              'Five minutes of unhurried listening with eyes closed before sleep cleared all mental noise from the afternoon.',
          kind: NoteKind.reflection,
          mood: NoteMood.ocean,
          favorite: false,
          images: const [
            'assets/notes/notes_mist_glass.jpg',
          ],
          checklist: const [
            NoteChecklistItem(id: 'chk_4', text: 'Dim room lights'),
            NoteChecklistItem(id: 'chk_5', text: 'Listen to Soma'),
          ],
          wordTag: 'Soma',
          createdAt: now.subtract(const Duration(days: 2)),
          updatedAt: now.subtract(const Duration(hours: 4)),
        ),
      ];
}
