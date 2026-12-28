/// Profile Avatar page, rebuilt in the light NowssB Home look:
/// a soft #F7F6F2 canvas, white iOS-style Liquid Glass (frosted BackdropFilter,
/// luminous top rim, soft elevation), a live preview of the chosen avatar,
/// segmented tabs for the 3D figurines and the user's own photo, and a
/// floating glass dock.
///
/// Choosing a figurine copies it into app documents and stores that file as
/// the profile photo, so every screen that reads the saved photo file shows
/// the same figurine. With no photo chosen, the default is the first figurine.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/firebase.dart';
import '../../data/profile_photo.dart';
import '../../data/settings.dart';
import '../../widgets/nowssb_icon.dart';

const _kUploadUrl = 'https://nowssb.com/api/account/upload-url';

/// Which bundled figurine is the saved profile photo, if any.
const kAvatarChoiceKey = 'nwsb_avatar_choice';

class NowssbFigurine {
  const NowssbFigurine(this.id, this.label, this.asset, this.accent);
  final String id;
  final String label;
  final String asset;
  final Color accent;
}

const kNowssbFigurines = <NowssbFigurine>[
  NowssbFigurine('headphones', 'Headphones', 'assets/avatars/figurine_headphones.webp', Color(0xFFD9CBBA)),
  NowssbFigurine('glasses', 'Glasses', 'assets/avatars/figurine_glasses.webp', Color(0xFFE7B7C8)),
  NowssbFigurine('cap', 'Cap', 'assets/avatars/figurine_cap.webp', Color(0xFF9EC8EA)),
  NowssbFigurine('curls', 'Curls', 'assets/avatars/figurine_curls.webp', Color(0xFFE8B48A)),
  NowssbFigurine('beanie', 'Beanie', 'assets/avatars/figurine_beanie.webp', Color(0xFFD08A62)),
  NowssbFigurine('bun', 'Bun', 'assets/avatars/figurine_bun.webp', Color(0xFFC9B6E4)),
  NowssbFigurine('silver', 'Silver', 'assets/avatars/figurine_silver.webp', Color(0xFFB7BCC6)),
  NowssbFigurine('braids', 'Braids', 'assets/avatars/figurine_braids.webp', Color(0xFF8FBFB0)),
];

const _canvas = Color(0xFFF7F6F2);
const _ink = Color(0xFF1A1A1A);
const _muted = Color(0xFF6E6A64);
const _faint = Color(0xFF9A958C);

TextStyle _type(double size, {Color color = _ink, FontWeight weight = FontWeight.w500, double spacing = -0.3}) =>
    TextStyle(fontFamily: 'Outfit', fontSize: size, color: color, fontWeight: weight, letterSpacing: spacing, height: 1.15);

/// Opens the Profile Avatar page. Completes when the page closes.
Future<void> openProfileAvatarPage(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(builder: (_) => const ProfileAvatarPage()),
  );
}

class ProfileAvatarPage extends StatefulWidget {
  const ProfileAvatarPage({super.key});

  @override
  State<ProfileAvatarPage> createState() => _ProfileAvatarPageState();
}

class _ProfileAvatarPageState extends State<ProfileAvatarPage> {
  bool _busy = false;
  String? _note;
  int _tab = 0;
  String? _choice;
  String _name = '';

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.refresh();
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    final prefs = await SharedPreferences.getInstance();
    final choice = prefs.getString(kAvatarChoiceKey);
    final saved = prefs.getString('nowssb_name')?.trim() ?? '';
    final live = nowssbDisplayName.value.trim();
    if (!mounted) return;
    setState(() {
      _choice = (choice != null && choice.isNotEmpty) ? choice : null;
      _name = saved.isNotEmpty ? saved : live;
      if (_choice == null && ProfilePhoto.instance.hasChosenPhoto) _tab = 1;
    });
  }

  Future<void> _pickPhone(ImageSource source) async {
    if (_busy) return;
    AppHaptics.selection();
    final camera = source == ImageSource.camera;
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: source, imageQuality: 90, maxWidth: 1600, maxHeight: 1600);
    } catch (_) {
      if (mounted) {
        setState(() => _note = camera ? 'Could not open your camera.' : 'Could not open your photos.');
      }
      return;
    }
    if (picked == null || !mounted) return;
    final path = picked.path;
    setState(() {
      _busy = true;
      _note = null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kProfilePhotoPathKey, path);
    await prefs.remove(kAvatarChoiceKey);
    await ProfilePhoto.instance.setLocalFile(path, writePrefs: false);
    final user = _signedIn();
    var note = 'Profile photo set';
    if (user != null) {
      try {
        final publicUrl = await _upload(user, File(path));
        await prefs.setString(kProfilePhotoUrlKey, publicUrl);
        ProfilePhoto.instance.bind(path: path, url: publicUrl);
        await _writeToAccount(user, publicUrl);
      } catch (e) {
        debugPrint('NowssB profile photo upload: ' + e.toString());
        note = 'Saved on this phone. It will save to your account when you are online.';
      }
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _note = note;
        _choice = null;
        _tab = 1;
      });
    }
  }

  Future<void> _useFigurine(NowssbFigurine figurine) async {
    if (_busy) return;
    AppHaptics.selection();
    setState(() {
      _busy = true;
      _note = null;
      _choice = figurine.id;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kProfilePhotoPathKey, figurine.asset);
      await prefs.remove(kProfilePhotoUrlKey);
      await prefs.setString(kAvatarChoiceKey, figurine.id);
      ProfilePhoto.instance.bind(path: figurine.asset, url: null);
      if (mounted) {
        setState(() {
          _busy = false;
          _note = figurine.label + ' avatar saved';
          _choice = figurine.id;
        });
      }
    } catch (e) {
      debugPrint('NowssB figurine avatar: ' + e.toString());
      if (mounted) {
        setState(() {
          _busy = false;
          _note = 'Could not save that avatar.';
        });
      }
    }
  }

  void _done() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  String? _activeFigurineId() {
    if (_choice != null) return _choice;
    final path = ProfilePhoto.instance.filePath;
    if (path != null) {
      for (final f in kNowssbFigurines) {
        if (path.endsWith('nowssb_avatar_' + f.id + '.webp') || path == f.asset) return f.id;
      }
    }
    if (!ProfilePhoto.instance.hasChosenPhoto) return kNowssbFigurines.first.id;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      key: const Key('profile-avatar-page'),
      backgroundColor: _canvas,
      body: Stack(
        children: [
          const Positioned.fill(child: _CanvasGlow()),
          ListenableBuilder(
            listenable: ProfilePhoto.instance,
            builder: (context, _) {
              final activeId = _activeFigurineId();
              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(18, pad.top + 10, 18, 150),
                      children: [
                        _Header(onBack: _done, onDone: _done),
                        const SizedBox(height: 10),
                        _PreviewHero(
                          activeId: activeId,
                          name: _name,
                          choiceIsPhoto: activeId == null,
                        ),
                        const SizedBox(height: 12),
                        _SegmentedTabs(
                          index: _tab,
                          onChanged: (i) {
                            AppHaptics.selection();
                            setState(() => _tab = i);
                          },
                        ),
                        const SizedBox(height: 14),
                        if (_tab == 0)
                          _FigurineGrid(
                            activeId: activeId,
                            onPick: _useFigurine,
                            onAdd: () => _pickPhone(ImageSource.gallery),
                          )
                        else
                          _PhotoChoices(
                            onGallery: () => _pickPhone(ImageSource.gallery),
                            onCamera: () => _pickPhone(ImageSource.camera),
                          ),
                        if (_note != null) ...[
                          const SizedBox(height: 12),
                          Text(_note!, key: const Key('avatar-note'), textAlign: TextAlign.center, style: _type(13, color: _muted, weight: FontWeight.w400)),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: pad.bottom + 14,
            child: _Dock(
              busy: _busy,
              onSave: _done,
              onGallery: () => _pickPhone(ImageSource.gallery),
              onCamera: () => _pickPhone(ImageSource.camera),
            ),
          ),
        ],
      ),
    );
  }
}

class _CanvasGlow extends StatelessWidget {
  const _CanvasGlow();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFF7F6F2), Color(0xFFF3F1EB)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -80, right: -40, child: _Blob(color: Color(0x66FFFFFF), size: 260)),
          Positioned(top: 180, left: -90, child: _Blob(color: Color(0x33E7D7C4), size: 240)),
          Positioned(bottom: 40, right: -70, child: _Blob(color: Color(0x28D5DDE8), size: 280)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

/// Frosted white Liquid Glass: blur, milky fill, bright top rim, soft shadow.
class _LiquidGlass extends StatelessWidget {
  const _LiquidGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.circle = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(circle ? 999 : radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 10)),
          BoxShadow(color: Color(0x66FFFFFF), blurRadius: 8, offset: Offset(0, -1)),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xF2FFFFFF), Color(0xB8FFFFFF), Color(0xD9FFFFFF)],
              ),
              border: Border.all(color: const Color(0xF2FFFFFF), width: 1.2),
            ),
            child: CustomPaint(
              foregroundPainter: _SpecularRim(radius: circle ? 999 : radius),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularRim extends CustomPainter {
  const _SpecularRim({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.8), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
        stops: [0, 0.45, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRim oldDelegate) => oldDelegate.radius != radius;
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onDone});
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _GlassIconButton(
          key: const Key('avatar-back'),
          icon: Icons.arrow_back_rounded,
          label: 'Back',
          onTap: onBack,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Profile avatar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _type(22, weight: FontWeight.w600),
          ),
        ),
        GestureDetector(
          key: const Key('avatar-done-pill'),
          behavior: HitTestBehavior.opaque,
          onTap: onDone,
          child: _LiquidGlass(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text('Done', style: _type(15, weight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _LiquidGlass(
          circle: true,
          child: SizedBox(
            width: 44,
            height: 44,
            child: IconlyIcon(icon, size: 22, color: _ink),
          ),
        ),
      ),
    );
  }
}

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({required this.activeId, required this.name, required this.choiceIsPhoto});
  final String? activeId;
  final String name;
  final bool choiceIsPhoto;

  @override
  Widget build(BuildContext context) {
    final figurine = kNowssbFigurines.cast<NowssbFigurine?>().firstWhere(
          (f) => f!.id == activeId,
          orElse: () => null,
        );
    final label = figurine?.label ?? (choiceIsPhoto ? 'Your photo' : 'Avatar');
    final display = name.trim().isEmpty ? 'Your profile' : name.trim();
    return _LiquidGlass(
      key: const Key('avatar-preview-card'),
      radius: 32,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Preview', style: _type(20, weight: FontWeight.w600))),
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(14, color: _muted, weight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: 118,
            height: 118,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFFFFF), Color(0xFFE9E6DF)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x1A000000), blurRadius: 22, offset: Offset(0, 10)),
                BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 10, offset: Offset(-2, -3)),
              ],
              border: Border.all(color: Colors.white, width: 1.4),
            ),
            child: ClipOval(
              child: _CurrentAvatarImage(assetOverride: figurine?.asset),
            ),
          ),
          const SizedBox(height: 10),
          _LiquidGlass(
            key: const Key('avatar-profile-chip'),
            radius: 22,
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            child: Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: _CurrentAvatarImage(assetOverride: figurine?.asset),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('On your profile', maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(12, color: _faint, weight: FontWeight.w500)),
                      Text(display, maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(16, weight: FontWeight.w600)),
                    ],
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

class _CurrentAvatarImage extends StatelessWidget {
  const _CurrentAvatarImage({this.assetOverride});
  final String? assetOverride;

  @override
  Widget build(BuildContext context) {
    if (assetOverride != null) {
      return Image.asset(assetOverride!, fit: BoxFit.cover, alignment: Alignment.topCenter);
    }
    final path = ProfilePhoto.instance.filePath;
    if (path != null && path.startsWith('assets/')) {
      return Image.asset(path, fit: BoxFit.cover);
    }
    if (path != null && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.cover);
    }
    final url = ProfilePhoto.instance.networkUrl;
    if (url != null) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover),
        placeholder: (_, __) => Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover),
      );
    }
    return Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover);
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      key: const Key('avatar-tabs'),
      radius: 24,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(child: _TabPill(key: const Key('avatar-tab-figurines'), label: '3D Avatars', selected: index == 0, onTap: () => onChanged(0))),
          Expanded(child: _TabPill(key: const Key('avatar-tab-photo'), label: 'Your Photo', selected: index == 1, onTap: () => onChanged(1))),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _ink : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 4))]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _type(14, color: selected ? Colors.white : _ink, weight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _FigurineGrid extends StatelessWidget {
  const _FigurineGrid({required this.activeId, required this.onPick, required this.onAdd});
  final String? activeId;
  final ValueChanged<NowssbFigurine> onPick;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      key: const Key('avatar-files-card'),
      radius: 30,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('Choose a figurine', style: _type(18, weight: FontWeight.w600)),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth < 340 ? 3 : 4;
              const gap = 10.0;
              final tile = (c.maxWidth - gap * (cols - 1)) / cols;
              final items = <Widget>[
                for (final f in kNowssbFigurines)
                  _FigurineTile(
                    figurine: f,
                    size: tile,
                    selected: f.id == activeId,
                    onTap: () => onPick(f),
                  ),
                _AddTile(size: tile, onTap: onAdd),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: items,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FigurineTile extends StatelessWidget {
  const _FigurineTile({required this.figurine, required this.size, required this.selected, required this.onTap});
  final NowssbFigurine figurine;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      label: figurine.label,
      child: GestureDetector(
        key: Key('avatar-figurine-' + figurine.id),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: size,
          height: size,
          padding: EdgeInsets.all(selected ? 3 : 2),
          decoration: BoxDecoration(
            borderRadius: radius,
            color: Colors.white.withValues(alpha: 0.72),
            border: Border.all(
              color: selected ? _ink : figurine.accent.withValues(alpha: 0.85),
              width: selected ? 2.2 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: selected ? const Color(0x33000000) : const Color(0x14000000),
                blurRadius: selected ? 14 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.asset(figurine.asset, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.size, required this.onTap});
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add from gallery',
      child: GestureDetector(
        key: const Key('avatar-tile-add'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0x66FFFFFF),
            border: Border.all(color: const Color(0xCCFFFFFF), width: 1.4),
          ),
          child: const Center(child: IconlyIcon(Icons.add_rounded, size: 28, color: _ink)),
        ),
      ),
    );
  }
}

class _PhotoChoices extends StatelessWidget {
  const _PhotoChoices({required this.onGallery, required this.onCamera});
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      key: const Key('avatar-photo-card'),
      radius: 30,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        children: [
          _PhotoRow(
            rowKey: const Key('avatar-row-gallery'),
            icon: Icons.photo_library_outlined,
            title: 'Gallery',
            subtitle: 'Choose a photo from this phone',
            onTap: onGallery,
          ),
          const Divider(height: 1, color: Color(0x14000000)),
          _PhotoRow(
            rowKey: const Key('avatar-row-camera'),
            icon: Icons.photo_camera_outlined,
            title: 'Take a photo',
            subtitle: 'Use the camera',
            onTap: onCamera,
          ),
        ],
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.rowKey, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final Key rowKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: rowKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F2EC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white),
              ),
              child: IconlyIcon(icon, size: 22, color: _ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(16, weight: FontWeight.w600)),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: _type(13, color: _muted, weight: FontWeight.w400)),
                ],
              ),
            ),
            const IconlyIcon(Icons.chevron_right_rounded, size: 22, color: _faint),
          ],
        ),
      ),
    );
  }
}

class _Dock extends StatelessWidget {
  const _Dock({required this.busy, required this.onSave, required this.onGallery, required this.onCamera});
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      key: const Key('avatar-dock'),
      radius: 32,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              key: const Key('avatar-dock-done'),
              behavior: HitTestBehavior.opaque,
              onTap: busy ? null : onSave,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _ink,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  busy ? 'Saving…' : 'Save avatar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(15, color: Colors.white, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _GlassIconButton(
            key: const Key('avatar-dock-gallery'),
            icon: Icons.photo_library_outlined,
            label: 'Gallery',
            onTap: onGallery,
          ),
          const SizedBox(width: 8),
          _GlassIconButton(
            key: const Key('avatar-dock-camera'),
            icon: Icons.photo_camera_outlined,
            label: 'Camera',
            onTap: onCamera,
          ),
        ],
      ),
    );
  }
}

User? _signedIn() {
  if (!NwsbFirebase.ready) return null;
  final u = FirebaseAuth.instance.currentUser;
  return (u == null || u.isAnonymous) ? null : u;
}

Future<String> _upload(User user, File file) async {
  final bytes = await file.readAsBytes();
  if (bytes.length > 5 * 1024 * 1024) throw Exception('too large');
  final lower = file.path.toLowerCase();
  final type = lower.endsWith('.png') ? 'image/png' : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
  final ext = type == 'image/png' ? 'png' : (type == 'image/webp' ? 'webp' : 'jpg');
  final token = await user.getIdToken();
  final res = await http
      .post(
        Uri.parse(_kUploadUrl),
        headers: {'Authorization': 'Bearer ' + (token ?? ''), 'Content-Type': 'application/json'},
        body: jsonEncode({'contentType': type, 'ext': ext, 'contentLength': bytes.length}),
      )
      .timeout(const Duration(seconds: 20));
  final data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  if (res.statusCode != 200 || data['uploadUrl'] is! String || data['publicUrl'] is! String) {
    throw Exception('upload-url ' + res.statusCode.toString());
  }
  final put = await http
      .put(Uri.parse(data['uploadUrl'] as String), headers: {'Content-Type': type}, body: bytes)
      .timeout(const Duration(minutes: 2));
  if (put.statusCode < 200 || put.statusCode >= 300) throw Exception('put ' + put.statusCode.toString());
  return data['publicUrl'] as String;
}

Future<void> _writeToAccount(User user, String url) async {
  try {
    await user.updatePhotoURL(url);
    final db = FirebaseFirestore.instance;
    await db.doc('users/' + user.uid).set({'photoURL': url}, SetOptions(merge: true));
    await db.doc('publicProfiles/' + user.uid).set({'uid': user.uid, 'photoURL': url, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  } catch (e) {
    debugPrint('NowssB profile photo account write: ' + e.toString());
  }
}
