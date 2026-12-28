/// Profile Avatar page, laid out like the dark glass dashboard in Instagram
/// post DSXxM3TjB47: a warm near-black page, large rounded glass cards with a
/// hairline rim, a grid of rounded-square tiles (the current photo, the
/// NowssB face, add from gallery, take a photo, then the empty dotted slots),
/// three quiet rows under the grid, a Preview dial card with the avatar in
/// the middle of a tick ring, and a floating dock (yellow confirm, gallery,
/// camera).
///
/// Every choice saves the same way Profile does (prefs on this phone, then
/// the account), and [ProfilePhoto] updates every avatar at once.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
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
import '../../widgets/nowssb_icon.dart';

const _kUploadUrl = 'https://nowssb.com/api/account/upload-url';

const _pageTop = Color(0xFF311D16);
const _pageBottom = Color(0xFF0C0908);
const _tile = Color(0xFF1B1512);
const _yellow = Color(0xFFFBDE04);
const _ink = Color(0xFFF4F1EE);
const _muted = Color(0x8CF4F1EE);

TextStyle _type(double size, {Color color = _ink, FontWeight weight = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Outfit', fontSize: size, color: color, fontWeight: weight, letterSpacing: -0.2);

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

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(kDefaultAvatarAsset), context);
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
      });
    }
  }

  Future<void> _useDefaultFace() async {
    if (_busy) return;
    AppHaptics.selection();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kProfilePhotoPathKey);
    await prefs.remove(kProfilePhotoUrlKey);
    ProfilePhoto.instance.bind(path: null, url: null);
    if (mounted) setState(() => _note = 'NowssB face set');
  }

  void _done() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      key: const Key('profile-avatar-page'),
      backgroundColor: _pageBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.9, -1.0),
            radius: 1.6,
            colors: [_pageTop, Color(0xFF1B120E), _pageBottom],
            stops: [0, 0.45, 1],
          ),
        ),
        child: ListenableBuilder(
              listenable: ProfilePhoto.instance,
              builder: (context, _) {
                final chosen = ProfilePhoto.instance.hasChosenPhoto;
                return ListView(
                  padding: EdgeInsets.fromLTRB(18, pad.top + 14, 18, pad.bottom + 24),
                  children: [
                    _Header(onBack: _done),
                    const SizedBox(height: 18),
                    _GlassCard(
                      key: const Key('avatar-files-card'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Avatar', style: _type(24)),
                          const SizedBox(height: 26),
                          _TileGrid(
                            chosen: chosen,
                            onFace: _useDefaultFace,
                            onGallery: () => _pickPhone(ImageSource.gallery),
                            onCamera: () => _pickPhone(ImageSource.camera),
                          ),
                          const SizedBox(height: 26),
                          _Row(label: 'Gallery', value: 'Choose', onTap: () => _pickPhone(ImageSource.gallery), rowKey: const Key('avatar-row-gallery')),
                          _Row(label: 'Take a photo', value: 'Camera', onTap: () => _pickPhone(ImageSource.camera), rowKey: const Key('avatar-row-camera')),
                          _Row(label: 'NowssB face', value: chosen ? 'Use' : 'In use', onTap: _useDefaultFace, rowKey: const Key('avatar-row-face')),
                          if (_note != null) ...[
                            const SizedBox(height: 12),
                            Text(_note!, key: const Key('avatar-note'), style: _type(13, color: _muted)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _GlassCard(
                      key: const Key('avatar-preview-card'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text('Preview', style: _type(24))),
                              Flexible(child: Text(chosen ? 'Your photo' : 'NowssB face', maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(14, color: _muted))),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Center(child: _PreviewDial()),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: _Dock(
                        busy: _busy,
                        onDone: _done,
                        onGallery: () => _pickPhone(ImageSource.gallery),
                        onCamera: () => _pickPhone(ImageSource.camera),
                      ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          key: const Key('avatar-back'),
          behavior: HitTestBehavior.opaque,
          onTap: onBack,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x1FFFFFFF),
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
            child: const Center(child: IconlyIcon(Icons.arrow_back_rounded, size: 20, color: _ink)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text('Profile avatar', maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(17)),
        ),
        GestureDetector(
          key: const Key('avatar-done-pill'),
          behavior: HitTestBehavior.opaque,
          onTap: onBack,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _yellow, borderRadius: BorderRadius.circular(22)),
            child: Text('Done', style: _type(15, color: const Color(0xFF14110A), weight: FontWeight.w500)),
          ),
        ),
      ],
    );
  }
}

/// Dark warm glass card: blurred backdrop, soft fill, hairline specular rim.
class _GlassCard extends StatelessWidget {
  const _GlassCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(40);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 16))],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CustomPaint(
            foregroundPainter: _RimPainter(radius: 40),
            child: Container(
              padding: const EdgeInsets.fromLTRB(26, 28, 26, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xE62A211B), Color(0xF216110E), Color(0xF21A120E)],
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

class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x59FFFFFF), Color(0x14FFFFFF), Color(0x08FFFFFF), Color(0x2EFFFFFF)],
        stops: [0, 0.35, 0.7, 1],
      ).createShader(rect);
    canvas.drawRRect(rr, paint);
  }

  @override
  bool shouldRepaint(covariant _RimPainter old) => old.radius != radius;
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({
    required this.chosen,
    required this.onFace,
    required this.onGallery,
    required this.onCamera,
  });

  final bool chosen;
  final VoidCallback onFace;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 12.0;
      final side = ((c.maxWidth - gap * 4) / 5).clamp(36.0, 72.0);
      Widget cell(Widget w) => SizedBox(width: side, height: side * 1.08, child: w);
      final row1 = <Widget>[
        cell(_PhotoTile(
          key: const Key('avatar-tile-current'),
          label: 'Current avatar',
          selected: chosen,
          accents: const [Color(0xFFE0533A), Color(0xFFF2B233)],
          child: const _CurrentPhoto(),
        )),
        cell(_PhotoTile(
          key: const Key('avatar-tile-face'),
          label: 'NowssB face',
          selected: !chosen,
          accents: const [Color(0xFFD8453C), Color(0xFF3E7BD6)],
          onTap: onFace,
          child: Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover),
        )),
        cell(_ActionTile(key: const Key('avatar-tile-gallery'), icon: Icons.photo_library_outlined, label: 'Choose from gallery', onTap: onGallery, accents: const [Color(0xFF3E7BD6), Color(0xFF56C2C9)])),
        cell(_ActionTile(key: const Key('avatar-tile-camera'), icon: Icons.photo_camera_outlined, label: 'Take a photo', onTap: onCamera, accents: const [Color(0xFFE0C23A), Color(0xFF7BC67B)])),
        cell(const _EmptySlot()),
      ];
      final row2 = <Widget>[
        cell(_ActionTile(key: const Key('avatar-tile-add'), icon: Icons.add_rounded, label: 'Add a photo', onTap: onGallery, accents: const [Color(0x00000000), Color(0x00000000)])),
        for (var i = 0; i < 4; i++) cell(const _EmptySlot()),
      ];
      return Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: row1),
          SizedBox(height: gap),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: row2),
        ],
      );
    });
  }
}

class _CurrentPhoto extends StatelessWidget {
  const _CurrentPhoto();

  @override
  Widget build(BuildContext context) {
    final path = ProfilePhoto.instance.filePath;
    final url = ProfilePhoto.instance.networkUrl;
    Widget fallback() => Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover);
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('assets/')) return Image.asset(path, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback());
      final f = File(path);
      if (f.existsSync()) return Image.file(f, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback());
    }
    if (url != null) {
      return CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, placeholder: (_, __) => fallback(), errorWidget: (_, __, ___) => fallback());
    }
    return fallback();
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.child, required this.label, required this.accents, this.selected = false, this.onTap});
  final Widget child;
  final String label;
  final List<Color> accents;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(14);
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: [
              const BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 5)),
              if (selected) BoxShadow(color: _yellow.withValues(alpha: 0.28), blurRadius: 14),
            ],
          ),
          child: ClipRRect(
            borderRadius: r,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: _tile),
                child,
                Positioned(left: 0, top: 0, bottom: 0, width: 3, child: ColoredBox(color: accents[0].withValues(alpha: 0.85))),
                Positioned(right: 0, top: 0, bottom: 0, width: 3, child: ColoredBox(color: accents[1].withValues(alpha: 0.85))),
                if (selected)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: r,
                      border: Border.all(color: _yellow, width: 1.6),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({super.key, required this.icon, required this.label, required this.onTap, required this.accents});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final List<Color> accents;

  @override
  Widget build(BuildContext context) {
    return _PhotoTile(
      label: label,
      accents: accents,
      onTap: onTap,
      child: Center(child: IconlyIcon(icon, size: 24, color: const Color(0xCCF4F1EE))),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(color: Color(0x40F4F1EE), shape: BoxShape.circle),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.onTap, required this.rowKey});
  final String label;
  final String value;
  final VoidCallback onTap;
  final Key rowKey;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: rowKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _type(17, color: const Color(0xD9F4F1EE))),
            ),
            const SizedBox(width: 12),
            Text(value, style: _type(17)),
          ],
        ),
      ),
    );
  }
}

class _PreviewDial extends StatelessWidget {
  const _PreviewDial();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 196,
      height: 196,
      child: CustomPaint(
        painter: _DialPainter(),
        child: const Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: ClipOval(
              child: ColoredBox(color: _tile, child: _CurrentPhoto()),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.width / 2 - 6;
    final tick = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const n = 72;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / n;
      final major = i % 6 == 0;
      final len = major ? 12.0 : 6.0;
      tick.color = major ? const Color(0x66F4F1EE) : const Color(0x2EF4F1EE);
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (radius - len);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * radius;
      canvas.drawLine(p1, p2, tick);
    }
    final marker = Paint()
      ..color = const Color(0xFFE0602A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(0, -radius - 2), c + Offset(0, -radius + 14), marker);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x26FFFFFF);
    canvas.drawCircle(c, 54, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Dock extends StatelessWidget {
  const _Dock({required this.busy, required this.onDone, required this.onGallery, required this.onCamera});
  final bool busy;
  final VoidCallback onDone;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          key: const Key('avatar-dock'),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xB31A1411),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DockButton(key: const Key('avatar-dock-done'), color: _yellow, icon: Icons.check_rounded, iconColor: const Color(0xFF14110A), label: 'Done', onTap: onDone),
              const SizedBox(width: 6),
              _DockButton(key: const Key('avatar-dock-gallery'), color: const Color(0xFF2A2320), icon: Icons.photo_library_outlined, iconColor: _ink, label: 'Choose from gallery', onTap: onGallery),
              const SizedBox(width: 6),
              _DockButton(key: const Key('avatar-dock-camera'), color: const Color(0xFF2A2320), icon: Icons.photo_camera_outlined, iconColor: _ink, label: 'Take a photo', onTap: busy ? null : onCamera),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({super.key, required this.color, required this.icon, required this.iconColor, required this.label, required this.onTap});
  final Color color;
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(child: IconlyIcon(icon, size: 21, color: iconColor)),
        ),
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
