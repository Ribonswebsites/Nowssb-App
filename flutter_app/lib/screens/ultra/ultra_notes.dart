/// My Notes — Home section + full Notes page, Note detail canvas, and
/// Focused editor for NowssB, built to match the atmospheric liquid-glass
/// design of DZklZy7jMqF for both iOS and Android.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/nowssb_notes.dart';

// ── Typography & Palette ────────────────────────────────────────────────────

TextStyle _outfit(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double? spacing,
}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

const _kObsidian = Color(0xFF060606);
const _kSageAccent = Color(0xFF6B8F5F);
const _kSkyAccent = Color(0xFF608AD4);

const _kNowssbWordTags = <String>[
  'Ananda',
  'Prana',
  'Shakti',
  'Soma',
  'Chandra',
  'Aarogya',
  'Kapha',
  'Surya',
  'Ojas',
];

// ── Shared Visual Primitives ────────────────────────────────────────────────

/// Renders either a bundled asset image or a user-picked local file image.
class _NotePhoto extends StatelessWidget {
  const _NotePhoto(this.path, {this.fit = BoxFit.cover});
  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A2A1E)),
      );
    }
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A2A1E)),
    );
  }
}

/// Real frosted liquid-glass surface with backdrop blur and specular rim.
class _GlassBox extends StatelessWidget {
  const _GlassBox({
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.tint = const Color(0x28FFFFFF),
    this.borderColor = const Color(0x38FFFFFF),
    this.blur = 18,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final Color borderColor;
  final double blur;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: borderColor, width: 1),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tint.withValues(alpha: (tint.a + 0.08).clamp(0.0, 1.0)),
                  tint,
                  tint.withValues(alpha: (tint.a * 0.65).clamp(0.0, 1.0)),
                ],
              ),
            ),
            child: child,
          ),
        ),
      );
}

/// Frosted circular icon button (back, grid, heart, mic).
class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.filledWhite = false,
    this.iconColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool filledWhite;
  final Color? iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: filledWhite
          ? Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: iconSize, color: iconColor ?? const Color(0xFF10201A)),
            )
          : _GlassBox(
              radius: size / 2,
              blur: 16,
              tint: const Color(0x28FFFFFF),
              borderColor: const Color(0x40FFFFFF),
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: iconSize, color: iconColor ?? Colors.white),
              ),
            ),
    );
    if (tooltip == null) return child;
    return Semantics(button: true, label: tooltip, child: Tooltip(message: tooltip!, child: child));
  }
}

/// Signature liquid-glass refractive lens heart button from Phone 1's photo cards.
class _LiquidGlassHeartLens extends StatelessWidget {
  const _LiquidGlassHeartLens({
    super.key,
    required this.favorite,
    required this.onTap,
    this.size = 44,
    this.refractive = true,
  });

  final bool favorite;
  final VoidCallback onTap;
  final double size;
  final bool refractive;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Semantics(
          button: true,
          label: favorite ? 'Remove from favorites' : 'Add to favorites',
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: refractive
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0x99FFFFFF),
                        Color(0x26FFFFFF),
                        Color(0x66D7E5DE),
                      ],
                    )
                  : null,
              color: refractive ? null : const Color(0x2EFFFFFF),
              border: Border.all(
                color: Colors.white.withValues(alpha: refractive ? 0.55 : 0.30),
                width: refractive ? 1.4 : 1.0,
              ),
              boxShadow: refractive
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  margin: EdgeInsets.all(refractive ? 3.5 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: refractive
                        ? Colors.black.withValues(alpha: 0.14)
                        : Colors.transparent,
                    border: refractive
                        ? Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: size * 0.42,
                    color: favorite ? const Color(0xFFFF6B81) : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Interactive frosted checklist pill matching "Buy-food / GYM / Invest" on Phone 1.
class _ChecklistGlassPill extends StatelessWidget {
  const _ChecklistGlassPill({
    super.key,
    required this.item,
    required this.onToggle,
    this.compact = false,
  });

  final NoteChecklistItem item;
  final VoidCallback onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: item.done
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.10),
            border: Border.all(
              color: Colors.white.withValues(alpha: item.done ? 0.38 : 0.22),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 16 : 18,
                height: compact ? 16 : 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.done ? Colors.white : Colors.transparent,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: item.done ? 1 : 0.45),
                    width: 1.4,
                  ),
                ),
                alignment: Alignment.center,
                child: item.done
                    ? const Icon(Icons.check_rounded, size: 11, color: Color(0xFF1A2E1A))
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _outfit(
                    compact ? 12 : 13,
                    weight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: item.done ? 0.65 : 0.94),
                  ).copyWith(
                    decoration: item.done ? TextDecoration.lineThrough : null,
                    decorationColor: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Renders a note title with the second word bolded (just like "New **plan** / schedule").
class _AccentTitle extends StatelessWidget {
  const _AccentTitle(this.title, {this.size = 21, this.maxLines = 2});
  final String title;
  final double size;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final parts = title.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) {
      return Text(
        title,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: _outfit(size, weight: FontWeight.w500, height: 1.15),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${parts[0]} ',
            style: _outfit(size, weight: FontWeight.w300, height: 1.14),
          ),
          TextSpan(
            text: parts[1],
            style: _outfit(size, weight: FontWeight.w600, height: 1.14),
          ),
          if (parts.length > 2)
            TextSpan(
              text: '\n${parts.skip(2).join(' ')}',
              style: _outfit(size, weight: FontWeight.w300, height: 1.14),
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// 3D frosted glass folder graphic with peeking photo cards (Phone 1 bottom-right).
class _GlassFolderGraphic extends StatelessWidget {
  const _GlassFolderGraphic({required this.images, this.height = 76});
  final List<String> images;
  final double height;

  @override
  Widget build(BuildContext context) {
    final imgA = images.isNotEmpty ? images.first : kNotesCuratedImages[1];
    final imgB = images.length > 1 ? images[1] : kNotesCuratedImages[0];
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Back peeking photo (tilted left)
          Positioned(
            top: 2,
            left: 10,
            child: Transform.rotate(
              angle: -0.14,
              child: Container(
                width: height * 0.68,
                height: height * 0.72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10.5),
                  child: _NotePhoto(imgB),
                ),
              ),
            ),
          ),
          // Front peeking photo (tilted slightly right)
          Positioned(
            top: 0,
            right: 12,
            child: Transform.rotate(
              angle: 0.08,
              child: Container(
                width: height * 0.74,
                height: height * 0.76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10.5),
                  child: _NotePhoto(imgA),
                ),
              ),
            ),
          ),
          // Frosted front folder pocket
          Positioned(
            left: 4,
            right: 4,
            bottom: 0,
            height: height * 0.54,
            child: const _GlassBox(
              radius: 14,
              blur: 14,
              tint: Color(0x45DCE6D8),
              borderColor: Color(0x55FFFFFF),
              child: SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

/// White quick-capture pill ("What would you like to record?" + send button).
class _QuickCaptureBar extends StatelessWidget {
  const _QuickCaptureBar({
    super.key,
    required this.controller,
    required this.onSubmit,
    this.compact = false,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(compact ? 16 : 20, compact ? 5 : 6, compact ? 6 : 7, compact ? 5 : 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('notes-quick-input'),
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSubmit(),
                style: _outfit(compact ? 13.5 : 14.5, color: const Color(0xFF10201A)),
                decoration: InputDecoration(
                  hintText: 'What would you like to record?',
                  hintStyle: _outfit(compact ? 13.5 : 14.5, color: const Color(0xFF7B8782)),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const ValueKey('notes-quick-send'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onSubmit();
              },
              child: Container(
                width: compact ? 38 : 42,
                height: compact ? 38 : 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F4),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.send_rounded,
                  size: 18,
                  color: Color(0xFF1C4740),
                ),
              ),
            ),
          ],
        ),
      );
}

// ── Home Section Card (Ultra Simple Home) ───────────────────────────────────

/// Embedded "My Notes" bento section rendered on [UltraHome].
class UltraNotesSectionCard extends StatefulWidget {
  const UltraNotesSectionCard({super.key, required this.onOpenPage});
  final VoidCallback onOpenPage;

  @override
  State<UltraNotesSectionCard> createState() => _UltraNotesSectionCardState();
}

class _UltraNotesSectionCardState extends State<UltraNotesSectionCard> {
  final _quickCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    NotesStore.instance.load();
  }

  @override
  void dispose() {
    _quickCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitQuick() async {
    final text = _quickCtrl.text.trim();
    if (text.isEmpty) {
      widget.onOpenPage();
      return;
    }
    await NotesStore.instance.quickRecord(text);
    _quickCtrl.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Note saved', style: _outfit(13.5, weight: FontWeight.w500)),
        backgroundColor: const Color(0xFF1A2E1A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openDetail(NowssbNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => UltraNoteDetailPage(noteId: note.id)),
    );
  }

  Future<void> _openNewEditor() async {
    final created = await Navigator.of(context).push<NowssbNote>(
      MaterialPageRoute<NowssbNote>(builder: (_) => const UltraNoteEditorPage()),
    );
    if (created != null && mounted) {
      _openDetail(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (dayStr, monthStr) = formatNotesHeaderDate();
    return ListenableBuilder(
      listenable: NotesStore.instance,
      builder: (context, _) {
        final all = NotesStore.instance.notes;
        final planNote = all.where((n) => n.kind == NoteKind.plan || n.checklist.isNotEmpty).firstOrNull ??
            all.firstOrNull;
        final imageNote = all.where((n) => n.kind == NoteKind.image || n.images.isNotEmpty).firstOrNull;
        final lectureNote = all.where((n) => n.kind == NoteKind.lecture && n.id != imageNote?.id).firstOrNull ??
            all.where((n) => n.id != planNote?.id && n.id != imageNote?.id).firstOrNull;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            key: const ValueKey('ultra-notes-section'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.34, 0.72, 1.0],
                colors: [
                  Color(0xFF476A78),
                  Color(0xFF4E7261),
                  Color(0xFF5D8147),
                  Color(0xFF172712),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1A2E1A).withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mini top bar: "All N" pill + date + "+" button
                    Row(
                      children: [
                        GestureDetector(
                          onTap: widget.onOpenPage,
                          child: _GlassBox(
                            radius: 999,
                            blur: 14,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('All', style: _outfit(13, weight: FontWeight.w500)),
                                const SizedBox(width: 6),
                                Text(
                                  '${all.length}',
                                  style: _outfit(12.5, color: Colors.white.withValues(alpha: 0.62)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: widget.onOpenPage,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$dayStr ',
                                  style: _outfit(12.5, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.86)),
                                ),
                                TextSpan(
                                  text: monthStr,
                                  style: _outfit(12.5, weight: FontWeight.w300, color: Colors.white.withValues(alpha: 0.72)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _GlassCircleButton(
                          key: const ValueKey('home-notes-add'),
                          icon: Icons.add_rounded,
                          size: 36,
                          iconSize: 20,
                          filledWhite: true,
                          tooltip: 'New note',
                          onTap: _openNewEditor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 2-column Bento preview matching Phone 1
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (planNote != null)
                            Expanded(
                              flex: 11,
                              child: _BentoPlanCard(
                                note: planNote,
                                compact: true,
                                onTap: () => _openDetail(planNote),
                                onToggleFavorite: () => NotesStore.instance.toggleFavorite(planNote.id),
                                onToggleItem: (itemId) =>
                                    NotesStore.instance.toggleChecklistItem(planNote.id, itemId),
                              ),
                            ),
                          if (planNote != null && (imageNote != null || lectureNote != null))
                            const SizedBox(width: 10),
                          if (imageNote != null || lectureNote != null)
                            Expanded(
                              flex: 10,
                              child: Column(
                                children: [
                                  if (imageNote != null)
                                    Expanded(
                                      child: _BentoImageCard(
                                        note: imageNote,
                                        compact: true,
                                        onTap: () => _openDetail(imageNote),
                                        onToggleFavorite: () =>
                                            NotesStore.instance.toggleFavorite(imageNote.id),
                                      ),
                                    ),
                                  if (imageNote != null && lectureNote != null)
                                    const SizedBox(height: 10),
                                  if (lectureNote != null)
                                    Expanded(
                                      child: _BentoFolderCard(
                                        note: lectureNote,
                                        compact: true,
                                        onTap: () => _openDetail(lectureNote),
                                        onToggleFavorite: () =>
                                            NotesStore.instance.toggleFavorite(lectureNote.id),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _QuickCaptureBar(
                      controller: _quickCtrl,
                      onSubmit: _submitQuick,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Bento Cards (shared by Home section and Full Notes Page) ────────────────

class _BentoPlanCard extends StatelessWidget {
  const _BentoPlanCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onToggleItem,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final ValueChanged<String> onToggleItem;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = note.checklist.take(3).toList();
    return GestureDetector(
      key: ValueKey('bento-plan-${note.id}'),
      onTap: onTap,
      child: _GlassBox(
        radius: compact ? 24 : 28,
        blur: 18,
        tint: const Color(0x2BFFFFFF),
        borderColor: const Color(0x38FFFFFF),
        padding: EdgeInsets.all(compact ? 12 : 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: _LiquidGlassHeartLens(
                favorite: note.favorite,
                onTap: onToggleFavorite,
                size: compact ? 36 : 42,
                refractive: false,
              ),
            ),
            SizedBox(height: compact ? 4 : 8),
            _AccentTitle(note.title, size: compact ? 18 : 22, maxLines: 2),
            SizedBox(height: compact ? 12 : 16),
            if (items.isNotEmpty)
              for (var i = 0; i < items.length; i++) ...[
                _ChecklistGlassPill(
                  key: ValueKey('chk-pill-${items[i].id}'),
                  item: items[i],
                  compact: compact,
                  onToggle: () => onToggleItem(items[i].id),
                ),
                if (i != items.length - 1) SizedBox(height: compact ? 7 : 9),
              ]
            else
              Text(
                note.body,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: _outfit(compact ? 12.5 : 13.5, color: Colors.white.withValues(alpha: 0.8), height: 1.4),
              ),
          ],
        ),
      ),
    );
  }
}

class _BentoImageCard extends StatelessWidget {
  const _BentoImageCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cover = note.images.isNotEmpty ? note.images.first : kNotesCuratedImages.first;
    return GestureDetector(
      key: ValueKey('bento-image-${note.id}'),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 124 : 156),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 24 : 28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(compact ? 23 : 27),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _NotePhoto(cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.35, 1.0],
                    colors: [Colors.transparent, Color(0xCC12100E)],
                  ),
                ),
              ),
              Positioned(
                top: compact ? 8 : 10,
                right: compact ? 8 : 10,
                child: _LiquidGlassHeartLens(
                  favorite: note.favorite,
                  onTap: onToggleFavorite,
                  size: compact ? 38 : 44,
                ),
              ),
              Positioned(
                left: compact ? 12 : 14,
                right: compact ? 12 : 14,
                bottom: compact ? 10 : 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _outfit(compact ? 14.5 : 16, weight: FontWeight.w500),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      formatNoteUpdated(note.updatedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _outfit(compact ? 10.5 : 11, color: Colors.white.withValues(alpha: 0.72)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoFolderCard extends StatelessWidget {
  const _BentoFolderCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final bool compact;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: ValueKey('bento-folder-${note.id}'),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 124 : 150),
          child: _GlassBox(
            radius: compact ? 24 : 28,
            blur: 18,
            tint: const Color(0x30A9C797),
            borderColor: const Color(0x40FFFFFF),
            padding: EdgeInsets.all(compact ? 10 : 12),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(right: compact ? 14 : 18, top: 2),
                      child: _GlassFolderGraphic(
                        images: note.images,
                        height: compact ? 64 : 78,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _outfit(compact ? 14 : 15.5, weight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.north_east_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: _LiquidGlassHeartLens(
                    favorite: note.favorite,
                    onTap: onToggleFavorite,
                    size: compact ? 38 : 44,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Wide atmospheric glass card below the quick-capture bar (like the sky-blue
/// card peeking at the bottom of Phone 1).
class _WideAtmosphericNoteCard extends StatelessWidget {
  const _WideAtmosphericNoteCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final bgImage = note.images.isNotEmpty ? note.images.first : kNotesCuratedImages[3];
    return GestureDetector(
      key: ValueKey('wide-note-${note.id}'),
      onTap: onTap,
      child: Container(
        height: 124,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [note.mood.top, note.mood.mid],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: 0.62, child: _NotePhoto(bgImage)),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      note.mood.top.withValues(alpha: 0.72),
                      note.mood.mid.withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AccentTitle(note.title, size: 20, maxLines: 2),
                          const Spacer(),
                          Row(
                            children: [
                              if (note.wordTag.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    note.wordTag,
                                    style: _outfit(11, weight: FontWeight.w500),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  formatNoteUpdated(note.updatedAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _outfit(11.5, color: Colors.white.withValues(alpha: 0.78)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _LiquidGlassHeartLens(
                      favorite: note.favorite,
                      onTap: onToggleFavorite,
                      size: 42,
                      refractive: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Full Notes Page (Phone 1 — Dot-for-Dot) ─────────────────────────────────

class UltraNotesPage extends StatefulWidget {
  const UltraNotesPage({super.key, this.now});

  /// Optional clock override for deterministic tests.
  final DateTime? now;

  @override
  State<UltraNotesPage> createState() => _UltraNotesPageState();
}

class _UltraNotesPageState extends State<UltraNotesPage> {
  final _quickCtrl = TextEditingController();
  String _filter = 'All';
  String _search = '';
  bool _listMode = false;

  static const _filters = ['All', 'Favorites', 'Plans', 'Images', 'Reflections'];

  @override
  void initState() {
    super.initState();
    NotesStore.instance.load(now: widget.now);
  }

  @override
  void dispose() {
    _quickCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitQuick() async {
    final text = _quickCtrl.text.trim();
    if (text.isEmpty) return;
    await NotesStore.instance.quickRecord(text);
    _quickCtrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  void _openDetail(NowssbNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => UltraNoteDetailPage(noteId: note.id)),
    );
  }

  Future<void> _openCreateEditor() async {
    final created = await Navigator.of(context).push<NowssbNote>(
      MaterialPageRoute<NowssbNote>(builder: (_) => const UltraNoteEditorPage()),
    );
    if (created != null && mounted) {
      _openDetail(created);
    }
  }

  void _openFilterSheet() {
    final searchCtrl = TextEditingController(text: _search);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 32,
          blur: 24,
          tint: const Color(0xCC0D1610),
          borderColor: const Color(0x33FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: StatefulBuilder(
            builder: (ctx, setSheet) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Filter & Search Notes', style: _outfit(18, weight: FontWeight.w500)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: TextField(
                    key: const ValueKey('notes-search-input'),
                    controller: searchCtrl,
                    style: _outfit(14.5),
                    onChanged: (v) {
                      setState(() => _search = v);
                      setSheet(() {});
                    },
                    decoration: InputDecoration(
                      icon: Icon(Icons.search_rounded, size: 19, color: Colors.white.withValues(alpha: 0.65)),
                      hintText: 'Search titles, thoughts, words...',
                      hintStyle: _outfit(14, color: Colors.white.withValues(alpha: 0.45)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      GestureDetector(
                        key: ValueKey('notes-filter-$f'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filter = f);
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: _filter == f ? Colors.white : Colors.white.withValues(alpha: 0.10),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                          ),
                          child: Text(
                            f,
                            style: _outfit(
                              13.5,
                              weight: FontWeight.w500,
                              color: _filter == f ? _kObsidian : Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQuickVoiceSheet() {
    final ctrl = TextEditingController();
    var pickedTag = 'Ananda';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 32,
          blur: 24,
          tint: const Color(0xD90B140E),
          borderColor: const Color(0x38FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: StatefulBuilder(
            builder: (ctx, setSheet) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kSageAccent.withValues(alpha: 0.32),
                        border: Border.all(color: _kSageAccent.withValues(alpha: 0.7)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.mic_none_rounded, size: 20, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Quick Reflection', style: _outfit(17, weight: FontWeight.w500)),
                          Text(
                            'Capture a thought right after practice',
                            style: _outfit(12.5, color: Colors.white.withValues(alpha: 0.62)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: TextField(
                    key: const ValueKey('notes-voice-input'),
                    controller: ctrl,
                    maxLines: 3,
                    autofocus: true,
                    style: _outfit(15, height: 1.4),
                    decoration: InputDecoration(
                      hintText: 'Write or dictate your reflection...',
                      hintStyle: _outfit(14.5, color: Colors.white.withValues(alpha: 0.42)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _kNowssbWordTags.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final w = _kNowssbWordTags[i];
                      final active = w == pickedTag;
                      return GestureDetector(
                        onTap: () => setSheet(() => pickedTag = w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: active ? Colors.white : Colors.white.withValues(alpha: 0.10),
                          ),
                          child: Text(
                            w,
                            style: _outfit(
                              12.5,
                              weight: FontWeight.w500,
                              color: active ? _kObsidian : Colors.white,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  key: const ValueKey('notes-voice-save'),
                  onTap: () async {
                    final txt = ctrl.text.trim();
                    if (txt.isEmpty) return;
                    final firstLine = txt.split('\n').first.trim();
                    await NotesStore.instance.addNote(
                      title: firstLine.length > 32 ? '${firstLine.substring(0, 32)}...' : firstLine,
                      body: txt,
                      kind: NoteKind.reflection,
                      mood: NoteMood.forest,
                      wordTag: pickedTag,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Save Reflection',
                      style: _outfit(15, weight: FontWeight.w600, color: _kObsidian),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (dayStr, monthStr) = formatNotesHeaderDate(widget.now);
    return Scaffold(
      key: const ValueKey('ultra-notes-page'),
      backgroundColor: _kObsidian,
      body: ListenableBuilder(
        listenable: NotesStore.instance,
        builder: (context, _) {
          final visible = NotesStore.instance.filtered(filter: _filter, query: _search);
          final planNote = !_listMode && visible.isNotEmpty
              ? (visible.where((n) => n.kind == NoteKind.plan || n.checklist.isNotEmpty).firstOrNull ??
                  visible.first)
              : null;
          final imageNote = !_listMode && visible.length > 1
              ? visible.where((n) => n.id != planNote?.id && (n.kind == NoteKind.image || n.images.isNotEmpty)).firstOrNull
              : null;
          final lectureNote = !_listMode && visible.length > 2
              ? visible
                  .where((n) => n.id != planNote?.id && n.id != imageNote?.id)
                  .firstOrNull
              : null;
          final bentoIds = {
            if (planNote != null) planNote.id,
            if (imageNote != null) imageNote.id,
            if (lectureNote != null) lectureNote.id,
          };
          final rest = visible.where((n) => !bentoIds.contains(n.id)).toList();

          return Stack(
            children: [
              // Atmospheric gradient background matching Phone 1 dot-for-dot
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.24, 0.56, 0.78, 1.0],
                      colors: [
                        Color(0xFF3E6170),
                        Color(0xFF537682),
                        Color(0xFF4F7356),
                        Color(0xFF5E8444),
                        Color(0xFF0A1408),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 112),
                  children: [
                    // Top bar: Back + "All N" filter pill on left, 4-dot grid button on right
                    Row(
                      children: [
                        if (Navigator.of(context).canPop()) ...[
                          _GlassCircleButton(
                            key: const ValueKey('notes-back'),
                            icon: Icons.chevron_left_rounded,
                            size: 42,
                            iconSize: 22,
                            tooltip: 'Back',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 8),
                        ],
                        GestureDetector(
                          key: const ValueKey('notes-filter-pill'),
                          onTap: _openFilterSheet,
                          child: _GlassBox(
                            radius: 999,
                            blur: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_filter, style: _outfit(15, weight: FontWeight.w500)),
                                const SizedBox(width: 8),
                                Text(
                                  '${visible.length}',
                                  style: _outfit(14, color: Colors.white.withValues(alpha: 0.58)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _GlassCircleButton(
                          key: const ValueKey('notes-layout-toggle'),
                          icon: _listMode ? Icons.grid_view_rounded : Icons.apps_rounded,
                          size: 44,
                          iconSize: 20,
                          tooltip: _listMode ? 'Bento grid' : 'List view',
                          onTap: () => setState(() => _listMode = !_listMode),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Giant centered "My Notes" editorial header + right-aligned date
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'My Notes',
                          style: _outfit(
                            52,
                            weight: FontWeight.w300,
                            color: Colors.white.withValues(alpha: 0.86),
                            height: 1.05,
                            spacing: -0.8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$dayStr ',
                                style: _outfit(13, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.82)),
                              ),
                              TextSpan(
                                text: monthStr,
                                style: _outfit(13, weight: FontWeight.w300, color: Colors.white.withValues(alpha: 0.65)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_search.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _GlassBox(
                            radius: 999,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Search: "$_search"', style: _outfit(12.5)),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => setState(() => _search = ''),
                                  child: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Empty state
                    if (visible.isEmpty)
                      _GlassBox(
                        radius: 28,
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Icon(Icons.note_alt_outlined, size: 36, color: Colors.white.withValues(alpha: 0.7)),
                            const SizedBox(height: 10),
                            Text('No notes here yet', style: _outfit(18, weight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              'Record a quick thought below or tap + to write.',
                              textAlign: TextAlign.center,
                              style: _outfit(13.5, color: Colors.white.withValues(alpha: 0.72)),
                            ),
                          ],
                        ),
                      )
                    else if (!_listMode && planNote != null) ...[
                      // Signature 2-Column Bento Grid from Phone 1
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 11,
                              child: _BentoPlanCard(
                                note: planNote,
                                onTap: () => _openDetail(planNote),
                                onToggleFavorite: () => NotesStore.instance.toggleFavorite(planNote.id),
                                onToggleItem: (itemId) =>
                                    NotesStore.instance.toggleChecklistItem(planNote.id, itemId),
                              ),
                            ),
                            if (imageNote != null || lectureNote != null) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 10,
                                child: Column(
                                  children: [
                                    if (imageNote != null)
                                      Expanded(
                                        child: _BentoImageCard(
                                          note: imageNote,
                                          onTap: () => _openDetail(imageNote),
                                          onToggleFavorite: () =>
                                              NotesStore.instance.toggleFavorite(imageNote.id),
                                        ),
                                      ),
                                    if (imageNote != null && lectureNote != null)
                                      const SizedBox(height: 12),
                                    if (lectureNote != null)
                                      Expanded(
                                        child: _BentoFolderCard(
                                          note: lectureNote,
                                          onTap: () => _openDetail(lectureNote),
                                          onToggleFavorite: () =>
                                              NotesStore.instance.toggleFavorite(lectureNote.id),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    // Crisp pure-white quick-capture pill bar
                    _QuickCaptureBar(
                      controller: _quickCtrl,
                      onSubmit: _submitQuick,
                    ),

                    // Remaining notes (including the sky-blue atmospheric card at bottom)
                    if (rest.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      for (var i = 0; i < rest.length; i++) ...[
                        _WideAtmosphericNoteCard(
                          note: rest[i],
                          onTap: () => _openDetail(rest[i]),
                          onToggleFavorite: () => NotesStore.instance.toggleFavorite(rest[i].id),
                        ),
                        if (i != rest.length - 1) const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),

              // Floating bottom action pair: white "+" circle + frosted mic circle
              Positioned(
                left: 0,
                right: 0,
                bottom: math.max(20, MediaQuery.of(context).padding.bottom + 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _GlassCircleButton(
                      key: const ValueKey('notes-fab-add'),
                      icon: Icons.add_rounded,
                      size: 56,
                      iconSize: 26,
                      filledWhite: true,
                      tooltip: 'New note',
                      onTap: _openCreateEditor,
                    ),
                    const SizedBox(width: 12),
                    _GlassCircleButton(
                      key: const ValueKey('notes-fab-mic'),
                      icon: Icons.mic_none_rounded,
                      size: 56,
                      iconSize: 24,
                      tooltip: 'Quick reflection',
                      onTap: _openQuickVoiceSheet,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Note Detail / Canvas Page (Phone 2 — Dot-for-Dot) ───────────────────────

class UltraNoteDetailPage extends StatefulWidget {
  const UltraNoteDetailPage({super.key, required this.noteId});
  final String noteId;

  @override
  State<UltraNoteDetailPage> createState() => _UltraNoteDetailPageState();
}

class _UltraNoteDetailPageState extends State<UltraNoteDetailPage> {
  Future<void> _openEditor(NowssbNote note) async {
    await Navigator.of(context).push<NowssbNote>(
      MaterialPageRoute<NowssbNote>(builder: (_) => UltraNoteEditorPage(existing: note)),
    );
  }

  Future<void> _addChecklistDialog(NowssbNote note) async {
    final ctrl = TextEditingController();
    final text = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 28,
          blur: 24,
          tint: const Color(0xE00B140E),
          borderColor: const Color(0x38FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add Checklist Step', style: _outfit(17, weight: FontWeight.w500)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: TextField(
                  key: const ValueKey('notes-checklist-input'),
                  controller: ctrl,
                  autofocus: true,
                  style: _outfit(15),
                  onSubmitted: (v) => Navigator.of(ctx).pop(v),
                  decoration: InputDecoration(
                    hintText: 'e.g. 10 min morning breath',
                    hintStyle: _outfit(14, color: Colors.white.withValues(alpha: 0.45)),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                key: const ValueKey('notes-checklist-confirm'),
                onTap: () => Navigator.of(ctx).pop(ctrl.text),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text('Add Step', style: _outfit(14.5, weight: FontWeight.w600, color: _kObsidian)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (text != null && text.trim().isNotEmpty) {
      await NotesStore.instance.addChecklistItem(note.id, text);
    }
  }

  Future<void> _pickImageSheet(NowssbNote note) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GlassBox(
        radius: 30,
        blur: 24,
        tint: const Color(0xE60B140E),
        borderColor: const Color(0x38FFFFFF),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Add Image to Note', style: _outfit(17, weight: FontWeight.w500)),
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kNotesCuratedImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final path = kNotesCuratedImages[i];
                  return GestureDetector(
                    key: ValueKey('notes-curated-img-$i'),
                    onTap: () async {
                      await NotesStore.instance.addImageToNote(note.id, path);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: _NotePhoto(path),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                  if (picked != null) {
                    await NotesStore.instance.addImageToNote(note.id, picked.path);
                  }
                } catch (_) {
                  // Gallery unavailable in headless/test environments.
                }
              },
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_library_outlined, size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                    Text('Choose from Photo Library', style: _outfit(14, weight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareNote(NowssbNote note) async {
    final buf = StringBuffer()..writeln(note.title);
    if (note.body.isNotEmpty) buf.writeln('\n${note.body}');
    if (note.checklist.isNotEmpty) {
      buf.writeln();
      for (final c in note.checklist) {
        buf.writeln('${c.done ? "[x]" : "[ ]"} ${c.text}');
      }
    }
    final text = buf.toString().trim();
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Note copied to clipboard', style: _outfit(13.5)),
          backgroundColor: const Color(0xFF1A2E1A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteNote(NowssbNote note) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await NotesStore.instance.deleteNote(note.id);
    if (mounted) nav.pop();
    if (removed != null) {
      final (deletedNote, idx) = removed;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Deleted "${deletedNote.title}"', style: _outfit(13.5)),
          backgroundColor: const Color(0xFF1A2E1A),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () => NotesStore.instance.restoreNote(deletedNote, idx),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: NotesStore.instance,
      builder: (context, _) {
        final note = NotesStore.instance.byId(widget.noteId);
        if (note == null) {
          return Scaffold(
            backgroundColor: _kObsidian,
            body: Center(
              child: Text('Note removed', style: _outfit(16, color: Colors.white70)),
            ),
          );
        }
        final leftImg = note.images.isNotEmpty ? note.images.first : kNotesCuratedImages[3];
        final rightImg = note.images.length > 1
            ? note.images.last
            : kNotesCuratedImages[2];

        return Scaffold(
          key: const ValueKey('ultra-note-detail-page'),
          backgroundColor: _kObsidian,
          body: Stack(
            children: [
              // Mood-shifting top luminous glow -> deep obsidian bottom (Phone 2)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 0.56, 1.0],
                      colors: [
                        note.mood.mid,
                        Color.lerp(note.mood.mid, _kObsidian, 0.55)!,
                        Color.lerp(note.mood.bottom, _kObsidian, 0.8)!,
                        _kObsidian,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    // Top bar: Back circle + right glass action pill (mood, favorite, share, delete)
                    Row(
                      children: [
                        _GlassCircleButton(
                          key: const ValueKey('detail-back'),
                          icon: Icons.chevron_left_rounded,
                          size: 44,
                          iconSize: 22,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        _GlassBox(
                          radius: 999,
                          blur: 18,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Mood gradient shifter orb
                              GestureDetector(
                                key: const ValueKey('detail-mood-shift'),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  NotesStore.instance.updateNote(note.copyWith(mood: note.mood.next));
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [note.mood.top, note.mood.mid],
                                    ),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.4),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                key: const ValueKey('detail-favorite'),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  NotesStore.instance.toggleFavorite(note.id);
                                },
                                child: SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(
                                    note.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    size: 19,
                                    color: note.favorite ? const Color(0xFFFF6B81) : Colors.white,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                key: const ValueKey('detail-share'),
                                onTap: () => _shareNote(note),
                                child: const SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(Icons.ios_share_rounded, size: 18, color: Colors.white),
                                ),
                              ),
                              GestureDetector(
                                key: const ValueKey('detail-delete'),
                                onTap: () => _deleteNote(note),
                                child: SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Big editorial note title
                    GestureDetector(
                      onTap: () => _openEditor(note),
                      child: Text(
                        note.title,
                        style: _outfit(
                          38,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.90),
                          height: 1.08,
                          spacing: -0.6,
                        ),
                      ),
                    ),
                    if (note.wordTag.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              'Word: ${note.wordTag} · ${note.mood.label}',
                              style: _outfit(12, color: Colors.white.withValues(alpha: 0.82)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Body text in user's chosen fontSize / fontWeight / textAlign
                    if (note.body.isNotEmpty)
                      GestureDetector(
                        onTap: () => _openEditor(note),
                        child: Text(
                          note.body,
                          textAlign: note.textAlign,
                          style: _outfit(
                            note.fontSize,
                            weight: note.fontWeight,
                            color: Colors.white.withValues(alpha: 0.92),
                            height: 1.48,
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),

                    // "| Tap here to continue..." prompt -> Focused Editor (Phone 3)
                    GestureDetector(
                      key: const ValueKey('detail-tap-continue'),
                      onTap: () => _openEditor(note),
                      child: Row(
                        children: [
                          Container(
                            width: 2,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Tap here to continue...',
                            style: _outfit(15, color: Colors.white.withValues(alpha: 0.45)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Floating glass toolbar pill (+, camera, edit pencil) — Phone 2
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _GlassBox(
                        radius: 999,
                        blur: 18,
                        tint: const Color(0x18FFFFFF),
                        borderColor: const Color(0x28FFFFFF),
                        padding: const EdgeInsets.all(5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _GlassCircleButton(
                              key: const ValueKey('detail-add-step'),
                              icon: Icons.add_rounded,
                              size: 40,
                              iconSize: 21,
                              filledWhite: true,
                              tooltip: 'Add checklist step',
                              onTap: () => _addChecklistDialog(note),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              key: const ValueKey('detail-add-image'),
                              onTap: () => _pickImageSheet(note),
                              child: const SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(Icons.camera_alt_outlined, size: 20, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              key: const ValueKey('detail-edit-pencil'),
                              onTap: () => _openEditor(note),
                              child: const SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(Icons.edit_outlined, size: 20, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Signature 3-card atmospheric media strip from Phone 2
                    SizedBox(
                      height: 182,
                      child: Row(
                        children: [
                          // Left frosted atmospheric image card
                          Expanded(
                            flex: 10,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: SizedBox.expand(child: _NotePhoto(leftImg)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Middle "+ Add Image" frosted glass card
                          Expanded(
                            flex: 9,
                            child: GestureDetector(
                              key: const ValueKey('detail-add-image-card'),
                              onTap: () => _pickImageSheet(note),
                              child: _GlassBox(
                                radius: 26,
                                blur: 16,
                                tint: const Color(0x1EFFFFFF),
                                borderColor: const Color(0x30FFFFFF),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_rounded, size: 22, color: Colors.white.withValues(alpha: 0.78)),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Add Image',
                                        textAlign: TextAlign.center,
                                        style: _outfit(12.5, color: Colors.white.withValues(alpha: 0.75)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Right angled luminous prism card with ambient glow
                          Expanded(
                            flex: 12,
                            child: Transform.rotate(
                              angle: 0.055,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(26),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kSkyAccent.withValues(alpha: 0.30),
                                      blurRadius: 22,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(26),
                                  child: SizedBox.expand(child: _NotePhoto(rightImg)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Practice Steps / Checklist section
                    if (note.checklist.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      Text(
                        'Practice Steps',
                        style: _outfit(20, weight: FontWeight.w400, color: Colors.white.withValues(alpha: 0.78)),
                      ),
                      const SizedBox(height: 12),
                      for (final item in note.checklist) ...[
                        Row(
                          children: [
                            Expanded(
                              child: _ChecklistGlassPill(
                                item: item,
                                onToggle: () => NotesStore.instance.toggleChecklistItem(note.id, item.id),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => NotesStore.instance.removeChecklistItem(note.id, item.id),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(Icons.close_rounded, size: 16, color: Colors.white.withValues(alpha: 0.45)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Focused Text Editor Page (Phone 3 — Dot-for-Dot) ────────────────────────

class UltraNoteEditorPage extends StatefulWidget {
  const UltraNoteEditorPage({super.key, this.existing});
  final NowssbNote? existing;

  @override
  State<UltraNoteEditorPage> createState() => _UltraNoteEditorPageState();
}

class _UltraNoteEditorPageState extends State<UltraNoteEditorPage> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late NoteMood _mood;
  late NoteKind _kind;
  late double _fontSize;
  late int _alignIdx;
  late int _weightIdx;
  late String _wordTag;

  static const _fontSizes = [14.0, 16.0, 18.0, 20.0];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _bodyCtrl = TextEditingController(text: e?.body ?? '');
    _mood = e?.mood ?? NoteMood.forest;
    _kind = e?.kind ?? NoteKind.reflection;
    _fontSize = e?.fontSize ?? 16;
    _alignIdx = e?.textAlignIndex ?? 0;
    _weightIdx = e?.fontWeightIndex ?? 0;
    _wordTag = e?.wordTag ?? '';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  TextAlign get _textAlign => switch (_alignIdx) {
        1 => TextAlign.center,
        2 => TextAlign.right,
        _ => TextAlign.left,
      };

  FontWeight get _fontWeight => switch (_weightIdx) {
        1 => FontWeight.w500,
        2 => FontWeight.w700,
        _ => FontWeight.w400,
      };

  Future<void> _save() async {
    HapticFeedback.selectionClick();
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.isEmpty && body.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        title: title.isEmpty ? 'Untitled Note' : title,
        body: body,
        mood: _mood,
        kind: _kind,
        wordTag: _wordTag,
        fontSize: _fontSize,
        textAlignIndex: _alignIdx,
        fontWeightIndex: _weightIdx,
      );
      await NotesStore.instance.updateNote(updated);
      if (mounted) Navigator.of(context).pop(updated);
    } else {
      final created = await NotesStore.instance.addNote(
        title: title.isEmpty ? 'Untitled Note' : title,
        body: body,
        mood: _mood,
        kind: _kind,
        wordTag: _wordTag,
        fontSize: _fontSize,
        textAlignIndex: _alignIdx,
        fontWeightIndex: _weightIdx,
      );
      if (mounted) Navigator.of(context).pop(created);
    }
  }

  void _cycleFontSize() {
    final idx = _fontSizes.indexOf(_fontSize);
    setState(() => _fontSize = _fontSizes[(idx + 1) % _fontSizes.length]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-note-editor-page'),
      backgroundColor: _kObsidian,
      body: Stack(
        children: [
          // Deep obsidian with subtle atmospheric glow behind text (Phone 3)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, 0.15),
                  radius: 1.05,
                  colors: [
                    _mood.top.withValues(alpha: 0.34),
                    _kObsidian,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top bar: Back circle + frosted "Save" pill
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                  child: Row(
                    children: [
                      _GlassCircleButton(
                        key: const ValueKey('editor-back'),
                        icon: Icons.chevron_left_rounded,
                        size: 44,
                        iconSize: 22,
                        tooltip: 'Cancel',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: const ValueKey('editor-save'),
                        onTap: _save,
                        child: _GlassBox(
                          radius: 999,
                          blur: 18,
                          tint: const Color(0x34FFFFFF),
                          borderColor: const Color(0x48FFFFFF),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
                          child: Text('Save', style: _outfit(15, weight: FontWeight.w500)),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable focused editor area
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    children: [
                      TextField(
                        key: const ValueKey('editor-title-input'),
                        controller: _titleCtrl,
                        style: _outfit(
                          32,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.92),
                          height: 1.12,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Note title...',
                          hintStyle: _outfit(32, weight: FontWeight.w300, color: Colors.white.withValues(alpha: 0.30)),
                          border: InputBorder.none,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Toolbar pill (+, checklist bullet, mood gradient)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _GlassBox(
                          radius: 999,
                          blur: 18,
                          tint: const Color(0x1EFFFFFF),
                          borderColor: const Color(0x30FFFFFF),
                          padding: const EdgeInsets.all(5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _GlassCircleButton(
                                icon: Icons.add_rounded,
                                size: 40,
                                iconSize: 20,
                                filledWhite: true,
                                tooltip: 'Insert bullet',
                                onTap: () {
                                  final cur = _bodyCtrl.text;
                                  final prefix = cur.isEmpty || cur.endsWith('\n') ? '• ' : '\n• ';
                                  _bodyCtrl.text = '$cur$prefix';
                                  _bodyCtrl.selection = TextSelection.collapsed(offset: _bodyCtrl.text.length);
                                },
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => setState(() => _kind =
                                    _kind == NoteKind.plan ? NoteKind.reflection : NoteKind.plan),
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.checklist_rounded,
                                    size: 20,
                                    color: _kind == NoteKind.plan ? _kSageAccent : Colors.white,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _mood = _mood.next),
                                child: const SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(Icons.auto_awesome_outlined, size: 19, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Highlighted active body field (matching Phone 3's frosted focus frame)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        child: TextField(
                          key: const ValueKey('editor-body-input'),
                          controller: _bodyCtrl,
                          maxLines: null,
                          minLines: 5,
                          textAlign: _textAlign,
                          style: _outfit(_fontSize, weight: _fontWeight, height: 1.48),
                          decoration: InputDecoration(
                            hintText: 'Tap here to continue...',
                            hintStyle: _outfit(_fontSize, color: Colors.white.withValues(alpha: 0.40)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Optional NowssB word tag selector
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _kNowssbWordTags.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final w = _kNowssbWordTags[i];
                            final active = _wordTag == w;
                            return GestureDetector(
                              onTap: () => setState(() => _wordTag = active ? '' : w),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: active ? Colors.white : Colors.white.withValues(alpha: 0.09),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                                ),
                                child: Text(
                                  w,
                                  style: _outfit(
                                    12.5,
                                    weight: FontWeight.w500,
                                    color: active ? _kObsidian : Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom dark frosted formatting bar matching Phone 3's exact controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                  child: _GlassBox(
                    radius: 24,
                    blur: 20,
                    tint: const Color(0xCC121914),
                    borderColor: const Color(0x28FFFFFF),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    child: Row(
                      children: [
                        // Aa weight pill
                        Expanded(
                          child: GestureDetector(
                            key: const ValueKey('editor-fmt-weight'),
                            onTap: () => setState(() => _weightIdx = (_weightIdx + 1) % 3),
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: 0.09),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              alignment: Alignment.center,
                              child: Text('Aa', style: _outfit(14, weight: _fontWeight)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Mood dot pill
                        Expanded(
                          child: GestureDetector(
                            key: const ValueKey('editor-fmt-mood'),
                            onTap: () => setState(() => _mood = _mood.next),
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: 0.09),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _mood.mid,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Alignment pill
                        Expanded(
                          child: GestureDetector(
                            key: const ValueKey('editor-fmt-align'),
                            onTap: () => setState(() => _alignIdx = (_alignIdx + 1) % 3),
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: 0.09),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                switch (_alignIdx) {
                                  1 => Icons.format_align_center_rounded,
                                  2 => Icons.format_align_right_rounded,
                                  _ => Icons.format_align_left_rounded,
                                },
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Font size stepper pill (14 / 16 / 18 / 20)
                        Expanded(
                          child: GestureDetector(
                            key: const ValueKey('editor-fmt-size'),
                            onTap: _cycleFontSize,
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: 0.09),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${_fontSize.toInt()}',
                                style: _outfit(14, weight: FontWeight.w500),
                              ),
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
        ],
      ),
    );
  }
}
