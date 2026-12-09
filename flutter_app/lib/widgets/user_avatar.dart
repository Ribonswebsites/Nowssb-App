/// Round (or rounded-square) avatar of the signed-in user.
///
/// Reads [ProfilePhoto] so a change on Profile shows everywhere at once.
/// Falls back to [kDefaultAvatarAsset] when no photo is set or the photo
/// fails to load — never a letter.
library;

import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/profile_photo.dart';
import '../shell/open_profile.dart';

export '../data/profile_photo.dart' show kDefaultAvatarAsset, ProfilePhoto;

class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    this.size = 40,
    this.onTap,
    this.openProfile = true,
    this.overrideUrl,
    this.overridePath,
    this.border,
    this.backgroundColor,
    this.shadows,
    this.borderRadius,
    this.semanticLabel = 'Profile photo',
  });

  final double size;

  /// When set, used instead of opening Profile.
  final VoidCallback? onTap;

  /// When [onTap] is null, tap opens Profile. Set false when a parent
  /// already handles the tap (Library header, tablet sidebar).
  final bool openProfile;

  /// Tests or a one-off URL. An empty string forces the default asset.
  final String? overrideUrl;

  /// Tests or a one-off local file. An empty string means no file.
  final String? overridePath;

  /// A ring around the picture. It is drawn OUTSIDE the photo, so the photo
  /// still fills its own circle edge to edge with no gap.
  final Border? border;
  final Color? backgroundColor;
  final List<BoxShadow>? shadows;

  /// Ignored: the avatar is always a full circle (kept so old callers compile).
  final BorderRadius? borderRadius;

  final String semanticLabel;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  @override
  void initState() {
    super.initState();
    unawaited(ProfilePhoto.instance.refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(precacheImage(const AssetImage(kDefaultAvatarAsset), context));
  }

  void _tap() {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    if (widget.openProfile) openUserProfile(context);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    // Always a circle, picture edge to edge: no rounded-square.
    Widget avatar = ListenableBuilder(
      listenable: ProfilePhoto.instance,
      builder: (context, _) {
        final photo = Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: widget.backgroundColor ?? const Color(0xFF1A1A1A),
            shape: BoxShape.circle,
          ),
          child: _photo(),
        );
        final ring = widget.border;
        if (ring == null) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: widget.shadows,
            ),
            child: photo,
          );
        }
        // The ring sits outside the photo: the outer circle grows by the
        // ring's width on every side, the photo keeps its full [size].
        final w = ring.top.width;
        return Container(
          width: size + 2 * w,
          height: size + 2 * w,
          alignment: Alignment.center,
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: ring,
          ),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: widget.shadows,
          ),
          child: photo,
        );
      },
    );
    final tappable = widget.onTap != null || widget.openProfile;
    if (tappable) {
      avatar = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: avatar,
      );
    }
    return Semantics(
      button: tappable,
      label: widget.semanticLabel,
      child: avatar,
    );
  }

  Widget _photo() {
    final path = widget.overridePath ?? ProfilePhoto.instance.filePath;
    if (widget.overridePath != null && widget.overridePath!.isEmpty) {
      // Force no file.
    } else if (path != null && path.isNotEmpty) {
      if (path.startsWith('assets/')) {
        return Image.asset(
          path,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        );
      }
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        );
      }
    }

    final override = widget.overrideUrl;
    final url = override != null
        ? (override.startsWith('http') ? override : null)
        : ProfilePhoto.instance.networkUrl;
    if (url != null) {
      return CachedNetworkImage(
        imageUrl: url,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => _fallback(),
        placeholder: (_, __) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() => Image.asset(
        kDefaultAvatarAsset,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1A)),
      );
}
