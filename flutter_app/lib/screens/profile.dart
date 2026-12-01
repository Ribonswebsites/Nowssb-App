import 'profile_mind.dart';
import '../shell/tablet.dart';
import '../widgets/restyle_kit.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../features/account/complete_profile_page.dart';
import '../features/account/payout_details_page.dart';
import '../widgets/hero_glass.dart';
import '../widgets/swipe_away.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../app_update.dart';
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../data/firebase.dart';
import '../data/settings.dart';
import '../data/app_haptics.dart';
import '../widgets/user_avatar.dart';

import '../data/cart_bag.dart';
import '../data/content.dart';
import '../data/entitlements.dart';
import 'store/cart_pages.dart';
import '../data/earn_wallet.dart';
import '../features/bazaar/bazaar_screen.dart';
import '../features/circle/circle_screen.dart';
import '../features/earn/earnings_screen.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/economy_theme.dart';
import '../features/economy/money.dart';
import '../data/phone_notifications.dart';
import '../data/practice_progress.dart';
import '../shell/nav_shell.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../widgets/app_thinking_loader.dart';
import 'app_settings.dart';
import 'auth_gate.dart';
import 'saved_words.dart';
import 'sound_library.dart';
import '../features/notifications/inbox_screen.dart';
import '../features/notifications/notif_prefs.dart';
import '../features/notifications/notif_scheduler.dart';
import 'quick_access.dart';
import 'store.dart';
import 'subscription.dart';
import '../admin/template/editable.dart';
import '../admin/layout/layout_sections.dart';
import '../features/programs/program_router.dart';
import '../widgets/course_face.dart';
import '../widgets/routine_deck.dart';

const _accent = Color(0xFFE3BD7D);
const _text = Color(0xFFF5F5F3);
const _dim = Color(0xFF8C8C8C);
const _faint = Color(0xFF565656);
const _border = Color(0x24FFFFFF);
const _borderSoft = Color(0x14FFFFFF);
const _surface = Color(0x14FFFFFF);
const _mono = 'Roboto Mono';

/// Same prebuilt banner library as `nowssb-nm.js` `NWSB_BANNERS`.
const kNwsbBanners = <String>[
  'https://media.nowssb.com/migrated-images/fc3d4da65185cd05_grok_image_1782591933705_qq3l9g.jpg',
  'https://media.nowssb.com/migrated-images/b0311b51f4665417_grok_image_1782591857840_tbznap.jpg',
  'https://media.nowssb.com/migrated-images/e5c7f3703725755d_grok_image_1782592051446_womamz.jpg',
  'https://media.nowssb.com/migrated-images/df58ad45365e63d0_grok_image_1782591669371_kqnaf9.jpg',
  'https://media.nowssb.com/migrated-images/89c64c87db948180_grok_image_1782591627828_lmde11.jpg',
  'https://media.nowssb.com/migrated-images/517802ba6a6c3a6c_grok_image_1782591559591_yxgud5.jpg',
  'https://media.nowssb.com/migrated-images/671fd0928171078a_grok_image_1782591561380_ytpn3b.jpg',
  'https://media.nowssb.com/migrated-images/58d0a40a97d4a693_grok_image_1782591732123_epmpiu.jpg',
];

const kPrebuiltAvatars = <String>[
  'https://media.nowssb.com/migrated-images/1590b73b14f17aee_image-131_jyrnhx.jpg',
  'https://media.nowssb.com/migrated-images/17587b3f27c8e7d8_image-135_hziacn.jpg',
  'https://media.nowssb.com/migrated-images/f681259af0c4f876_image-92_rfnjut.jpg',
  'https://media.nowssb.com/migrated-images/9147b52d3315a74e_image-190_jqulqk.jpg',
  'https://media.nowssb.com/migrated-images/6d0c1f1bf3f99533_image-240_wxgthb.jpg',
  'https://media.nowssb.com/migrated-images/22b21387760ef082_image-156_awwho5.jpg',
  'https://media.nowssb.com/migrated-images/8c19d1f70b15463a_image-162_vl3unq.jpg',
  'https://media.nowssb.com/migrated-images/fd4c15348fdba199_image-167_qbyiji.jpg',
];

const kDefaultAvatar =
    'https://media.nowssb.com/migrated-images/1590b73b14f17aee_image-131_jyrnhx.jpg';


/// Account / settings Profile — the only profile page.
///
/// Shows avatar, Quick Access, Shop, Preferences. The Progress teaser opens
/// Progress as a pushed route; this widget must never return Progress as its
/// own body (that made Profile and Progress feel identical).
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
  String? _bannerUrl;
  String? _avatarUrl;
  bool _soundOn = true;
  int _duration = 15;
  TimeOfDay _reminder = const TimeOfDay(hour: 7, minute: 0);
  bool _loading = true;
  bool _recentOpen = false;
  int _face = 0;
  int _chip = 0;
  int _prog = 0;
  String? _bannerPath;
  String _toast = '';
  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    PracticeProgress.instance.addListener(_onLiveProgress);
    PracticeProgress.instance.start();
    _load();
  }

  void _handleBack() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    // Profile is a bottom-nav root — go to Connect home.
    NavScope.goTo(context, 0);
  }

  void _openQuick(String name) {
    switch (name) {
      case 'Sessions':
        // Practice is a bottom-nav root — switch tab, don't push a copy.
        NavScope.goTo(context, 1);
      case 'Saved':
      case 'Liked':
        // The words saved with the heart in the player.
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedWordsScreen()));
      case 'Journal':
        // Journal is account activity — the one inbox (messages, request
        // replies, purchases, rewards), not the My Progress orb screen.
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InboxScreen()));
      case 'Settings':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
      default:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
    }
  }

  void _openShop(String label) {
    switch (label) {
      case 'Cart':
      case 'Orders':
      case 'Order history':
        // The bag, with "Your purchases" (server-confirmed) under it.
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartPage()));
      case 'Wishlist':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WishlistPage()));
      default:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoreScreen()));
    }
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    final savedName = _prefs.getString('nowssb_name');
    final accountName = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser?.displayName?.trim() : null;
    _nameController.text = savedName?.trim().isNotEmpty == true ? savedName! : (accountName?.isNotEmpty == true ? accountName! : 'Practitioner');
    _soundOn = _prefs.getString('nowssb_sound') != 'off';
    // Practice duration is the player's sleep timer (Settings), so the
    // player really stops after it. 0 = no limit.
    _duration = math.max(0, _durationSteps.indexOf(Settings.instance.sleepTimer)) * 15;
    final savedTime = _prefs.getString('nowssb_reminder');
    if (savedTime != null && savedTime.contains(':')) {
      final parts = savedTime.split(':');
      _reminder = TimeOfDay(hour: int.tryParse(parts[0]) ?? 7, minute: int.tryParse(parts[1]) ?? 0);
    }
    _bannerUrl = _prefs.getString('nwsb_local_banner');
    final bannerPath = _prefs.getString('nwsb_banner_path');
    if (bannerPath != null && File(bannerPath).existsSync()) _bannerPath = bannerPath;
    _avatarUrl = _prefs.getString('nwsb_local_photo');
    final localPath = _prefs.getString('nwsb_photo_path');
    if (localPath != null && File(localPath).existsSync()) _photo = File(localPath);
    ProfilePhoto.instance.bind(
      path: _photo?.path,
      url: (_avatarUrl != null && _avatarUrl!.startsWith('http')) ? _avatarUrl : null,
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

  String get _reminderText => '${_reminder.hour.toString().padLeft(2, '0')}:${_reminder.minute.toString().padLeft(2, '0')}';

  void _showToast(String message) {
    _toast = message;
    _toastEntry?.remove();
    final overlay = Overlay.of(context);
    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: 26,
        right: 26,
        bottom: 26,
        child: SwipeAway(
          onDismissed: () {
            _toastEntry?.remove();
            _toastEntry = null;
          },
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: GlassCard(
                radius: 999,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Text(_toast, style: const TextStyle(fontSize: 13, color: _text)),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_toastEntry!);
    final mine = _toastEntry;
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (_toastEntry != mine) return; // swiped away or replaced already
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  Future<void> _editName() async {
    final controller = TextEditingController(text: _nameController.text);
    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withOpacity(.72),
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF101012),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: _borderSoft)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [TextField(
            controller: controller,
            autofocus: true,
            maxLength: 32,
            style: const TextStyle(color: _text, fontSize: 18),
            decoration: const InputDecoration(
              labelText: 'Your name',
              labelStyle: TextStyle(color: _dim),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _border)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _accent)),
            ),
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => Navigator.pop(context, controller.text),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: _dim))),
            TextButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Save', style: TextStyle(color: _accent))),
          ]),
          ]),
        ),
      ),
    );
    if (result == null || !mounted) return;
    final value = result.trim().isEmpty ? 'Practitioner' : result.trim();
    _nameController.text = value;
    await _prefs.setString('nowssb_name', value);
    if (!mounted) return;
    setState(() {});
    await _saveAccountName(value);
  }

  /// The name is the account's: Firebase displayName, users/{uid} and the
  /// public profile (website Discover) all get it.
  Future<void> _saveAccountName(String value) async {
    if (!NwsbFirebase.ready) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    try {
      await user.updateDisplayName(value);
      final db = FirebaseFirestore.instance;
      await db.doc('users/${user.uid}').set({'displayName': value}, SetOptions(merge: true));
      await db.doc('publicProfiles/${user.uid}').set({'uid': user.uid, 'displayName': value, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('NowssB profile name: $e');
      if (mounted) _showToast('Saved on this phone. Your account name will update when you are online.');
    }
  }

  static const _durationSteps = ['Off', '15 Min', '30 Min', '45 Min', '1 Hour'];
  String get _durationText => _duration == 0 ? 'No limit' : '$_duration min';
  Future<void> _stepDuration(int by) async {
    final v = (_duration + by).clamp(0, 60).toInt();
    if (!mounted) return;
    setState(() => _duration = v);
    await Settings.instance.setSleepTimer(_durationSteps[v ~/ 15]);
  }

  /// Cloudflare Pages function that signs a one-time R2 PUT for this user's avatar.
  static const _kAvatarUploadUrl = 'https://nowssb.com/api/account/upload-url';

  String _imageContentType(String path) {
    final dot = path.lastIndexOf('.');
    final e = (dot < 0 || dot < path.lastIndexOf('/')) ? '' : path.substring(dot + 1).toLowerCase();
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
    final e = (dot < 0 || dot < path.lastIndexOf('/')) ? '' : path.substring(dot + 1).toLowerCase();
    if (e == 'png' || e == 'webp' || e == 'jpg' || e == 'jpeg') {
      return e == 'jpeg' ? 'jpg' : e;
    }
    if (contentType == 'image/png') return 'png';
    if (contentType == 'image/webp') return 'webp';
    return 'jpg';
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF00A0A0C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('Choose from gallery', style: TextStyle(color: _text)), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
            ListTile(title: const Text('Take a photo', style: TextStyle(color: _text)), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null || !mounted) return;
    final local = File(picked.path);
    setState(() => _photo = local);
    await _prefs.setString('nwsb_photo_path', local.path);
    await ProfilePhoto.instance.setLocalFile(local.path, writePrefs: false);
    _showToast('Profile photo set');
    await _persistPhoto(local);
  }

  /// Upload the picked file to R2, then remember the public URL locally and on the account.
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
      if (res.statusCode != 200 || data['uploadUrl'] is! String || data['publicUrl'] is! String) {
        throw Exception(data['error'] ?? 'Please try again in a moment.');
      }
      // Content-Type (and Content-Length from the body) were signed into uploadUrl.
      final put = await http
          .put(
            Uri.parse(data['uploadUrl'] as String),
            headers: {'Content-Type': contentType},
            body: bytes,
          )
          .timeout(const Duration(minutes: 2));
      if (!mounted) return;
      if (put.statusCode < 200 || put.statusCode >= 300) {
        throw Exception('Could not store the photo (${put.statusCode}).');
      }
      final publicUrl = data['publicUrl'] as String;
      await _prefs.setString('nwsb_local_photo', publicUrl);
      if (!mounted) return;
      setState(() {
        _avatarUrl = publicUrl;
        // Keep the local File preview until the next load; network URL is the source of truth.
      });
      await ProfilePhoto.instance.setNetworkUrl(publicUrl, writePrefs: false);
      // Keep showing the local file until the next load; bind path back.
      if (_photo != null) ProfilePhoto.instance.bind(path: _photo!.path, url: publicUrl);
      await _writePhotoToAccount(user, publicUrl);
    } catch (e) {
      debugPrint('NowssB profile photo upload: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save photo. ${e.toString().replaceFirst('Exception: ', '')}')),
        );
      }
    }
  }

  /// Remember the photo URL on the signed-in account (Auth + Firestore).
  Future<void> _writePhotoToAccount(User user, String publicUrl) async {
    try {
      await user.updatePhotoURL(publicUrl);
      final db = FirebaseFirestore.instance;
      await db.doc('users/${user.uid}').set({'photoURL': publicUrl}, SetOptions(merge: true));
      await db.doc('publicProfiles/${user.uid}').set({
        'uid': user.uid,
        'photoURL': publicUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('NowssB profile photo account write: $e');
      if (mounted) {
        _showToast('Saved on this phone. Your account photo will update when you are online.');
      }
    }
  }

  Future<void> _pickReminder() async {

    final value = await showTimePicker(
      context: context,
      initialTime: _reminder,
      builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.dark(primary: _accent)), child: child!),
    );
    if (value == null || !mounted) return;
    _reminder = value;
    await _prefs.setString('nowssb_reminder', _reminderText);
    // Re-plan the phone reminders so the new time is really used.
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

  void _onLiveProgress() { if (mounted) setState(() {}); }


  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: AppThinkingLoader(label: 'Preparing…', state: OrbState.listening),
        ),
      );
    }
    return PopScope(
      canPop: !_recentOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _recentOpen) setState(() => _recentOpen = false);
      },
      child: Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: _accent),
        splashFactory: NoSplash.splashFactory,
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'SF Pro Display'),
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
        children: [
          const Positioned.fill(child: _Background()),
          Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _GrainPainter()))),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: double.infinity),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 120 + MediaQuery.paddingOf(context).bottom),
                  // Server-driven order (Admin → UI Editor); bundled order by default.
      // Tablet: the sections two by two under the profile card.
      children: tabletPairs(context, idOf: (w) => w is LSection ? w.id : '', gap: 16, minWidth: 660, pairs: const [
        ('earn', 'progress'), ('mind', 'quick'), ('recent', 'week'), ('prefs', 'shop'), ('account', 'signout'),
      ], layoutChildren(context, 'profile', [
                    // Clear air under the tab card so it never touches the
                    // NowssB Earn wrapper below.
                    LSection('face', 'Profile', Padding(padding: const EdgeInsets.only(bottom: 24), child: _courseFace())),
                    LSection('earn', 'Earn hub', _earnHub()),
                    LSection('progress', 'Progress', _progress()),
                    LSection('mind', 'Practice mind', Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: ProfileMind(
                        onPractice: () => NavScope.goTo(context, 1),
                      ),
                    )),
                    LSection('quick', 'Quick access', _quickAccess()),
                    LSection('recent', 'Recent activity', _recentActivity()),
                    LSection('week', 'Week tracker', _weekTracker()),
                    LSection('prefs', 'Preferences', _preferences()),
                    LSection('shop', 'Shop', _shop()),
                    LSection('account', 'Account', _account()),
                    LSection('signout', 'Sign out', _signOut()),
                  ])),
                ),
              ),
            ),
          ),
            if (_recentOpen) _recentSheet(),
          ],
        ),
      ),
    ),
    );
  }

  Widget _courseFace() {
    return ListenableBuilder(
      listenable: Listenable.merge([EconomyMirror.instance, PracticeProgress.instance, CartBag.instance, Entitlements.instance]),
      builder: (context, _) {
        final banner = _bannerSrc;
        final photo = _photoSrc;
        final coins = EconomyMirror.instance.coins;
        final streak = EconomyMirror.instance.live ? EconomyMirror.instance.streak : PracticeProgress.instance.streak;
        final score = PracticeProgress.instance.totalSessions;
        final words = PracticeProgress.instance.uniqueWords;
        final cart = CartBag.instance.cartCount;
        final wish = CartBag.instance.wishCount;
        final orders = Entitlements.instance.owned.length;
        const rows = ['NowssB coins', 'Cart', 'Wishlist', 'Order history'];
        final counts = [coins, cart, wish, orders];
        final openers = <VoidCallback>[
          () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CircleScreen())),
          () => _openShop('Cart'),
          () => _openShop('Wishlist'),
          () => _openShop('Order history'),
        ];
        return CourseFace(
          avatar: _avatarBubble(),
          onAvatar: _openPhotoChoices,
          onBell: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InboxScreen())),
          segments: const ['You', 'Progress'],
          segment: _face,
          onSegment: (i) => setState(() => _face = i),
          image: banner,
          title: _nameController.text,
          meta: 'NowssB coins $coins   ·   Streak $streak   ·   Score $score',
          foot: 'Continue',
          indexLabel: '${_chip.clamp(0, rows.length - 1) + 1} of ${rows.length}',
          onContinue: () => NavScope.goTo(context, 1),
          onImage: _openBannerChoices,
          chips: [
            for (var i = 0; i < rows.length; i++) CourseChip(rows[i], counts[i]),
          ],
          chip: _chip.clamp(0, rows.length - 1),
          onChip: (i) => setState(() => _chip = i),
          rowTitle: rows[_chip.clamp(0, rows.length - 1)],
          rowMeta: '${counts[_chip.clamp(0, rows.length - 1)]}',
          rowImage: photo,
          rowCircle: true,
          onRowImage: _openPhotoChoices,
          onRow: openers[_chip.clamp(0, rows.length - 1)],
          rowCard: _ProfileTabCard(
            index: _chip.clamp(0, rows.length - 1),
            spec: _kProfileTabs[_chip.clamp(0, rows.length - 1)],
            count: counts[_chip.clamp(0, rows.length - 1)],
            onTap: openers[_chip.clamp(0, rows.length - 1)],
          ),
          instead: _face == 1 ? _progressCard(streak: streak, score: score, words: words, coins: coins, photo: photo) : null,
        );
      },
    );
  }

  String get _bannerSrc {
    if (_bannerPath != null && File(_bannerPath!).existsSync()) return 'file:$_bannerPath';
    if (_bannerUrl != null && _bannerUrl!.startsWith('http')) return _bannerUrl!;
    return kNwsbBanners.first;
  }

  String get _photoSrc {
    if (_photo != null) return 'file:${_photo!.path}';
    if (_avatarUrl != null && _avatarUrl!.startsWith('http')) return _avatarUrl!;
    return 'asset:$kDefaultAvatarAsset';
  }

  Widget _progressCard({required int streak, required int score, required int words, required int coins, required String photo}) {
    const arts = ['assets/rails/02.png', 'assets/rails/04.png', 'assets/rails/06.png', 'assets/rails/08.png'];
    final slides = [
      (title: '$streak day streak', meta: 'One sit a day keeps the circle.', art: arts[0]),
      (title: '$score sessions', meta: 'Sessions you have finished.', art: arts[1]),
      (title: '$words words', meta: 'Different words you have practiced.', art: arts[2]),
      (title: '$coins coins', meta: 'NowssB coins on this account.', art: photo),
    ];
    final i = _prog.clamp(0, slides.length - 1);
    final slide = slides[i];
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: 420,
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0x55FFFFFF)),
          ),
          child: Column(
            children: [
              Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x88FFFFFF), width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: slide.art.startsWith('http') || slide.art.startsWith('file:')
                    ? (slide.art.startsWith('file:')
                        ? Image.file(File(slide.art.substring(5)), fit: BoxFit.cover)
                        : CachedNetworkImage(imageUrl: slide.art, fit: BoxFit.cover))
                    : Image.asset(slide.art, fit: BoxFit.cover),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: BoxDecoration(
                    color: const Color(0x22FFFFFF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x44FFFFFF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(slide.title, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.05)),
                      const SizedBox(height: 8),
                      Text(slide.meta, style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 14, height: 1.35)),
                      const Spacer(),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _prog = i == 0 ? 0 : i - 1),
                            child: Text('Back', style: TextStyle(color: i == 0 ? Colors.white38 : Colors.white, fontWeight: FontWeight.w600)),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              if (i >= slides.length - 1) {
                                NavScope.goTo(context, 1);
                              } else {
                                setState(() => _prog = i + 1);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0x88FFFFFF)),
                              ),
                              child: Text(i >= slides.length - 1 ? 'Practice' : 'Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox.shrink(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarBubble() {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          UserAvatar(
            key: const ValueKey('profile-avatar'),
            size: 52,
            openProfile: false,
            onTap: _openPhotoChoices,
            semanticLabel: 'Change profile photo',
            backgroundColor: Colors.white,
            border: Border.all(color: Colors.white, width: 2),
          ),
          const Positioned(
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(Icons.photo_camera_outlined, size: 12, color: Colors.black),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: kNwsbBanners.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: tabletColumnsOf(context, phone: 2, minTile: 220, max: 3), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.5),
      itemBuilder: (_, i) {
        final url = kNwsbBanners[i];
        final on = url == _bannerUrl;
        return GestureDetector(
          onTap: () async {
            await _prefs.setString('nwsb_local_banner', url);
            if (!mounted) return;
            setState(() => _bannerUrl = url);
            _showToast('Banner updated');
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: on ? Colors.white : const Color(0x33FFFFFF), width: on ? 2 : 1),
              image: DecorationImage(image: CachedNetworkImageProvider(url), fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }

  void _openBannerTab() => setState(() => _face = 1);

  Future<void> _openPhotoChoices() => _openChooser(
        title: 'Profile photo',
        preview: _photoSrc,
        circle: true,
        prebuiltLabel: 'Prebuilt avatars',
        prebuiltSub: 'The eight NowssB faces',
        onPrebuilt: _openPrebuiltAvatars,
        onPhone: _pickPhoto,
      );

  Future<void> _openBannerChoices() => _openChooser(
        title: 'Banner',
        preview: _bannerSrc,
        circle: false,
        prebuiltLabel: 'Prebuilt banners',
        prebuiltSub: 'The banners from the website',
        onPrebuilt: _openPrebuiltBanners,
        onPhone: _pickBannerPhoto,
      );

  Future<void> _openChooser({
    required String title,
    required String preview,
    required bool circle,
    required String prebuiltLabel,
    required String prebuiltSub,
    required Future<void> Function() onPrebuilt,
    required Future<void> Function() onPhone,
  }) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF0101014),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(circle ? 80 : 18),
                child: SizedBox(
                  width: circle ? 96 : double.infinity,
                  height: circle ? 96 : 120,
                  child: preview.startsWith('file:')
                      ? Image.file(File(preview.substring(5)), fit: BoxFit.cover)
                      : preview.startsWith('asset:')
                          ? Image.asset(preview.substring(6), fit: BoxFit.cover)
                          : CachedNetworkImage(imageUrl: preview, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ListTile(
                title: Text(prebuiltLabel, style: const TextStyle(color: Colors.white)),
                subtitle: Text(prebuiltSub, style: const TextStyle(color: Color(0x99FFFFFF))),
                onTap: () => Navigator.pop(ctx, 'prebuilt'),
              ),
              ListTile(
                title: const Text('From your phone', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Gallery or camera', style: TextStyle(color: Color(0x99FFFFFF))),
                onTap: () => Navigator.pop(ctx, 'phone'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'phone') {
      await onPhone();
    } else {
      await onPrebuilt();
    }
  }

  Future<void> _pickBannerPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF00A0A0C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('Choose from gallery', style: TextStyle(color: _text)), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
            ListTile(title: const Text('Take a photo', style: TextStyle(color: _text)), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null || !mounted) return;
    await _prefs.setString('nwsb_banner_path', picked.path);
    setState(() => _bannerPath = picked.path);
    _showToast('Banner updated');
  }

  Future<void> _openPrebuiltBanners() async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF0101014),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: kNwsbBanners.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: tabletColumnsOf(ctx, phone: 2, minTile: 200, max: 3), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.6),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.pop(ctx, kNwsbBanners[i]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CachedNetworkImage(imageUrl: kNwsbBanners[i], fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      ),
    );
    if (url == null || !mounted) return;
    await _prefs.setString('nwsb_local_banner', url);
    await _prefs.remove('nwsb_banner_path');
    setState(() {
      _bannerUrl = url;
      _bannerPath = null;
    });
    _showToast('Banner updated');
  }

  Future<void> _openPrebuiltAvatars() async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF2161024),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: kPrebuiltAvatars.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: tabletColumnsOf(ctx, phone: 4, minTile: 96, max: 6), mainAxisSpacing: 12, crossAxisSpacing: 12),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.pop(ctx, kPrebuiltAvatars[i]),
              child: ClipOval(child: CachedNetworkImage(imageUrl: kPrebuiltAvatars[i], fit: BoxFit.cover)),
            ),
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

  Widget _banner() {
    final banner = _bannerUrl;
    return Container(
        height: 150,
        margin: const EdgeInsets.only(top: 20, bottom: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: const Border.fromBorderSide(BorderSide(color: _borderSoft)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (banner != null && banner.startsWith('http'))
              CachedNetworkImage(imageUrl: banner, fit: BoxFit.cover)
            else
              EditableImage.asset('assets/profile_source/img-banner.png', fit: BoxFit.cover, slot: 'profile.ProfileScreen'),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withOpacity(.02), Colors.black.withOpacity(.28), Colors.black.withOpacity(.82)]))),
            Positioned(top: 14, left: 14, child: _circleButton(asset: 'assets/icons/icon_01.svg', onTap: _handleBack)),
            Positioned(top: 14, right: 14, child: _circleButton(asset: 'assets/icons/icon_26.svg', onTap: _pickBanner)),
            const Positioned(left: 22, right: 22, bottom: 24, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [EditableLabel('profile.ProfileScreen', 'My Profile', style: TextStyle(fontSize: 34, height: 1, fontWeight: FontWeight.w500, letterSpacing: -1.2, color: Colors.white)), SizedBox(height: 7), EditableLabel('profile.ProfileScreen', 'YOUR PERSONAL SPACE', style: TextStyle(fontSize: 10, letterSpacing: 1.8, color: Color(0x9EFFFFFF)))])),
          ],
        ),
      );
  }

  Future<void> _pickBanner() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: const Color(0xF00A0A0C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const EditableLabel('profile.ProfileScreen', 'Choose a banner', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              const EditableLabel('profile.ProfileScreen', 'Same prebuilt library as the website profile.', style: TextStyle(fontSize: 12, color: _dim)),
              const SizedBox(height: 14),
              SizedBox(
                height: 210,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.7),
                  itemCount: kNwsbBanners.length,
                  itemBuilder: (_, i) {
                    final url = kNwsbBanners[i];
                    final on = url == _bannerUrl;
                    return InkWell(
                      onTap: () => Navigator.pop(ctx, url),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: on ? _accent : _borderSoft, width: on ? 2 : 1),
                          image: DecorationImage(image: CachedNetworkImageProvider(url), fit: BoxFit.cover),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    await _prefs.setString('nwsb_local_banner', chosen);
    if (!mounted) return;
    setState(() => _bannerUrl = chosen);
    _showToast('Banner updated');
  }

  Widget _profileCard() => GlassCard(
        margin: const EdgeInsets.only(bottom: 34),
        radius: 22,
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: 138,
          child: Row(
            children: [
              SizedBox(
                width: 132,
                child: Stack(children: [
                  const Positioned.fill(child: ColoredBox(color: Color(0xFF0A0A0A))),
                  Positioned.fill(child: Transform.scale(scale: 1.16, child: Opacity(opacity: .98, child: EditableImage.asset('assets/profile_source/img-ring.png', fit: BoxFit.cover, alignment: const Alignment(.0, -.16), slot: 'profile.ProfileScreen')))),
                  Positioned(
                    top: 18,
                    right: 17,
                    child: UserAvatar(
                      size: 76,
                      openProfile: false,
                      onTap: _openPhotoChoices,
                      semanticLabel: 'Change profile photo',
                      backgroundColor: const Color(0xFF0A0A0A),
                      border: Border.all(color: const Color(0x99E8D5A3), width: 1.2),
                      shadows: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(2, 3))],
                    ),
                  ),
                  Positioned(right: 10, bottom: 8, child: _circleButton(asset: 'assets/icons/icon_02.svg', size: 28, onTap: _openPhotoChoices)),
                  const Positioned(left: 8, bottom: 10, child: Text('Set photo', style: TextStyle(color: _accent, fontSize: 11, fontWeight: FontWeight.w700))),
                ]),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const EditableLabel('profile.ProfileScreen', 'PRACTITIONER', style: TextStyle(fontSize: 11, letterSpacing: 2, color: _accent, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Row(children: [Flexible(child: Text(_nameController.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -.2))), const SizedBox(width: 8), InkWell(onTap: _editName, child: EditableSvg.asset('assets/icons/icon_03.svg', width: 13, height: 13, colorFilter: const ColorFilter.mode(_dim, BlendMode.srcIn), slot: 'profile.ProfileScreen'))]),
                    const SizedBox(height: 6),
                    const Flexible(child: EditableLabel('profile.ProfileScreen', 'Practicing daily, growing steadily.', maxLines: 2, style: TextStyle(fontSize: 12.5, height: 1.45, color: _dim))),
                    const SizedBox(height: 9),
                    ListenableBuilder(
                      listenable: EconomyMirror.instance,
                      builder: (context, _) {
                        final plan = _planName;
                        return Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5), decoration: BoxDecoration(color: const Color(0x08FFFFFF), border: const Border.fromBorderSide(BorderSide(color: _border)), borderRadius: BorderRadius.circular(999)), child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 6, height: 6, decoration: const BoxDecoration(color: _accent, shape: BoxShape.circle, boxShadow: [BoxShadow(color: _accent, blurRadius: 6)])), const SizedBox(width: 6), Text(plan == 'Free' ? 'Free Plan' : plan, style: const TextStyle(fontSize: 11.5, letterSpacing: .45))]));
                      },
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _scorePanel() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        EconomyMirror.instance,
        PracticeProgress.instance,
        CartBag.instance,
        Entitlements.instance,
      ]),
      builder: (context, _) {
        final live = EconomyMirror.instance.live;
        final coins = EconomyMirror.instance.coins;
        final streak = live ? EconomyMirror.instance.streak : PracticeProgress.instance.streak;
        final score = PracticeProgress.instance.totalSessions;
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 28),
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          child: Column(
            children: [
              Row(
                children: [
                  _scoreCell('NowssB coins', '$coins'),
                  _scoreCell('Streak', '$streak'),
                  _scoreCell('Score', '$score'),
                ],
              ),
              const SizedBox(height: 8),
              _shopRow('Cart', '${CartBag.instance.cartCount}', 26),
              _shopRow('Wishlist', '${CartBag.instance.wishCount}', 28),
              _shopRow('Order history', '${Entitlements.instance.owned.length}', 30),
            ],
          ),
        );
      },
    );
  }

  Widget _scoreCell(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontFamily: _mono, fontSize: 22, fontWeight: FontWeight.w600, color: _accent)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: _dim)),
          ],
        ),
      );

  String get _planName => EconomyMirror.instance.plan;

  Widget _earnHub() {
    return ListenableBuilder(
      listenable: Listenable.merge([EconomyMirror.instance, EarnWallet.instance]),
      builder: (context, _) {
    final live = EconomyMirror.instance.live;
    final coins = EconomyMirror.instance.coins;
    final streak = live ? EconomyMirror.instance.streak : PracticeProgress.instance.streak;
    final code = EconomyMirror.instance.code.isNotEmpty ? EconomyMirror.instance.code : (EarnWallet.instance.code.isNotEmpty ? EarnWallet.instance.code : '—');
    final refs = EconomyMirror.instance.paidReferrals;
    final tier = live ? EconomyMirror.instance.circleTier : 'Member';
    final earned = live ? EconomyMirror.instance.lifetimeCents : 0;
    // NowssB Earn in the liked pages' look: a badge-headed glass pane with
    // two black "NowssB Store" cards (member card, earnings).
    return KitPane(
      key: const ValueKey('profile-earn-pane'),
      margin: const EdgeInsets.only(bottom: 34),
      mark: NwsbMarks.earn,
      eyebrow: 'Programs',
      title: 'NowssB Earn',
      onHead: () => Programmes.open(context, Programme.earn),
      trailing: GlassPill(label: 'Open', onTap: () => Programmes.open(context, Programme.earn)),
      child: Column(children: [
        KitBlackCard(
          margin: EdgeInsets.zero,
          height: 120,
          art: Image.asset('assets/rails/member-card.png', fit: BoxFit.cover),
          eyebrow: code == '—' ? 'Earn · $refs paid referrals' : 'Earn · $code · $refs paid',
          title: tier,
          line: 'Open NowssB Earn',
          onTap: () => Programmes.open(context, Programme.earn),
        ),
        const SizedBox(height: 10),
        KitBlackCard(
          margin: EdgeInsets.zero,
          height: 120,
          art: Image.asset('assets/rails/earnings-02.jpg', fit: BoxFit.cover),
          eyebrow: 'Earnings',
          title: live ? FxBook.instance.formatCents(earned) : 'Sign in',
          line: 'Sales and referrals · Open',
          onTap: () => Programmes.open(context, Programme.earnings),
        ),
        if (live && NwsbFirebase.ready && FirebaseAuth.instance.currentUser != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _earnLink('Your details', YourDetailsPage(uid: FirebaseAuth.instance.currentUser!.uid))),
            const SizedBox(width: 10),
            Expanded(child: _earnLink('Bank / payout details', const PayoutDetailsPage())),
          ]),
        ],
      ]),
    );
      },
    );
  }

  Widget _earnLink(String label, Widget page) => InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: const Border.fromBorderSide(BorderSide(color: _border)),
          ),
          child: EditableLabel('profile.ProfileScreen', label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _text)),
        ),
      );

  Widget _progress() {

    return ListenableBuilder(
      listenable: Listenable.merge([PracticeProgress.instance, EconomyMirror.instance]),
      builder: (context, _) {
    final p = PracticeProgress.instance;
    return SectionBlock(
      title: 'Your Progress',
      child: InkWell(
        onTap: null,
        borderRadius: BorderRadius.circular(22),
        child: GlassCard(
          margin: const EdgeInsets.only(bottom: 0),
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: LayoutBuilder(builder: (context, box) {
            final coins = GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CircleScreen())),
              child: _TeaserStat(
                '${EconomyMirror.instance.coins}',
                'Coins',
                expanded: false,
                figure: CoinCount(
                  value: EconomyMirror.instance.coins,
                  style: const TextStyle(fontFamily: _mono, fontSize: 22, fontWeight: FontWeight.w600, height: 1, color: _text),
                ),
              ),
            );
            final streak = _TeaserStat('${p.streak}', 'Streak');
            final sessions = _TeaserStat('${p.totalSessions}', 'Sessions');
            final words = _TeaserStat('${p.uniqueWords}', 'Words');
            // B024: keep one row only while every label still renders at
            // 80% or more of full size; otherwise lay the same tiles 2x2.
            final ts = MediaQuery.textScalerOf(context);
            double tw(String t, TextStyle st) => (TextPainter(text: TextSpan(text: t, style: st), textDirection: TextDirection.ltr, textScaler: ts, maxLines: 1)..layout()).width;
            final coinW = 20 + math.max(_TeaserStat.labelWidth('Coins', ts), 50 + tw('${EconomyMirror.instance.coins}', _TeaserStat.valueStyle));
            final avail = box.maxWidth - 42; // chevron + gap
            final rowTile = (avail - coinW - 10 - 20) / 3 - 20;
            final need = [p.streak, p.totalSessions, p.uniqueWords].asMap().entries.map((e) {
              final l = const ['Streak', 'Sessions', 'Words'][e.key];
              return math.max(0.8 * _TeaserStat.labelWidth(l, ts), 0.8 * tw('${e.value}', _TeaserStat.valueStyle));
            }).reduce(math.max);
            final oneRow = rowTile >= need;
            final tiles = oneRow
                ? Row(children: [
                    coins,
                    const SizedBox(width: 10),
                    Expanded(child: Row(children: [streak, const SizedBox(width: 10), sessions, const SizedBox(width: 10), words])),
                  ])
                : Column(key: const ValueKey('stats-2x2'), children: [
                    IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: coins), const SizedBox(width: 10), streak])),
                    const SizedBox(height: 10),
                    IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [sessions, const SizedBox(width: 10), words])),
                  ]);
            return Row(
            children: [
              Expanded(child: tiles),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _borderSoft),
                  color: const Color(0x14FFFFFF),
                ),
                alignment: Alignment.center,
                child: _svgIcon('assets/icons/icon_16.svg', 14, _dim),
              ),
            ],
          );
          }),
        ),
      ),
    );
      },
    );
  }

  Widget _quickAccess() => SectionBlock(
        marginBottom: 38,
        title: 'Quick Access',
        trailing: _viewAll(icon: 'assets/icons/icon_05.svg', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuickAccessScreen()))),
        child: GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(children: List.generate(5, (i) {
            final names = ['Sessions', 'Saved', 'Liked', 'Journal', 'Settings'];
            return Expanded(child: Padding(padding: EdgeInsets.only(right: i == 4 ? 0 : 8), child: _quickItem(names[i], i + 6)));
          })),
        ),
      );

  Widget _quickItem(String name, int iconIndex) => InkWell(
        onTap: () => _openQuick(name),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(3, 14, 3, 11),
          decoration: BoxDecoration(color: const Color(0x0FFFFFFF), border: const Border.fromBorderSide(BorderSide(color: _borderSoft)), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: const Color(0x59000000), border: const Border.fromBorderSide(BorderSide(color: _borderSoft)), borderRadius: BorderRadius.circular(11)), child: Center(child: EditableSvg.asset('assets/icons/icon_${iconIndex.toString().padLeft(2, '0')}.svg', width: 16, height: 16, colorFilter: const ColorFilter.mode(_text, BlendMode.srcIn), slot: 'profile.ProfileScreen'))),
            const SizedBox(height: 8),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: _dim)),
          ]),
        ),
      );

  /// Human label for a coin-ledger reason. Never shows a raw key such as
  /// `act:open` to the user.
  static String coinReason(String r) {
    const acts = {
      'open': 'Opened the app', 'ring_listen': 'Practice Ring: listened', 'ring_say': 'Practice Ring: said it aloud',
      'ring_reflect': 'Practice Ring: saved or reflected', 'word_of_day': 'Word of the day', 'sound_bath': 'Sound Bath session',
      'pronounce80': 'Pronunciation score 80+', 'quote': 'Read the daily quote', 'read_meaning': 'Read a meaning to the end',
      'explore': 'Visited a program page', 'first_share': 'Shared a word', 'close_stage': 'Closed a stage',
      'profile_complete': 'Completed your profile', 'reminders_on': 'Turned on reminders', 'echo_first_post': 'First Echo Wall post',
      'feedback': 'Sent feedback', 'referral_welcome': 'Welcome gift (friend’s link)', 'referral_friend': 'A friend joined with your link',
    };
    if (r.startsWith('act:')) {
      final a = r.substring(4).split(':').first;
      return acts[a] ?? _humanize(a);
    }
    final k = r.split(':').first;
    const names = {
      'login': 'Daily sign-in', 'quest': 'Coins', 'scratch': 'Scratch card', 'checkout': 'Coins at checkout', 'checkout-release': 'Coins returned',
      'sale-coins': 'Sale coins', 'expired': 'Coins expired', 'gift': 'Coins', 'box': 'Coins', 'spin': 'Coins', 'season': 'Coins',
      'league': 'League reward', 'mastery': 'Mastery', 'practice': 'Practice', 'explore': 'Explored a page', 'coins-back': 'Coins back on a purchase',
      'streak': 'Streak reward', 'comeback': 'Welcome back reward', 'time': 'Practice time reward', 'draw': 'Lucky draw', 'ref': 'Friend invite',
    };
    for (final e in names.entries) {
      if (k.startsWith(e.key)) return e.value;
    }
    return r.isEmpty ? 'Coins' : _humanize(k);
  }

  static String _humanize(String key) {
    final words = key.replaceAll(RegExp(r'[_\-.:]+'), ' ').trim();
    if (words.isEmpty) return 'Coins';
    return words[0].toUpperCase() + words.substring(1);
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// "31 Oct, 5:10 PM" in the phone's local time.
  static String activityWhen(int ms) {
    if (ms <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]}, $h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  static List<EarnActivity> activityItems() {
    final raw = EconomyMirror.instance.summary['recentCoins'];
    return <EarnActivity>[
      for (final r in (raw is List ? raw : const []))
        if (r is Map)
          () {
            final at = (r['at'] as num?)?.toInt() ?? 0;
            final when = activityWhen(at);
            final bal = r['balance'] == null ? '' : 'Balance ${r['balance']}';
            return EarnActivity(
              at: at,
              title: coinReason('${r['reason'] ?? ''}'),
              detail: [when, bal].where((x) => x.isNotEmpty).join(' · '),
              coins: (r['delta'] as num?)?.toInt() ?? 0,
            );
          }(),
    ];
  }

  static Widget activityRow(EarnActivity a, {bool divider = true}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(border: Border(bottom: divider ? const BorderSide(color: _borderSoft) : BorderSide.none)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _text)),
            const SizedBox(height: 2),
            Text(a.detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: _dim)),
          ])),
          const SizedBox(width: 10),
          Text(
            a.coins == 0 ? '—' : (a.coins > 0 ? '+${a.coins}' : '${a.coins}'),
            style: const TextStyle(fontFamily: _mono, fontSize: 12, color: _accent),
          ),
        ]),
      );

  Widget _recentActivity() {
    final items = activityItems();
    final n = items.length < 6 ? items.length : 6;
    return SectionBlock(
      marginBottom: 40,
      title: 'Recent Activity',
      trailing: _viewAll(icon: 'assets/icons/icon_11.svg', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RecentActivityScreen())), pill: true),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: items.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: EditableLabel('profile.ProfileScreen', 'Coins, sales, and referrals show up here.', style: TextStyle(fontSize: 13, color: _dim)),
              )
            : Column(children: [
                for (var i = 0; i < n; i++) activityRow(items[i], divider: i < n - 1),
              ]),
      ),
    );
  }

  Widget _weekTracker() {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return ListenableBuilder(
      listenable: PracticeProgress.instance,
      builder: (context, _) {
        final week = PracticeProgress.instance.thisWeekDays;
        return GlassCard(
          key: const ValueKey('profile-week-tracker'),
          margin: const EdgeInsets.only(bottom: 40),
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Row(
            children: List.generate(7, (i) {
              final done = week[i].done;
              final future = week[i].isFuture;
              final isToday = week[i].isToday;
              final bg = isToday ? const Color(0xFFF2F2F0) : const Color(0xFF0A0A0C);
              final letterColor = isToday
                  ? Colors.black
                  : (future ? _dim.withOpacity(.32) : _text);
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
                        border: Border.all(color: isToday ? const Color(0xFFF2F2F0) : _borderSoft),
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
                                  fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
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
                                child: const Icon(Icons.check_rounded, size: 10, color: _accent),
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
        );
      },
    );
  }

  Widget _preferences() => _sectionList('Preferences', [
        _listRow('Sound Feedback', trailing: ToggleSwitch(value: _soundOn, onChanged: (v) async { setState(() => _soundOn = v); await _prefs.setString('nowssb_sound', v ? 'on' : 'off'); AppHaptics.syncFromPrefs(_prefs); })),
        _listRow('Practice Duration', trailing: Row(mainAxisSize: MainAxisSize.min, children: [_roundAction('assets/icons/icon_24.svg', () => _stepDuration(-15)), const SizedBox(width: 14), SizedBox(width: 64, child: Text(_durationText, textAlign: TextAlign.center, style: const TextStyle(fontFamily: _mono, fontSize: 14))), const SizedBox(width: 14), _roundAction('assets/icons/icon_25.svg', () => _stepDuration(15))])),
        _listRow('Daily Reminder', trailing: InkWell(onTap: _pickReminder, borderRadius: BorderRadius.circular(999), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: const Color(0x08FFFFFF), border: const Border.fromBorderSide(BorderSide(color: _border)), borderRadius: BorderRadius.circular(999)), child: Text(_reminderText, style: const TextStyle(fontFamily: _mono, fontSize: 13.5))))),
        _listRow('App Version', muted: true, trailing: const EditableLabel('profile.ProfileScreen', 'Build ${NwsbAppUpdate.currentBuild}', style: TextStyle(fontSize: 13, color: _dim))),
      ]);

  // Real counts: the bag and wishlist (CartBag) and the items this account
  // owns (users/{uid}/owned, via Entitlements).
  Widget _shop() => ListenableBuilder(
        listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
        builder: (context, _) => _sectionList('Shop & Orders', [
          _shopRow('Cart', '${CartBag.instance.cartCount}', 26),
          _shopRow('Wishlist', '${CartBag.instance.wishCount}', 28),
          _shopRow('Orders', '${Entitlements.instance.owned.length}', 30),
        ]),
      );

  String _recentFilter = 'All';

  static String _ago(String iso) {
    final t = DateTime.tryParse(iso);
    if (t == null) return '';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes < 1 ? 1 : d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  /// Practice history → cards, with each word's first library category.
  List<({String word, String cat, String when})> get _recentSessions {
    final lib = {for (final w in ContentStore.instance.library) w.word.toLowerCase(): w};
    return [
      for (final m in PracticeProgress.instance.sessionsSnapshot)
        if ('${m['word'] ?? ''}'.isNotEmpty && !'${m['word']}'.contains('Streak restore'))
          (
            word: '${m['word']}',
            cat: (lib['${m['word']}'.toLowerCase()]?.categories.isNotEmpty ?? false)
                ? lib['${m['word']}'.toLowerCase()]!.categories.first
                : 'Practice',
            when: _ago('${m['completedAt'] ?? m['date'] ?? ''}'),
          ),
    ];
  }

  String get _memberSince {
    final user = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    final t = user?.metadata.creationTime;
    if (t == null) return '—';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[t.month - 1]} ${t.year}';
  }

  Widget _account() => ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (context, _) => _sectionList('Account', [
          _listRow('Member Since', trailing: Text(_memberSince, style: const TextStyle(fontSize: 13, color: _dim))),
          _listRow('Current Plan', trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(_planName, style: const TextStyle(fontSize: 13, color: _dim)), const SizedBox(width: 10), InkWell(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen())), child: const EditableLabel('profile.ProfileScreen', 'Upgrade', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, decoration: TextDecoration.none)))])),
        ]),
      );

  Future<void> _doSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xB3000000),
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14171E),
        title: const EditableLabel('profile.SignOutDialog', 'Sign out?', style: TextStyle(color: _text)),
        content: const EditableLabel(
          'profile.SignOutDialog',
          'You will need to choose an account the next time you sign in.',
          style: TextStyle(color: _dim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const EditableLabel('profile.SignOutDialog', 'Stay signed in'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const EditableLabel('profile.SignOutDialog', 'Sign out', style: TextStyle(color: Color(0xFFF87171))),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // Same path as Settings: Google disconnect + Firebase signOut.
    // EconomyMirror clears the wallet on authStateChanges (user == null).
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
    Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
  }

  Widget _signOut() => GlassCard(
        key: const ValueKey('profile-sign-out'),
        margin: const EdgeInsets.only(bottom: 30),
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: _doSignOut,
          borderRadius: BorderRadius.circular(22),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: EditableLabel('profile.ProfileScreen', 'Sign Out', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ),
          ),
        ),
      );

  // Dividers go BETWEEN rows only: a divider under the last row sat on the
  // card's bottom edge and read as a cropped border.
  Widget _sectionList(String title, List<Widget> rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [ProfileHead(title), GlassCard(margin: const EdgeInsets.only(bottom: 40), padding: const EdgeInsets.all(4), child: Column(children: [for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1, thickness: 1, color: _borderSoft, indent: 12, endIndent: 12), rows[i]]]))]);

  Widget _listRow(String label, {required Widget trailing, bool muted = false}) => Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), child: Row(children: [Expanded(child: EditableLabel('profile.ProfileScreen', label, style: TextStyle(fontSize: 14.5, color: muted ? const Color(0xFFD9D9D6) : _text))), const SizedBox(width: 12), trailing]));

  Widget _shopRow(String label, String count, int icon) => InkWell(onTap: () => _openShop(label), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [Container(width: 34, height: 34, decoration: BoxDecoration(border: Border.all(color: _borderSoft), borderRadius: BorderRadius.circular(11)), child: Center(child: EditableSvg.asset('assets/icons/icon_${icon.toString().padLeft(2, '0')}.svg', width: 16, height: 16, colorFilter: const ColorFilter.mode(_text, BlendMode.srcIn), slot: 'profile.ProfileScreen'))), const SizedBox(width: 13), Expanded(child: EditableLabel('profile.ProfileScreen', label, style: const TextStyle(fontSize: 14.5))), Text(count, style: const TextStyle(fontFamily: _mono, fontSize: 12.5, color: _faint)), const SizedBox(width: 6), EditableSvg.asset('assets/icons/icon_16.svg', width: 14, height: 14, colorFilter: const ColorFilter.mode(_faint, BlendMode.srcIn), slot: 'profile.ProfileScreen')])));

  Widget _viewAll({required String icon, required VoidCallback onTap, bool pill = false}) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(999), child: Container(padding: pill ? const EdgeInsets.symmetric(horizontal: 9, vertical: 6) : EdgeInsets.zero, decoration: pill ? BoxDecoration(color: const Color(0x08FFFFFF), border: const Border.fromBorderSide(BorderSide(color: _border)), borderRadius: BorderRadius.circular(999)) : null, child: Row(mainAxisSize: MainAxisSize.min, children: [const EditableLabel('profile.ProfileScreen', 'View All', style: TextStyle(fontSize: 12, color: _dim)), const SizedBox(width: 5), EditableSvg.asset(icon, width: pill ? 16 : 13, height: pill ? 16 : 13, colorFilter: const ColorFilter.mode(_dim, BlendMode.srcIn), slot: 'profile.ProfileScreen')])));

  Widget _svgIcon(String asset, double size, Color color) => EditableSvg.asset(
        asset,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        placeholderBuilder: (_) => Icon(Icons.circle_outlined, size: size, color: color.withOpacity(.45)),
        slot: 'profile.ProfileScreen',
      );

  Widget _circleButton({required String asset, required VoidCallback onTap, double size = 38}) => Material(color: Colors.transparent, child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: Container(width: size, height: size, decoration: BoxDecoration(color: const Color(0x52000000), shape: BoxShape.circle, border: const Border.fromBorderSide(BorderSide(color: Color(0x29FFFFFF)))), child: Center(child: _svgIcon(asset, size * .47, _text)))));

  Widget _roundAction(String asset, VoidCallback onTap) => Material(color: Colors.transparent, child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _border)), child: Center(child: _svgIcon(asset, 13, _text)))));

  Widget _recentSheet() => Stack(children: [
        Positioned.fill(child: GestureDetector(onTap: () => setState(() => _recentOpen = false), child: Container(color: Colors.black.withOpacity(.68)))),
        Align(alignment: Alignment.bottomCenter, child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: _AnimatedSheet(child: GlassCard(radius: 28, padding: const EdgeInsets.all(20), backgroundColor: const Color(0xE60A0A0C), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const SectionLabel('Activity Library', bottom: 6), const EditableLabel('profile.ProfileScreen', 'More recent sessions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -.4))])), _circleButton(asset: 'assets/icons/icon_32.svg', onTap: () => setState(() => _recentOpen = false))]),
          const SizedBox(height: 16),
          Builder(builder: (context) {
            final all = _recentSessions;
            final cats = <String>['All', ...{for (final r in all) r.cat}.take(4)];
            final shown = [for (final r in all) if (_recentFilter == 'All' || r.cat == _recentFilter) r].take(8).toList();
            const imgs = ['assets/profile_source/img-act1.jpeg', 'assets/profile_source/img-act2.jpeg', 'assets/profile_source/img-act3.jpeg', 'assets/profile_source/img-motto.jpeg'];
            return Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, children: cats.map((x) => Padding(padding: const EdgeInsets.only(right: 7), child: _SheetTab(label: x, active: x == _recentFilter, onTap: () => setState(() => _recentFilter = x)))).toList())),
              const SizedBox(height: 14),
              if (shown.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: EditableLabel('profile.ProfileScreen', 'No sessions yet. Practise a word and it shows here.', style: TextStyle(fontSize: 13, color: _dim)))
              else
                GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: MediaQuery.sizeOf(context).width <= 360 ? 1 : 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.55, children: [
                  for (var i = 0; i < shown.length; i++) InkWell(onTap: () { setState(() => _recentOpen = false); NavScope.goTo(context, 1); }, borderRadius: BorderRadius.circular(18), child: _MoreCard(shown[i].word, '${shown[i].cat} · ${shown[i].when}', imgs[i % imgs.length])),
                ]),
            ]);
          }),
        ])))))),
      ]);
}

class _Background extends StatelessWidget {
  const _Background();
  // Motion off (Fashion Plus) shows the clip's own still poster and never
  // asks for a decoder, like every other page background.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Settings.instance,
        builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          if (Settings.instance.fashionPlus)
            const NwsbVideo(
              asset: 'assets/video/subscription-bg.mp4',
              priority: ClipPriority.decoration,
              autoplay: true,
              loop: true,
              fit: BoxFit.cover,
              obeyMotion: true,
              slot: 'profile.Background',
            )
          else
            Image.asset(
              'assets/video/subscription-bg-poster.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF060C18)),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              // Dimmer than the other pages so Profile copy stays readable
              // over the motion clip; Profile only.
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xC4060C18), Color(0xBA060C18), Color(0xE8060C18)],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
        ],
      ),
      );
}

class _GrainPainter extends CustomPainter {
  final math.Random _r = math.Random(9);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (int i = 0; i < 2400; i++) {
      p.color = Colors.white.withOpacity(.018 + _r.nextDouble() * .018);
      final x = _r.nextDouble() * size.width, y = _r.nextDouble() * size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, .7, .7), p);
    }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Every coin-ledger entry this account has, newest first (Profile → Recent
/// Activity → View All).
class RecentActivityScreen extends StatelessWidget {
  const RecentActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050507),
      appBar: AppBar(
        backgroundColor: const Color(0xFF050507),
        foregroundColor: _text,
        title: const Text('Recent Activity'),
      ),
      body: ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (context, _) {
          final items = _ProfileScreenState.activityItems()..sort((a, b) => b.at.compareTo(a.at));
          if (items.isEmpty) {
            return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Coins, sales, and referrals show up here.', textAlign: TextAlign.center, style: TextStyle(color: _dim))));
          }
          return ListView(
            key: const ValueKey('recent-activity-all'),
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Column(children: [
                  for (var i = 0; i < items.length; i++) _ProfileScreenState.activityRow(items[i], divider: i < items.length - 1),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final String? image;
  final Gradient? overlay;
  final Color? backgroundColor;
  final double? minHeight;
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin, this.radius = 22, this.image, this.overlay, this.backgroundColor, this.minHeight});
  @override
  Widget build(BuildContext context) {
    // Plain grouped cards: the hero header's glass (blur 10, 8% white, 10%
    // hairline) instead of a flat tinted slab.
    if (image == null && backgroundColor == null) {
      return HeroGlass(
        margin: margin,
        radius: radius,
        padding: padding,
        constraints: minHeight == null ? null : BoxConstraints(minHeight: minHeight!),
        child: overlay == null ? child : DecoratedBox(decoration: BoxDecoration(gradient: overlay), child: child),
      );
    }
    return Container(
        margin: margin,
        constraints: minHeight == null ? null : BoxConstraints(minHeight: minHeight!),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), border: const Border.fromBorderSide(BorderSide(color: _borderSoft)), color: backgroundColor ?? _surface, image: image == null ? null : DecorationImage(image: slotImageProvider(context, 'profile.GlassCard', image!, AssetImage(image!)), fit: BoxFit.cover, alignment: Alignment.center)),
        clipBehavior: Clip.antiAlias,
        child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: Stack(children: [if (overlay != null) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: overlay))), Padding(padding: padding, child: child)])),
      );
  }
}

class SectionLabel extends StatelessWidget {
  final String text; final double bottom;
  const SectionLabel(this.text, {super.key, this.bottom = 14});
  @override Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(bottom: bottom), child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1.54, color: _dim)));
}

class SectionBlock extends StatelessWidget {
  final String title; final Widget child; final Widget? trailing; final double marginBottom;
  const SectionBlock({super.key, required this.title, required this.child, this.trailing, this.marginBottom = 38});
  // On a narrow screen with large text the title wraps and the trailing
  // control shrinks to fit, instead of being pushed off the edge (B014).
  // The head is the liked pages' SectionHead: round white SVG badge, grey
  // eyebrow, bold title.
  @override Widget build(BuildContext context) => Container(margin: EdgeInsets.only(bottom: marginBottom), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [LayoutBuilder(builder: (_, box) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: ProfileHead(title)), if (trailing != null) ...[const SizedBox(width: 12), Padding(padding: const EdgeInsets.only(bottom: 14), child: ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: trailing!)))]])), child]));
}

/// Profile section heads in the SectionHead look, with an eyebrow and an SVG
/// mark per section.
class ProfileHead extends StatelessWidget {
  const ProfileHead(this.title, {super.key});
  final String title;
  static const _heads = <String, (String, String)>{
    'Your Progress': ('Coins, streak and sessions', NwsbMarks.bars),
    'Quick Access': ('Your shortcuts', NwsbMarks.compass),
    'Recent Activity': ('What you did lately', NwsbMarks.hourglass),
    'Preferences': ('Sound, time and reminders', NwsbMarks.sliders),
    'Shop & Orders': ('Cart, wishlist and orders', NwsbMarks.cart),
    'Account': ('Your plan', NwsbMarks.user),
  };
  @override
  Widget build(BuildContext context) {
    final h = _heads[title];
    return SectionHead(eyebrow: h?.$1 ?? 'NowssB', title: title, mark: h?.$2 ?? NwsbMarks.arrow);
  }
}

class _TeaserStat extends StatelessWidget {
  final String value, label;
  final bool expanded;
  final Widget? figure;
  const _TeaserStat(this.value, this.label, {this.expanded = true, this.figure});
  static const valueStyle = TextStyle(fontFamily: _mono, fontSize: 22, fontWeight: FontWeight.w600, height: 1, color: _text);
  static const labelStyle = TextStyle(fontSize: 9, letterSpacing: 1.1, color: _dim);
  static double labelWidth(String label, TextScaler ts) =>
      (TextPainter(text: TextSpan(text: label.toUpperCase(), style: labelStyle), textDirection: TextDirection.ltr, textScaler: ts, maxLines: 1)..layout()).width;
  @override
  Widget build(BuildContext context) {
    final chip = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0x570C0C0E),
            border: Border.all(color: const Color(0x1CFFFFFF)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Each figure and label stays whole on one line and only
              // scales down when its tile is too narrow (B024: STRE/AK).
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                  child: figure ?? Text(value, maxLines: 1, softWrap: false, style: valueStyle)),
              const SizedBox(height: 6),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                  child: Text(label.toUpperCase(), maxLines: 1, softWrap: false, style: labelStyle)),
            ],
          ),
        );
    return expanded ? Expanded(child: chip) : chip;
  }
}

class ToggleSwitch extends StatelessWidget {
  final bool value; final ValueChanged<bool> onChanged;
  const ToggleSwitch({super.key, required this.value, required this.onChanged});
  @override Widget build(BuildContext context) => GestureDetector(onTap: () => onChanged(!value), child: AnimatedContainer(duration: const Duration(milliseconds: 180), width: 44, height: 26, padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: value ? const Color(0x24FFFFFF) : const Color(0x08FFFFFF), border: Border.all(color: _border), borderRadius: BorderRadius.circular(999)), child: AnimatedAlign(duration: const Duration(milliseconds: 180), alignment: value ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: value ? Colors.white : _faint, shape: BoxShape.circle)))));
}

class _AnimatedSheet extends StatefulWidget {
  final Widget child; const _AnimatedSheet({required this.child});
  @override State<_AnimatedSheet> createState() => _AnimatedSheetState();
}
class _AnimatedSheetState extends State<_AnimatedSheet> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))..forward();
  @override void dispose(){c.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>FadeTransition(opacity: CurvedAnimation(parent:c,curve:Curves.easeOut), child: SlideTransition(position: Tween(begin: const Offset(0,.04),end:Offset.zero).animate(CurvedAnimation(parent:c,curve:Curves.easeOut)), child: widget.child));
}

class _SheetTab extends StatelessWidget { final String label; final bool active; final VoidCallback onTap; const _SheetTab({required this.label, required this.active, required this.onTap}); @override Widget build(BuildContext context)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(999),child:AnimatedContainer(duration:const Duration(milliseconds:160),padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),decoration:BoxDecoration(color:active?const Color(0x26E3BD7D):const Color(0x08FFFFFF),border:Border.all(color:active?const Color(0x59E3BD7D):_borderSoft),borderRadius:BorderRadius.circular(999)),child:EditableLabel('profile.SheetTab', label,style:TextStyle(fontSize:12,color:active?_accent:_dim)))); }

class _MoreCard extends StatelessWidget { final String title,sub,image; const _MoreCard(this.title,this.sub,this.image); @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:const Color(0x06FFFFFF),border:Border.all(color:_borderSoft),borderRadius:BorderRadius.circular(18)),child:Row(children:[ClipRRect(borderRadius:BorderRadius.circular(13),child:EditableImage.asset(image,width:54,height:54,fit:BoxFit.cover, slot: 'profile.MoreCard')),const SizedBox(width:10),Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[EditableLabel('profile.MoreCard', title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12.5,fontWeight:FontWeight.w600)),const SizedBox(height:4),EditableLabel('profile.MoreCard', sub,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10.5,color:_faint))])),Container(width:24,height:24,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:_borderSoft)),alignment:Alignment.center,child:const EditableLabel('profile.MoreCard', '↗',style:TextStyle(fontSize:12,color:_dim)))])); }


/// One Profile tab: its own render, the words around its count, and where
/// it leads. Each art file belongs to one tab only.
typedef _ProfileTabSpec = ({String art, String eyebrow, String title, String unit, String line});

const List<_ProfileTabSpec> _kProfileTabs = [
  (art: 'assets/profile/tabs/coins.webp', eyebrow: 'Wallet', title: 'NowssB coins', unit: 'coins', line: 'Open your coin wallet'),
  (art: 'assets/profile/tabs/cart.webp', eyebrow: 'Your bag', title: 'Cart', unit: 'in cart', line: 'Review and check out'),
  (art: 'assets/profile/tabs/wishlist.webp', eyebrow: 'Saved', title: 'Wishlist', unit: 'saved', line: 'Words you saved for later'),
  (art: 'assets/profile/tabs/orders.webp', eyebrow: 'Purchases', title: 'Order history', unit: 'owned', line: 'Everything you bought'),
];

/// The black NowssB card under the Profile tabs: product render on the
/// left, gold eyebrow, the live count, and a gold-ringed arrow. Swaps with a
/// soft fade when the tab changes.
class _ProfileTabCard extends StatelessWidget {
  const _ProfileTabCard({required this.index, required this.spec, required this.count, required this.onTap});

  final int index;
  final _ProfileTabSpec spec;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(a), child: child),
      ),
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, if (current != null) current]),
      child: Semantics(
        key: ValueKey('profile-tab-card-$index'),
        button: true,
        label: '${spec.title}, $count ${spec.unit}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 140),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xF5141417), Color(0xF50A0A0C)],
              ),
              border: Border.all(color: const Color(0x38E3BD7D)),
              boxShadow: const [BoxShadow(color: Color(0x22E3BD7D), blurRadius: 28, spreadRadius: -8, offset: Offset(0, 10))],
            ),
            child: Row(children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x30E3BD7D)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(spec.art, key: ValueKey('profile-tab-art-$index'), fit: BoxFit.cover),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spec.eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _accent, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '$count', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, height: 1)),
                        TextSpan(text: '  ${spec.unit}', style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 13, fontWeight: FontWeight.w600)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(spec.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _text, fontSize: 16, fontWeight: FontWeight.w700, height: 1.15)),
                    const SizedBox(height: 4),
                    Text(spec.line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0x8CFFFFFF), fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x14E3BD7D),
                  border: Border.all(color: const Color(0x80E3BD7D)),
                ),
                child: const Icon(Icons.arrow_forward_rounded, color: _accent, size: 20),
              ),
              const SizedBox(width: 4),
            ]),
          ),
        ),
      ),
    );
  }
}
