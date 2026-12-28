import 'package:nowssb/widgets/nowssb_icon.dart';
import 'ultra/ultra_profile.dart';
import 'weather/weather_screen.dart';
import 'ultra/ultra_kit.dart' show ultraSimpleOn;
import 'dart:convert';
import '../theme/fashion_trending.dart';
import 'profile_trending.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admin/layout/layout_sections.dart';
import '../admin/template/editable.dart';
import '../app_update.dart';
import '../data/app_haptics.dart';
import '../data/cart_bag.dart';
import '../data/earn_wallet.dart';
import '../data/entitlements.dart';
import '../data/firebase.dart';
import '../data/phone_notifications.dart';
import '../data/practice_progress.dart';
import '../data/settings.dart';
import '../features/account/complete_profile_page.dart';
import '../features/account/profile_avatar_page.dart';
import '../features/account/payout_details_page.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../features/notifications/inbox_screen.dart';
import '../features/notifications/notif_prefs.dart';
import '../features/notifications/notif_scheduler.dart';
import '../features/programs/program_router.dart';
import '../shell/nav_shell.dart';
import '../shell/tablet.dart';
import '../widgets/app_thinking_loader.dart';
import '../widgets/earn_tier_svg.dart';
import '../widgets/swipe_away.dart';
import '../widgets/user_avatar.dart';
import 'app_settings.dart';
import 'auth_gate.dart';
import 'profile_mind.dart';
import 'profile_normal/normal_profile_reel.dart';
import 'saved_words.dart';
import 'store/cart_pages.dart';
import 'subscription.dart';

// Clean light-mode palette matching the minimal white card aesthetic.
const _bg = Color(0xFFFFFFFF);
const _surface = Color(0xFFF6F7F8);
const _card = Color(0xFFFFFFFF);
const _ink = Color(0xFF141416);
const _inkMuted = Color(0xFF5C5F66);
const _inkFaint = Color(0xFF8A8D96);
const _border = Color(0xFFE6E7EC);
const _borderSoft = Color(0xFFECEEF2);
const _pillBg = Color(0xFFF0F1F4);
const _mono = 'Roboto Mono';

/// Prebuilt banner library (kept for shared references).
const kNwsbBanners = <String>[
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
];

const kPrebuiltAvatars = <String>[
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
  'https://nowssb.com/assets/store/nowssb-store-mark.png',
];

const kDefaultAvatar =
    'https://nowssb.com/assets/store/nowssb-store-mark.png';

/// Account & practice Profile screen — clean white minimal layout, no video
/// background, and only working controls.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  /// Human label for a coin-ledger reason (e.g. `act:open` -> "Opened the app").
  static String coinReason(String r) => _ProfileScreenState.coinReason(r);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late SharedPreferences _prefs;
  final _nameController = TextEditingController();
  final _picker = ImagePicker();
  File? _photo;
  String? _avatarUrl;
  bool _soundOn = true;
  int _duration = 0;
  TimeOfDay _reminder = const TimeOfDay(hour: 7, minute: 0);
  bool _loading = true;
  String _toast = '';
  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    PracticeProgress.instance.addListener(_onLiveProgress);
    PracticeProgress.instance.start();
    _load();
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    final savedName = _prefs.getString('nowssb_name');
    final accountName = NwsbFirebase.ready
        ? FirebaseAuth.instance.currentUser?.displayName?.trim()
        : null;
    _nameController.text = savedName?.trim().isNotEmpty == true
        ? savedName!
        : (accountName?.isNotEmpty == true ? accountName! : 'Practitioner');
    nowssbDisplayName.value = _nameController.text.trim();
    _soundOn = _prefs.getString('nowssb_sound') != 'off';
    _duration =
        math.max(0, _durationSteps.indexOf(Settings.instance.sleepTimer)) * 15;
    final savedTime = _prefs.getString('nowssb_reminder');
    if (savedTime != null && savedTime.contains(':')) {
      final parts = savedTime.split(':');
      _reminder = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 7,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
    _avatarUrl = _prefs.getString('nwsb_local_photo');
    final localPath = _prefs.getString('nwsb_photo_path');
    if (localPath != null && File(localPath).existsSync()) {
      _photo = File(localPath);
    }
    final bundledPath = (localPath != null && localPath.startsWith('assets/')) ? localPath : null;
    ProfilePhoto.instance.bind(
      path: _photo?.path ?? bundledPath,
      url: (_avatarUrl != null && _avatarUrl!.startsWith('http'))
          ? _avatarUrl
          : null,
    );
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_onLiveProgress);
    _nameController.dispose();
    _toastEntry?.remove();
    super.dispose();
  }

  void _onLiveProgress() {
    if (mounted) setState(() {});
  }

  String get _reminderText =>
      '${_reminder.hour.toString().padLeft(2, '0')}:${_reminder.minute.toString().padLeft(2, '0')}';

  static const _durationSteps = ['Off', '15 Min', '30 Min', '45 Min', '1 Hour'];
  String get _durationText => _duration == 0 ? 'No limit' : '$_duration min';

  Future<void> _stepDuration(int by) async {
    AppHaptics.selection();
    final v = (_duration + by).clamp(0, 60).toInt();
    if (!mounted) return;
    setState(() => _duration = v);
    await Settings.instance.setSleepTimer(_durationSteps[v ~/ 15]);
  }

  void _showToast(String message) {
    _toast = message;
    _toastEntry?.remove();
    final overlay = Overlay.of(context);
    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: 24,
        right: 24,
        bottom: 26,
        child: SwipeAway(
          onDismissed: () {
            _toastEntry?.remove();
            _toastEntry = null;
          },
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: _ink,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  _toast,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_toastEntry!);
    final mine = _toastEntry;
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (_toastEntry != mine) return;
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  Future<void> _editName() async {
    AppHaptics.selection();
    final controller = TextEditingController(text: _nameController.text);
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => Dialog(
        backgroundColor: _bg,
          shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit name',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 32,
                style: const TextStyle(color: _ink, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Your name',
                  hintStyle: const TextStyle(color: _inkFaint),
                  filled: true,
                  fillColor: _surface,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _ink, width: 1.4),
                  ),
                ),
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.words,
                onSubmitted: (_) => Navigator.pop(ctx, controller.text),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: _inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, controller.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: _ink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final value = result.trim().isEmpty ? 'Practitioner' : result.trim();
    _nameController.text = value;
    nowssbDisplayName.value = value;
    await _prefs.setString('nowssb_name', value);
    if (!mounted) return;
    setState(() {});
    await _saveAccountName(value);
    if (mounted) _showToast('Name updated');
  }

  Future<void> _saveAccountName(String value) async {
    if (!NwsbFirebase.ready) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    try {
      await user.updateDisplayName(value);
      final db = FirebaseFirestore.instance;
      await db
          .doc('users/${user.uid}')
          .set({'displayName': value}, SetOptions(merge: true));
      await db.doc('publicProfiles/${user.uid}').set({
        'uid': user.uid,
        'displayName': value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('NowssB profile name: $e');
      if (mounted) {
        _showToast(
            'Saved on this phone. Your account name will update when you are online.');
      }
    }
  }

  static const _kAvatarUploadUrl = 'https://nowssb.com/api/account/upload-url';

  String _imageContentType(String path) {
    final dot = path.lastIndexOf('.');
    final e = (dot < 0 || dot < path.lastIndexOf('/'))
        ? ''
        : path.substring(dot + 1).toLowerCase();
    switch (e) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  String _imageExt(String path, String contentType) {
    final dot = path.lastIndexOf('.');
    final e = (dot < 0 || dot < path.lastIndexOf('/'))
        ? ''
        : path.substring(dot + 1).toLowerCase();
    if (e == 'png' || e == 'webp' || e == 'jpg' || e == 'jpeg') {
      return e == 'jpeg' ? 'jpg' : e;
    }
    if (contentType == 'image/png') return 'png';
    if (contentType == 'image/webp') return 'webp';
    return 'jpg';
  }


  Future<void> _reloadPhotoFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final localPath = prefs.getString('nwsb_photo_path');
    final url = prefs.getString('nwsb_local_photo');
    if (!mounted) return;
    setState(() {
      _photo = (localPath != null && localPath.isNotEmpty && File(localPath).existsSync())
          ? File(localPath)
          : null;
      _avatarUrl = url;
    });
    await ProfilePhoto.instance.refresh();
  }

  Future<void> _openPhotoChoices() async {
    AppHaptics.selection();
    await openProfileAvatarPage(context);
    if (!mounted) return;
    await _reloadPhotoFromPrefs();
  }

  Future<void> _openPhotoChoicesLegacy() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Profile photo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 12),
              _sheetAction(
                icon: Icons.photo_library_outlined,
                label: 'Choose from gallery',
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
              const SizedBox(height: 8),
              _sheetAction(
                icon: Icons.camera_alt_outlined,
                label: 'Take a photo',
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
              const SizedBox(height: 8),
              _sheetAction(
                icon: Icons.grid_view_rounded,
                label: 'Choose an avatar',
                onTap: () => Navigator.pop(ctx, 'prebuilt'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'prebuilt') {
      await _openPrebuiltAvatars();
      return;
    }
    final source =
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null || !mounted) return;
    final local = File(picked.path);
    setState(() => _photo = local);
    await _prefs.setString('nwsb_photo_path', local.path);
    await ProfilePhoto.instance.setLocalFile(local.path, writePrefs: false);
    _showToast('Profile photo set');
    await _persistPhoto(local);
  }

  Widget _sheetAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      Material(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                IconlyIcon(icon, size: 20, color: _ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _ink,
                    ),
                  ),
                ),
                const IconlyIcon(Icons.chevron_right_rounded,
                    size: 18, color: _inkFaint),
              ],
            ),
          ),
        ),
      );

  Future<void> _persistPhoto(File file) async {
    if (!NwsbFirebase.ready) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in to save your profile photo.')),
        );
      }
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in to save your profile photo.')),
        );
      }
      return;
    }
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo is too large. Max size is 5 MB.')),
        );
        return;
      }
      final contentType = _imageContentType(file.path);
      final ext = _imageExt(file.path, contentType);
      final idToken = await user.getIdToken();
      if (!mounted) return;
      final res = await http
          .post(
            Uri.parse(_kAvatarUploadUrl),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'contentType': contentType,
              'ext': ext,
              'contentLength': bytes.length,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      Map<String, dynamic> data = const {};
      try {
        data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
      } catch (_) {}
      if (res.statusCode != 200 ||
          data['uploadUrl'] is! String ||
          data['publicUrl'] is! String) {
        throw Exception(data['error'] ?? 'Please try again in a moment.');
      }
      final put = await http
          .put(
            Uri.parse(data['uploadUrl'] as String),
            headers: {'Content-Type': contentType},
            body: bytes,
          )
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (put.statusCode < 200 || put.statusCode >= 300) {
        throw Exception('Upload failed (${put.statusCode}).');
      }
      final publicUrl = data['publicUrl'] as String;
      await _prefs.setString('nwsb_local_photo', publicUrl);
      if (!mounted) return;
      setState(() => _avatarUrl = publicUrl);
      await ProfilePhoto.instance.setNetworkUrl(publicUrl, writePrefs: false);
      if (_photo != null) {
        ProfilePhoto.instance.bind(path: _photo!.path, url: publicUrl);
      }
      await _writePhotoToAccount(user, publicUrl);
    } catch (e) {
      debugPrint('NowssB profile photo upload: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not save photo. ${e.toString().replaceFirst('Exception: ', '')}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _writePhotoToAccount(User user, String publicUrl) async {
    try {
      await user.updatePhotoURL(publicUrl);
      final db = FirebaseFirestore.instance;
      await db
          .doc('users/${user.uid}')
          .set({'photoURL': publicUrl}, SetOptions(merge: true));
      await db.doc('publicProfiles/${user.uid}').set({
        'uid': user.uid,
        'photoURL': publicUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('NowssB profile photo account write: $e');
      if (mounted) {
        _showToast(
            'Saved on this phone. Your account photo will update when you are online.');
      }
    }
  }

  Future<void> _openPrebuiltAvatars() async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Choose an avatar',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kPrebuiltAvatars.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      tabletColumnsOf(ctx, phone: 4, minTile: 96, max: 6),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () {
                    AppHaptics.selection();
                    Navigator.pop(ctx, kPrebuiltAvatars[i]);
                  },
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: kPrebuiltAvatars[i],
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (url == null || !mounted) return;
    await _prefs.setString('nwsb_local_photo', url);
    await _prefs.remove('nwsb_photo_path');
    setState(() {
      _avatarUrl = url;
      _photo = null;
    });
    await ProfilePhoto.instance.setNetworkUrl(url, writePrefs: false);
    if (NwsbFirebase.ready) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.isAnonymous) {
        await _writePhotoToAccount(user, url);
      }
    }
    _showToast('Profile photo set');
  }

  Future<void> _pickReminder() async {
    AppHaptics.selection();
    final value = await showTimePicker(
      context: context,
      initialTime: _reminder,
      builder: (context, child) => Theme(
        data: ThemeData.light(useMaterial3: true).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _ink,
            onPrimary: Colors.white,
            surface: _bg,
            onSurface: _ink,
          ),
        ),
        child: child!,
      ),
    );
    if (value == null || !mounted) return;
    _reminder = value;
    await _prefs.setString('nowssb_reminder', _reminderText);
    try {
      await NotifPrefs.instance.load(fresh: true);
      await NotifScheduler.instance.replan();
    } catch (e) {
      debugPrint('NowssB reminder replan: $e');
    }
    if (!mounted) return;
    setState(() {});
    _showToast('Daily reminder set for $_reminderText');
  }

  void _openShop(String label) {
    AppHaptics.selection();
    switch (label) {
      case 'Wishlist':
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const WishlistPage()));
      case 'Cart':
      case 'Orders':
      default:
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const CartPage()));
    }
  }

  String get _planName => EconomyMirror.instance.plan;

  String get _memberSince {
    final user = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    final t = user?.metadata.creationTime;
    if (t == null) return '—';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[t.month - 1]} ${t.year}';
  }

  /// Human label for a coin-ledger reason. Never shows a raw key such as
  /// `act:open` to the user.
  static String coinReason(String r) {
    const acts = {
      'open': 'Opened the app',
      'ring_listen': 'Practice Ring: listened',
      'ring_say': 'Practice Ring: said it aloud',
      'ring_reflect': 'Practice Ring: saved or reflected',
      'word_of_day': 'Word of the day',
      'sound_bath': 'Sound Bath session',
      'pronounce80': 'Pronunciation score 80+',
      'quote': 'Read the daily quote',
      'read_meaning': 'Read a meaning to the end',
      'explore': 'Visited a program page',
      'first_share': 'Shared a word',
      'close_stage': 'Closed a stage',
      'profile_complete': 'Completed your profile',
      'reminders_on': 'Turned on reminders',
      'echo_first_post': 'First Echo Wall post',
      'feedback': 'Sent feedback',
      'referral_welcome': 'Welcome gift (friend’s link)',
      'referral_friend': 'A friend joined with your link',
    };
    if (r.startsWith('act:')) {
      final a = r.substring(4).split(':').first;
      return acts[a] ?? _humanize(a);
    }
    final k = r.split(':').first;
    const names = {
      'login': 'Daily sign-in',
      'quest': 'Coins',
      'scratch': 'Scratch card',
      'checkout': 'Coins at checkout',
      'checkout-release': 'Coins returned',
      'sale-coins': 'Sale coins',
      'expired': 'Coins expired',
      'gift': 'Coins',
      'box': 'Coins',
      'spin': 'Coins',
      'season': 'Coins',
      'league': 'League reward',
      'mastery': 'Mastery',
      'practice': 'Practice',
      'explore': 'Explored a page',
      'coins-back': 'Coins back on a purchase',
      'streak': 'Streak reward',
      'comeback': 'Welcome back reward',
      'time': 'Practice time reward',
      'draw': 'Lucky draw',
      'ref': 'Friend invite',
    };
    for (final e in names.entries) {
      if (k.startsWith(e.key)) return e.value;
    }
    return r.isEmpty ? 'Coins' : _humanize(k);
  }

  static String _humanize(String key) {
    final clean = key.replaceAll(RegExp(r'[_:-]+'), ' ').trim();
    if (clean.isEmpty) return 'Coins';
    return clean[0].toUpperCase() + clean.substring(1);
  }

  Future<void> _doSignOut() async {
    AppHaptics.selection();
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => AlertDialog(
        backgroundColor: _bg,
          shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _border),
        ),
        title: const EditableLabel(
          'profile.SignOutDialog',
          'Sign out?',
          style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
        ),
        content: const EditableLabel(
          'profile.SignOutDialog',
          'You will need to choose an account the next time you sign in.',
          style: TextStyle(color: _inkMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const EditableLabel(
              'profile.SignOutDialog',
              'Stay signed in',
              style: TextStyle(color: _inkMuted),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: _ink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const EditableLabel(
              'profile.SignOutDialog',
              'Sign out',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    const webClient =
        '1024709686012-h1h9glk84uti9cbqpht5d09igdqb8pgu.apps.googleusercontent.com';
    final google =
        GoogleSignIn(scopes: const ['email'], serverClientId: webClient);
    try {
      await google.disconnect();
    } catch (_) {}
    try {
      await google.signOut();
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    NotificationBanner.items.value = const [];
    AuthGate.askForAccount();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: isNormalProfile(context)
            ? const Color(0xFFDFE4E0)
            : _bg,
        body: const Center(
          child: AppThinkingLoader(
            label: 'Preparing…',
            state: OrbState.listening,
          ),
        ),
      );
    }

    if (ultraSimpleOn) {
      return UltraProfile(
        displayName: _nameController.text.trim().isEmpty
            ? 'Practitioner'
            : _nameController.text.trim(),
        photo: _photo,
        avatarUrl: _avatarUrl,
        soundOn: _soundOn,
        durationMinutes: _duration,
        durationText: _durationText,
        reminderText: _reminderText,
        memberSince: _memberSince,
        onEditName: _editName,
        onOpenPhotoChoices: _openPhotoChoices,
        onToggleSound: (v) async {
          AppHaptics.selection();
          setState(() => _soundOn = v);
          await _prefs.setString('nowssb_sound', v ? 'on' : 'off');
          AppHaptics.syncFromPrefs(_prefs);
        },
        onStepDuration: _stepDuration,
        onPickReminder: _pickReminder,
        onOpenShop: _openShop,
        onSignOut: _doSignOut,
      );
    }

    if (isNormalProfile(context)) {
      return NormalProfileReelBody(
        displayName: _nameController.text.trim().isEmpty
            ? 'Practitioner'
            : _nameController.text.trim(),
        photo: _photo,
        avatarUrl: _avatarUrl,
        soundOn: _soundOn,
        durationMinutes: _duration,
        durationText: _durationText,
        reminderText: _reminderText,
        memberSince: _memberSince,
        onEditName: _editName,
        onOpenPhotoChoices: _openPhotoChoices,
        onToggleSound: (v) async {
          AppHaptics.selection();
          setState(() => _soundOn = v);
          await _prefs.setString('nowssb_sound', v ? 'on' : 'off');
          AppHaptics.syncFromPrefs(_prefs);
        },
        onStepDuration: _stepDuration,
        onPickReminder: _pickReminder,
        onOpenShop: _openShop,
        onSignOut: _doSignOut,
      );
    }

    if (FashionTrendingScope.of(context)) {
      return ProfileTrendingBody(
        displayName: _nameController.text.trim().isEmpty
            ? 'Practitioner'
            : _nameController.text.trim(),
        reminderText: _reminderText,
        onEditName: _editName,
        onPickReminder: _pickReminder,
        fullProfile: (_) => const FashionTrendingScope(
          on: false,
          child: ProfileScreen(),
        ),
      );
    }

    return Theme(
      data: ThemeData.light(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.light(
          primary: _ink,
          onPrimary: Colors.white,
          surface: _bg,
          onSurface: _ink,
        ),
        splashFactory: NoSplash.splashFactory,
        textTheme:
            ThemeData.light().textTheme.apply(fontFamily: 'SF Pro Display'),
      ),
      child: Scaffold(
        key: const ValueKey('profile-white-scaffold'),
        backgroundColor: _bg,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              120 + MediaQuery.paddingOf(context).bottom,
            ),
            children: tabletPairs(
              context,
              idOf: (w) => w is LSection ? w.id : '',
              gap: 16,
              minWidth: 660,
              pairs: const [
                ('mind', 'quick'),
                ('week', 'earn'),
                ('prefs', 'shop'),
                ('account', 'signout'),
              ],
              layoutChildren(context, 'profile', [
                LSection('face', 'Profile', _headerAndIdentity()),
                LSection(
                  'mind',
                  'Practice mind',
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: ProfileMind(
                      onPractice: () => NavScope.goTo(context, 1),
                    ),
                  ),
                ),
                LSection('week', 'Week tracker', _weekTracker()),
                LSection('quick', 'Quick access', _quickAccess()),
                LSection('earn', 'Earn hub', _earnHub()),
                LSection('shop', 'Shop', _shop()),
                LSection('prefs', 'Preferences', _preferences()),
                LSection('account', 'Account', _account()),
                LSection('signout', 'Sign out', _signOut()),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerAndIdentity() {
    return ListenableBuilder(
      listenable:
          Listenable.merge([EconomyMirror.instance, PracticeProgress.instance]),
      builder: (context, _) {
        final coins = EconomyMirror.instance.coins;
        final streak = EconomyMirror.instance.live
            ? EconomyMirror.instance.streak
            : PracticeProgress.instance.streak;
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Clean minimal top bar
              Row(
                children: [
                  const Expanded(
                    child: EditableLabel(
                      'profile.ProfileScreen',
                      'Profile',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: _ink,
                      ),
                    ),
                  ),
                  _topIconButton(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Inbox',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const InboxScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _topIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AppSettingsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Clean white/soft identity card
              Container(
                key: const ValueKey('profile-identity-card'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          key: const ValueKey('profile-avatar-btn'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _openPhotoChoices,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _card,
                                  border: Border.all(color: _border),
                                ),
                                child: const UserAvatar(size: 64, openProfile: false),
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: _ink,
                                    shape: BoxShape.circle,
                                    border:
                                        Border.all(color: _surface, width: 2),
                                  ),
                                  child: const IconlyIcon(
                                    Icons.camera_alt_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                key: const ValueKey('profile-name-btn'),
                                onTap: _editName,
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _nameController.text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                          color: _ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const IconlyIcon(
                                      Icons.edit_outlined,
                                      size: 15,
                                      color: _inkFaint,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_planName  ·  $coins coins  ·  $streak day streak',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _inkMuted,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _pillButton(
                            label: 'Practise now',
                            filled: true,
                            onTap: () {
                              AppHaptics.selection();
                              NavScope.goTo(context, 1);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _pillButton(
                            label: 'Edit name',
                            filled: false,
                            onTap: _editName,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _topIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) =>
      Tooltip(
        message: tooltip,
        child: Material(
          color: _surface,
          shape: const CircleBorder(side: BorderSide(color: _border)),
          child: InkWell(
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: IconlyIcon(icon, size: 20, color: _ink),
            ),
          ),
        ),
      );

  Widget _pillButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) =>
      Material(
        color: filled ? _ink : _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: filled ? BorderSide.none : const BorderSide(color: _border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: filled ? Colors.white : _ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _weekTracker() {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return ListenableBuilder(
      listenable: PracticeProgress.instance,
      builder: (context, _) {
        final week = PracticeProgress.instance.thisWeekDays;
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle('This week'),
              Container(
                key: const ValueKey('profile-week-tracker'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: List.generate(7, (i) {
                    final done = week[i].done;
                    final future = week[i].isFuture;
                    final isToday = week[i].isToday;
                    final bg = isToday
                        ? _ink
                        : (future ? _pillBg : _card);
                    final letterColor = isToday
                        ? Colors.white
                        : (future ? _inkFaint : _ink);
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i == 6 ? 0 : 6),
                        child: TabletAspectRatio(
                          aspectRatio: 1,
                          child: AnimatedContainer(
                            key: ValueKey('profile-week-day-$i'),
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isToday
                                    ? _ink
                                    : (done ? _ink : _borderSoft),
                                width: done && !isToday ? 1.2 : 1,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      letters[i],
                                      style: TextStyle(
                                        fontFamily: _mono,
                                        fontSize: 13,
                                        fontWeight: isToday
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: letterColor,
                                      ),
                                    ),
                                  ),
                                ),
                                if (done)
                                  Positioned(
                                    top: 3,
                                    right: 3,
                                    child: MediaQuery.withNoTextScaling(
                                      child: IconlyIcon(
                                        Icons.check_rounded,
                                        size: 10,
                                        color: isToday ? Colors.white : _ink,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickAccess() {
    final items = <(String, IconData, VoidCallback)>[
      (
        'Practice',
        Icons.graphic_eq_rounded,
        () => NavScope.goTo(context, 1),
      ),
      (
        'Saved',
        Icons.bookmark_border_rounded,
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SavedWordsScreen()),
        ),
      ),
      (
        'Inbox',
        Icons.mail_outline_rounded,
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const InboxScreen()),
        ),
      ),
      (
        'Weather',
        Icons.cloud_outlined,
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const WeatherScreen()),
        ),
      ),
      (
        'Settings',
        Icons.tune_rounded,
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AppSettingsScreen()),
        ),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle('Quick Access'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == items.length - 1 ? 0 : 8),
                      child: Material(
                        color: _card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: _borderSoft),
                        ),
                        child: InkWell(
                          onTap: () {
                            AppHaptics.selection();
                            items[i].$3();
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 13,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _surface,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: IconlyIcon(items[i].$2, size: 18, color: _ink),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  items[i].$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: _ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

  Widget _earnHub() {
    return ListenableBuilder(
      listenable:
          Listenable.merge([EconomyMirror.instance, EarnWallet.instance]),
      builder: (context, _) {
        final live = EconomyMirror.instance.live;
        final code = EconomyMirror.instance.code.isNotEmpty
            ? EconomyMirror.instance.code
            : (EarnWallet.instance.code.isNotEmpty
                ? EarnWallet.instance.code
                : '—');
        final refs = EconomyMirror.instance.paidReferrals;
        final wordsSold = EconomyMirror.instance.wordsSold;
        final rawTier = live ? EconomyMirror.instance.sellerTier : '';
        final tierSpec = earnTierSpecFor(title: rawTier, wordsSold: wordsSold);
        final earned = live ? EconomyMirror.instance.lifetimeCents : 0;

        return Container(
          key: const ValueKey('profile-earn-pane'),
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PROGRAMS',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            color: _inkFaint,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'NowssB Earn',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: _ink,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: InkWell(
                      key: const ValueKey('profile-earn-rank-progress-btn'),
                      onTap: () => showEarnTierProgressSheet(
                        context,
                        wordsSold: wordsSold,
                        paidReferrals: refs,
                        currentTierTitle: tierSpec.title,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        child: Text(
                          'Rank',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: _card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: const BorderSide(color: _border),
                    ),
                    child: InkWell(
                      onTap: () {
                        AppHaptics.selection();
                        Programmes.open(context, Programme.earn);
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        child: Text(
                          'Open',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _earnTile(
                key: const ValueKey('profile-earn-member-tile'),
                leading: AnimatedEarnTierSvg(
                  tier: tierSpec,
                  size: 62,
                  borderRadius: 13,
                ),
                badge: EarnVerificationBadgeSvg(tier: tierSpec, size: 17),
                eyebrow: code == '—'
                    ? 'EARN · $refs PAID REFERRALS'
                    : 'EARN · $code · $refs PAID',
                title: tierSpec.title,
                subtitle: 'Open NowssB Earn',
                onTap: () => showEarnTierProgressSheet(
                  context,
                  wordsSold: wordsSold,
                  paidReferrals: refs,
                  currentTierTitle: tierSpec.title,
                ),
              ),
              const SizedBox(height: 10),
              _earnTile(
                key: const ValueKey('profile-earn-coins-tile'),
                leading: const AnimatedEarnCoinsSvg(
                  size: 62,
                  borderRadius: 13,
                ),
                eyebrow: 'EARNINGS',
                title: live ? FxBook.instance.formatCents(earned) : 'Sign in',
                subtitle: 'Sales and referrals',
                onTap: () {
                  AppHaptics.selection();
                  Programmes.open(context, Programme.earnings);
                },
              ),
              if (live &&
                  NwsbFirebase.ready &&
                  FirebaseAuth.instance.currentUser != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _earnLink(
                        'Your details',
                        YourDetailsPage(
                          uid: FirebaseAuth.instance.currentUser!.uid,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _earnLink(
                        'Bank / payout details',
                        const PayoutDetailsPage(),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _earnTile({
    Key? key,
    required Widget leading,
    Widget? badge,
    required String eyebrow,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      Material(
        key: key,
        color: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _borderSoft),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        eyebrow,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.9,
                          color: _inkFaint,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                title,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 6),
                            badge,
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: _surface,
                    shape: BoxShape.circle,
                  ),
                  child: const IconlyIcon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _earnLink(String label, Widget page) => Material(
        color: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _border),
        ),
        child: InkWell(
          onTap: () {
            AppHaptics.selection();
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page));
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: EditableLabel(
                  'profile.ProfileScreen',
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _shop() => ListenableBuilder(
        listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
        builder: (context, _) => _sectionCard('Shop & Orders', [
          _navRow(
            icon: Icons.shopping_bag_outlined,
            label: 'Cart',
            count: '${CartBag.instance.cartCount}',
            onTap: () => _openShop('Cart'),
          ),
          _navRow(
            icon: Icons.favorite_border_rounded,
            label: 'Wishlist',
            count: '${CartBag.instance.wishCount}',
            onTap: () => _openShop('Wishlist'),
          ),
          _navRow(
            icon: Icons.receipt_long_outlined,
            label: 'Orders',
            count: '${Entitlements.instance.owned.length}',
            onTap: () => _openShop('Orders'),
          ),
        ]),
      );

  Widget _preferences() => _sectionCard('Preferences', [
        _listRow(
          'Sound Feedback',
          trailing: ToggleSwitch(
            value: _soundOn,
            onChanged: (v) async {
              AppHaptics.selection();
              setState(() => _soundOn = v);
              await _prefs.setString('nowssb_sound', v ? 'on' : 'off');
              AppHaptics.syncFromPrefs(_prefs);
            },
          ),
        ),
        _listRow(
          'Practice Duration',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _stepBtn(Icons.remove_rounded, () => _stepDuration(-15)),
              const SizedBox(width: 10),
              SizedBox(
                width: 68,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _durationText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: _mono,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: _ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _stepBtn(Icons.add_rounded, () => _stepDuration(15)),
            ],
          ),
        ),
        _listRow(
          'Daily Reminder',
          trailing: Material(
            color: _card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: const BorderSide(color: _border),
            ),
            child: InkWell(
              onTap: _pickReminder,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Text(
                  _reminderText,
                  style: const TextStyle(
                    fontFamily: _mono,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: _ink,
                  ),
                ),
              ),
            ),
          ),
        ),
        _listRow(
          'App Version',
          muted: true,
          trailing: const EditableLabel(
            'profile.ProfileScreen',
            'Build ${NwsbAppUpdate.currentBuild}',
            style: TextStyle(fontSize: 13, color: _inkFaint),
          ),
        ),
      ]);

  Widget _account() => ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (context, _) => _sectionCard('Account', [
          _listRow(
            'Member Since',
            trailing: Text(
              _memberSince,
              style: const TextStyle(fontSize: 13.5, color: _inkMuted),
            ),
          ),
          _listRow(
            'Current Plan',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _planName,
                  style: const TextStyle(fontSize: 13.5, color: _inkMuted),
                ),
                const SizedBox(width: 10),
                Material(
                  color: _ink,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: () {
                      AppHaptics.selection();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SubscriptionScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: EditableLabel(
                        'profile.ProfileScreen',
                        'Upgrade',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
      );

  Widget _signOut() => Container(
        key: const ValueKey('profile-sign-out'),
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _doSignOut,
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: EditableLabel(
                  'profile.ProfileScreen',
                  'Sign Out',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: _ink,
          ),
        ),
      );

  Widget _sectionCard(String title, List<Widget> rows) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionTitle(title),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: _borderSoft,
                        indent: 14,
                        endIndent: 14,
                      ),
                    rows[i],
                  ],
                ],
              ),
            ),
          ],
        ),
      );

  Widget _listRow(
    String label, {
    required Widget trailing,
    bool muted = false,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: EditableLabel(
                'profile.ProfileScreen',
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: muted ? _inkMuted : _ink,
                ),
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      );

  Widget _navRow({
    required IconData icon,
    required String label,
    required String count,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderSoft),
                ),
                child: IconlyIcon(icon, size: 17, color: _ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EditableLabel(
                  'profile.ProfileScreen',
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: _ink,
                  ),
                ),
              ),
              Text(
                count,
                style: const TextStyle(
                  fontFamily: _mono,
                  fontSize: 13,
                  color: _inkMuted,
                ),
              ),
              const SizedBox(width: 6),
              const IconlyIcon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _inkFaint,
              ),
            ],
          ),
        ),
      );

  Widget _stepBtn(IconData icon, VoidCallback onTap) => Material(
        color: _card,
        shape: const CircleBorder(side: BorderSide(color: _border)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 30,
            height: 30,
            child: IconlyIcon(icon, size: 16, color: _ink),
          ),
        ),
      );
}

class ToggleSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const ToggleSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? _ink : const Color(0xFFD5D7DE),
            borderRadius: BorderRadius.circular(999),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
