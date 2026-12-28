/// The profile photo chooser used outside Profile (Set up your profile):
/// the NowssB faces, the gallery or the camera. It saves the photo the same
/// way Profile does (on this phone, then on the account), so every
/// [UserAvatar] updates at once.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:convert';
import 'dart:io';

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
import 'profile_avatar_page.dart';
import '../../screens/profile.dart' show kPrebuiltAvatars;
import 'account_kit.dart' show showAccountToast;

const _kUploadUrl = 'https://nowssb.com/api/account/upload-url';

/// Opens the chooser. Returns true when a new photo was set.
Future<bool> chooseProfilePhoto(BuildContext context) async {
  await openProfileAvatarPage(context);
  return ProfilePhoto.instance.hasChosenPhoto;
}

Future<bool> _legacyChooseProfilePhoto(BuildContext context) async {
  final choice = await showModalBottomSheet<Object>(
    context: context,
    isDismissible: true,
    enableDrag: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (ctx) => const _ChooserSheet(),
  );
  if (choice == null || !context.mounted) return false;
  if (choice is String) return _useFace(context, choice);
  if (choice is ImageSource) return _usePhone(context, choice);
  return false;
}

Future<bool> _useFace(BuildContext context, String url) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(kProfilePhotoUrlKey, url);
  await prefs.remove(kProfilePhotoPathKey);
  await ProfilePhoto.instance.setNetworkUrl(url, writePrefs: false);
  final user = _signedIn();
  if (user != null) await _writeToAccount(user, url);
  if (context.mounted) showAccountToast(context, 'Profile photo set.');
  return true;
}

Future<bool> _usePhone(BuildContext context, ImageSource source) async {
  XFile? picked;
  try {
    picked = await ImagePicker().pickImage(source: source, imageQuality: 90, maxWidth: 1600, maxHeight: 1600);
  } catch (_) {
    if (context.mounted) showAccountToast(context, 'Could not open your ${source == ImageSource.camera ? 'camera' : 'photos'}.');
    return false;
  }
  if (picked == null || !context.mounted) return false;
  final path = picked.path;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(kProfilePhotoPathKey, path);
  await ProfilePhoto.instance.setLocalFile(path, writePrefs: false);
  if (context.mounted) showAccountToast(context, 'Profile photo set.');
  final user = _signedIn();
  if (user == null) return true;
  try {
    final publicUrl = await _upload(user, File(path));
    await prefs.setString(kProfilePhotoUrlKey, publicUrl);
    // Keep showing the local file; the saved link is the backup.
    ProfilePhoto.instance.bind(path: path, url: publicUrl);
    await _writeToAccount(user, publicUrl);
  } catch (e) {
    debugPrint('NowssB profile photo upload: $e');
    if (context.mounted) showAccountToast(context, 'Saved on this phone. It will save to your account when you are online.');
  }
  return true;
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
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'contentType': type, 'ext': ext, 'contentLength': bytes.length}),
      )
      .timeout(const Duration(seconds: 20));
  final data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  if (res.statusCode != 200 || data['uploadUrl'] is! String || data['publicUrl'] is! String) throw Exception('upload-url ${res.statusCode}');
  final put = await http
      .put(Uri.parse(data['uploadUrl'] as String), headers: {'Content-Type': type}, body: bytes)
      .timeout(const Duration(minutes: 2));
  if (put.statusCode < 200 || put.statusCode >= 300) throw Exception('put ${put.statusCode}');
  return data['publicUrl'] as String;
}

Future<void> _writeToAccount(User user, String url) async {
  try {
    await user.updatePhotoURL(url);
    final db = FirebaseFirestore.instance;
    await db.doc('users/${user.uid}').set({'photoURL': url}, SetOptions(merge: true));
    await db.doc('publicProfiles/${user.uid}').set({'uid': user.uid, 'photoURL': url, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  } catch (e) {
    debugPrint('NowssB profile photo account write: $e');
  }
}

class _ChooserSheet extends StatelessWidget {
  const _ChooserSheet();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return SafeArea(
      top: false,
      bottom: false,
      child: Container(
          key: const Key('photo-chooser'),
          margin: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          decoration: BoxDecoration(
            color: const Color(0xF20A0A0C),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(width: 38, height: 4, decoration: BoxDecoration(color: const Color(0x40FFFFFF), borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Text('Choose your photo', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Pick a NowssB face or use your own.', style: TextStyle(color: Color(0xA6FFFFFF), fontSize: 13.5, height: 1.3)),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: wide ? 8 : 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                for (var i = 0; i < kPrebuiltAvatars.length; i++)
                  Semantics(
                    button: true,
                    label: 'NowssB face ${i + 1}',
                    child: GestureDetector(
                      key: Key('photo-face-$i'),
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.pop(context, kPrebuiltAvatars[i]);
                      },
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x33FFFFFF))),
                        clipBehavior: Clip.antiAlias,
                        child: CachedNetworkImage(
                          imageUrl: kPrebuiltAvatars[i],
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const ColoredBox(color: Color(0xFF1A1A1A)),
                          errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1A)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const Row(children: [
              Expanded(child: _SourceButton(key: Key('photo-gallery'), icon: Icons.photo_library_outlined, label: 'Gallery', source: ImageSource.gallery)),
              SizedBox(width: 10),
              Expanded(child: _SourceButton(key: Key('photo-camera'), icon: Icons.photo_camera_outlined, label: 'Camera', source: ImageSource.camera)),
            ]),
          ]),
        ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({super.key, required this.icon, required this.label, required this.source});
  final IconData icon;
  final String label;
  final ImageSource source;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x14FFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0x2EFFFFFF))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          Navigator.pop(context, source);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconlyIcon(icon, size: 19, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700))),
          ]),
        ),
      ),
    );
  }
}
