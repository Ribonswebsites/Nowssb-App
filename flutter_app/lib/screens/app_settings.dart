/// App Settings — website `#sub-social` / Preferences ported to Flutter.
///
/// Full working settings (not Widgets/Hero header). Wired from the hamburger
/// Settings row. Persists toggles via SharedPreferences. No emoji.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'fashion_plus.dart';
import 'dart:ui' show ImageFilter;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../shell/tablet.dart' show isTablet, TabletTiles;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../admin/admin_home.dart';
import '../admin/admin_state.dart';
import '../admin/layout/layout_sections.dart';
import '../admin/template/ui_overrides.dart';
import '../data/account_deletion.dart';
import '../data/device_flags.dart';
import '../data/phone_notifications.dart';
import '../data/practice_progress.dart';
import '../features/economy/economy_api.dart';
import '../shell/nav_shell.dart';
import '../data/settings.dart';
import '../media/onboarding_warmup.dart';
import '../media/video_pool.dart';
import '../theme/tokens.dart';
import '../widgets/black_glass_banner.dart';
import '../widgets/app_destinations.dart';
import '../widgets/glass_list_card.dart';
import '../widgets/routine_deck.dart';
import '../widgets/page_shell.dart';
import '../widgets/colored_split_promo_banner.dart';
import '../widgets/settings_choice_sheet.dart';
import 'notifications_settings.dart';
import 'themes_page.dart';
import 'ultra/ultra_kit.dart';
import '../features/earn/earnings_screen.dart';
import 'player_settings.dart';
import 'player_guide.dart';
import 'auth_gate.dart';
import 'quick_access.dart';
import 'quotes_live.dart';
import 'store/request_words.dart';
import '../admin/template/editable.dart';
import 'package:nowssb/data/app_haptics.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  final _search = TextEditingController();
  String _q = '';

  bool _screenWake = true;
  bool _appearDiscover = true;
  int _set = 0;

  @override
  void initState() {
    super.initState();
    Settings.instance.addListener(_onSettings);
    _search.addListener(
        () => setState(() => _q = _search.text.trim().toLowerCase()));
    _loadLocal();
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    _search.dispose();
    super.dispose();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  Future<void> _loadLocal() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _screenWake = p.getBool('ss_screen_wake') ?? true;
        _appearDiscover = p.getBool('ss_appear_discover') ?? true;
      });
      await DeviceFlags.keepAwake(_screenWake);
    } catch (_) {}
    // The real value lives on publicProfiles/{uid} (website Discover).
    final pub = await ProfileVisibility.load();
    if (pub != null && mounted) setState(() => _appearDiscover = pub);
  }

  Future<void> _setDiscover(bool v) async {
    setState(() => _appearDiscover = v);
    await _saveBool('ss_appear_discover', v);
    final ok = await ProfileVisibility.set(v);
    if (!ok) {
      // Not saved anywhere that counts: put the switch back so it doesn't
      // claim a visibility the profile doesn't have.
      await _saveBool('ss_appear_discover', !v);
      if (mounted) {
        setState(() => _appearDiscover = !v);
        _toast('Sign in to change who can find your profile.');
      }
    }
  }

  Future<void> _saveBool(String k, bool v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(k, v);
    } catch (_) {}
  }

  bool _match(String label, [String? sub]) {
    if (_q.isEmpty) return true;
    return label.toLowerCase().contains(_q) ||
        (sub?.toLowerCase().contains(_q) ?? false);
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  String _homeLabel(bool zen) => zen ? 'NowssB home' : 'Simple home';

  /// One of the four looks: Normal #1, Normal #2 Ultra Simple, Fashion #1,
  /// Fashion #2.
  String _lookLabel(int look) => switch (look) {
        1 => 'Ultra simple',
        2 => 'NowssB home',
        3 => 'NowssB Trending',
        4 => 'NowssB Sotto',
        _ => 'Simple home',
      };

  String _motionLabel(bool moving) => moving ? 'Moving' : 'Still';

  String _navLabel(String color) => color == 'glass' ? 'Glass' : 'Black';

  String _wakeLabel(bool on) => on ? 'Stays on' : 'Can sleep';

  String _discoverLabel(bool visible) =>
      visible ? 'Others can find you' : 'Hidden';

  Future<void> _pickHome() async {
    final s = Settings.instance;
    final chosen = await showSettingsChoiceSheet<int>(
      context: context,
      icon: Icons.home_outlined,
      overline: 'Look',
      title: 'Home',
      current: s.homeLook,
      choices: const [
        SettingsChoice(
            value: 0, label: 'Simple home', icon: Icons.home_outlined),
        SettingsChoice(
            value: 1,
            label: 'Ultra simple',
            icon: Icons.crop_square_rounded),
        SettingsChoice(
            value: 2,
            label: 'NowssB home',
            icon: Icons.auto_awesome_outlined),
        SettingsChoice(
            value: 3,
            label: 'NowssB Trending',
            icon: Icons.auto_awesome_mosaic_outlined),
      ],
    );
    if (chosen == null || !mounted) return;
    await Settings.instance.setHomeLook(chosen);
    if (mounted) _toast('Home set to ${_lookLabel(chosen)}');
  }

  Future<void> _pickZenStyle() async {
    final s = Settings.instance;
    final chosen = await showSettingsChoiceSheet<int>(
      context: context,
      icon: Icons.auto_awesome_mosaic_outlined,
      overline: 'Look',
      title: 'NowssB style',
      current: s.zenStyle,
      choices: const [
        SettingsChoice(
            value: 0, label: 'Classic', icon: Icons.blur_on_outlined),
        SettingsChoice(
            value: 1, label: 'Trending', icon: Icons.trending_up_rounded),
      ],
    );
    if (chosen == null || !mounted) return;
    await Settings.instance.setZenStyle(chosen);
    // The style belongs to the NowssB home, so picking it turns that home on.
    if (!Settings.instance.fashionHome) {
      await Settings.instance.setFashionHome(true);
    }
    if (mounted) _toast('NowssB style set to ${Settings.zenStyleNames[chosen]}');
  }

  Future<void> _pickMotion() async {
    final s = Settings.instance;
    final chosen = await showSettingsChoiceSheet<bool>(
      context: context,
      icon: Icons.auto_awesome_outlined,
      overline: 'Look',
      title: 'Zen Plus',
      current: s.fashionPlus,
      choices: const [
        SettingsChoice(
            value: true, label: 'Moving', icon: Icons.auto_awesome_outlined),
        SettingsChoice(
            value: false, label: 'Still', icon: Icons.pause_outlined),
      ],
    );
    if (chosen == null || !mounted) return;
    await Settings.instance.setFashionPlus(chosen);
    if (mounted) _toast('Zen Plus set to ${_motionLabel(chosen)}');
  }

  Future<void> _pickNav() async {
    final s = Settings.instance;
    final chosen = await showSettingsChoiceSheet<String>(
      context: context,
      icon: Icons.space_bar_rounded,
      overline: 'Navigation',
      title: 'Nav Bar',
      current: s.navColor,
      choices: const [
        SettingsChoice(
            value: 'black', label: 'Black', icon: Icons.space_bar_rounded),
        SettingsChoice(
            value: 'glass', label: 'Glass', icon: Icons.blur_on_rounded),
      ],
    );
    if (chosen == null || !mounted) return;
    await Settings.instance.setNavConfig(color: chosen);
    if (mounted) _toast('Nav Bar set to ${_navLabel(chosen)}');
  }

  Future<void> _pickWake() async {
    final chosen = await showSettingsChoiceSheet<bool>(
      context: context,
      icon: Icons.light_mode_outlined,
      overline: 'Screen',
      title: 'Keep Screen Awake',
      current: _screenWake,
      choices: const [
        SettingsChoice(
            value: true, label: 'Stays on', icon: Icons.light_mode_outlined),
        SettingsChoice(
            value: false, label: 'Can sleep', icon: Icons.bedtime_outlined),
      ],
    );
    if (chosen == null || !mounted) return;
    setState(() => _screenWake = chosen);
    await _saveBool('ss_screen_wake', chosen);
    DeviceFlags.keepAwake(chosen).catchError((_) {});
    if (mounted) _toast('Keep Screen Awake set to ${_wakeLabel(chosen)}');
  }

  Future<void> _pickDiscover() async {
    final chosen = await showSettingsChoiceSheet<bool>(
      context: context,
      icon: Icons.travel_explore_rounded,
      overline: 'Privacy',
      title: 'Appear in Discover',
      current: _appearDiscover,
      choices: const [
        SettingsChoice(
            value: true,
            label: 'Others can find you',
            icon: Icons.travel_explore_rounded),
        SettingsChoice(
            value: false, label: 'Hidden', icon: Icons.visibility_off_outlined),
      ],
    );
    if (chosen == null || !mounted) return;
    if (chosen == _appearDiscover) {
      _toast('Appear in Discover set to ${_discoverLabel(chosen)}');
      return;
    }
    await _setDiscover(chosen);
    if (!mounted) return;
    if (_appearDiscover == chosen) {
      _toast('Appear in Discover set to ${_discoverLabel(chosen)}');
    }
  }

  List<List<GlassItemCard>> _groups(Settings s) {
    return [
      [
        GlassItemCard(
            icon: Icons.equalizer_rounded,
            overline: 'Player',
            title: 'Player Settings',
            pill: 'Voice boost, sleep timer',
            pillSub: 'How words play',
            onTap: () => _push(const PlayerSettingsScreen())),
        GlassItemCard(
            icon: Icons.play_circle_outline_rounded,
            overline: 'Player',
            title: 'Player Guide',
            pill: 'Replay the setup',
            pillSub: 'A short tour of the player',
            onTap: () {
              OnboardingWarmup.playerGuide(context, firstOnly: true);
              _push(PlayerGuideScreen(
                  onDone: () => Navigator.of(context).maybePop()));
            }),
        GlassItemCard(
            icon: Icons.auto_awesome_outlined,
            overline: 'Look',
            title: 'Zen Plus',
            pill: _motionLabel(s.fashionPlus),
            pillSub: _motionLabel(s.fashionPlus),
            onTap: _pickMotion),
        GlassItemCard(
            icon: Icons.water_drop_outlined,
            overline: 'Look',
            title: 'Open Zen Plus',
            pill: 'Backgrounds and start art',
            pillSub: 'The Zen Plus page',
            onTap: () => _push(const FashionPlusScreen())),
        GlassItemCard(
            key: const ValueKey('settings-themes'),
            icon: Icons.palette_outlined,
            overline: 'Look',
            title: 'Themes',
            pill: kThemes[s.homeLook.clamp(0, kThemes.length - 1)].name,
            pillSub: 'Simple, Ultra Simple, Classic, Trending or Sotto',
            onTap: () => _push(const ThemesPage())),
        GlassItemCard(
            icon: Icons.dashboard_customize_outlined,
            overline: 'Navigation',
            title: 'Quick Access',
            pill: 'Bottom navigation',
            pillSub: 'Shape, colour and icons',
            onTap: () => _push(const QuickAccessScreen())),
        GlassItemCard(
            icon: Icons.space_bar_rounded,
            overline: 'Navigation',
            title: 'Nav Bar',
            pill: _navLabel(s.navColor),
            pillSub: _navLabel(s.navColor),
            onTap: _pickNav),
      ],
      [
        GlassItemCard(
            icon: Icons.notifications_none_rounded,
            overline: 'Alerts',
            title: 'Notifications',
            pill: 'Daily words and reminders',
            pillSub: 'What this phone tells you',
            onTap: () => _push(const NotificationsSettingsPage())),
        GlassItemCard(
            icon: Icons.light_mode_outlined,
            overline: 'Screen',
            title: 'Keep Screen Awake',
            pill: _wakeLabel(_screenWake),
            pillSub: _wakeLabel(_screenWake),
            onTap: _pickWake),
        GlassItemCard(
            icon: Icons.cleaning_services_outlined,
            overline: 'Storage',
            title: 'Cached Data',
            pill: 'Clear cache',
            pillSub: 'Temporary images and video',
            onTap: () {
              _clearCache();
            }),
        GlassItemCard(
            icon: Icons.history_rounded,
            overline: 'History',
            title: 'Clear Practice History',
            pill: 'Clear history',
            pillSub: 'Session logs on this account',
            onTap: () {
              _confirmClearHistory();
            }),
      ],
      [
        GlassItemCard(
            icon: Icons.travel_explore_rounded,
            overline: 'Privacy',
            title: 'Appear in Discover',
            pill: _discoverLabel(_appearDiscover),
            pillSub: _discoverLabel(_appearDiscover),
            onTap: _pickDiscover),
        GlassItemCard(
            icon: Icons.edit_note_rounded,
            overline: 'Words',
            title: 'Request Words',
            pill: 'Ask the atelier',
            pillSub: 'Request a word to be made',
            onTap: () => openRequestWords(context)),
        if (AdminState.instance.isAdmin)
          GlassItemCard(
              icon: Icons.admin_panel_settings_outlined,
              overline: 'Admin',
              title: 'Admin',
              pill: 'Words, quotes, editor',
              onTap: () => openAdminHome(context)),
        GlassItemCard(
            icon: Icons.info_outline_rounded,
            overline: 'About',
            title: 'About NowssB',
            pill: 'Version 9.5.0',
            pillSub: 'nowssb.com',
            onTap: () {
              _openAbout();
            }),
        GlassItemCard(
            icon: Icons.privacy_tip_outlined,
            overline: 'Legal',
            title: 'Privacy Policy',
            pill: 'What NowssB keeps',
            pillSub: 'nowssb.com/privacy',
            onTap: () => _openUrl('https://nowssb.com/privacy')),
        GlassItemCard(
            icon: Icons.description_outlined,
            overline: 'Legal',
            title: 'Terms of Service',
            pill: 'Read terms',
            pillSub: 'nowssb.com/terms',
            onTap: () => _openUrl('https://nowssb.com/terms')),
        GlassItemCard(
            icon: Icons.logout_rounded,
            overline: 'Session',
            title: 'Sign Out',
            pill: 'End this session',
            danger: true,
            onTap: _signOut),
        GlassItemCard(
            icon: Icons.delete_outline_rounded,
            overline: 'Account',
            title: 'Delete Account',
            pill: 'Erase this account',
            pillSub: 'Cannot be undone',
            danger: true,
            onTap: _deleteAccount),
      ],
    ];
  }

  Widget _settingsFace(Settings s) {
    final groups = _groups(s);
    const names = ['Look and sound', 'This phone', 'Account'];
    final searching = _q.isNotEmpty;
    final cards = searching
        ? [
            for (final g in groups)
              ...g.where((c) => _match(
                  '${c.overline} ${c.title}', '${c.pill} ${c.pillSub ?? ''}'))
          ]
        : groups[_set.clamp(0, 2)];
    final settingIds = {
      for (final g in groups)
        for (final c in g) c.title.toLowerCase()
    };
    final pages = searching
        ? [...menuDestinations, ...settingsDestinations]
            .where((d) =>
                d.id != 'settings' &&
                !settingIds.contains(d.title.toLowerCase()) &&
                d.matches(_q))
            .toList()
        : const <AppDest>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSearchField(
            controller: _search, hint: 'Search settings and pages'),
        const SizedBox(height: 14),
        if (!searching) ...[
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: kNeutralCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: kNeutralLine),
            ),
            child: Row(
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _set = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == _set ? kNeutralPill : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                          names[i],
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: i == _set ? Colors.white : kNeutralInk,
                            fontSize: 13,
                            fontWeight:
                                i == _set ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (searching && cards.isEmpty && pages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Nothing called "${_search.text.trim()}" in NowssB.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: kNeutralMuted)),
          ),
        // Tablet: the setting groups side by side (two or three across).
        if (isTablet(context) && cards.length > 1)
          TabletTiles(minTile: 330, children: cards)
        else
          ...cards,
        for (final d in pages)
          GlassItemCard(
            icon: d.icon,
            overline: d.overline,
            title: d.title,
            pill: d.pill,
            pillSub: d.sub,
            onTap: () => openDest(context, d),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    UiScope.watch(context); // the Admin row follows the admin flag live
    final s = Settings.instance;
    final bottom = MediaQuery.paddingOf(context).bottom;
    if (s.ultraSimple) return _ultraFace(s);

    // Same shell as every settings sub-page (Notifications, Fashion Plus,
    // Quick access, Widgets): backdrop, white round back, glass sections.
    return PageShell(
      eyebrow: 'NowssB',
      title: 'Settings',
      film: '',
      light: true,
      neutral: true,
      onBack: () => Navigator.of(context).maybePop(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 40 + bottom),
          sliver: SliverList.list(
            // Server-driven order (Admin → UI Editor); bundled order by default.
            children: layoutChildren(context, 'settings', [
              LSection('face', 'Settings face', _settingsFace(s)),
            ]),
          ),
        ),
      ],
    );
  }


  /// Ultra Simple: Settings and the Menu are one white page in the Profile's
  /// row style (Ribon, Dec 23: "one button have both"). Every row opens its
  /// own place.
  Widget _ultraFace(Settings s) {
    final groups = _groups(s);
    const skip = {'Zen Plus', 'Open Zen Plus', 'Nav Bar', 'Themes'};
    final dests = {for (final d in menuDestinations) d.id: d};
    final explore = <(String, String, String)>[
      ('practice', 'Practice', "Today's session"),
      ('library', 'Sound Library', 'Every word you can hear'),
      ('science', 'Word Science', 'How Prakrit words carry meaning'),
      ('store', 'Store', 'Words, meanings and eBooks'),
      ('plans', 'Plans', 'Compare and change plans'),
      ('wordprint', 'Word Print', 'Your public profile'),
    ];
    Widget rows(List<Widget> children) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: children),
        );
    URow card(GlassItemCard c) => URow(
          key: ValueKey('ultra-settings-${c.title.toLowerCase()}'),
          icon: c.icon,
          title: c.title,
          subtitle: c.pillSub ?? c.pill,
          onTap: c.onTap,
        );
    return Scaffold(
      key: const ValueKey('ultra-settings-menu-page'),
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
          children: [
            UTopBar(
              title: 'Settings & Menu',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            const USectionHead('Appearance'),
            rows([
              URow(
                key: const ValueKey('ultra-settings-themes'),
                icon: Icons.palette_outlined,
                title: 'Themes',
                subtitle: kThemes[s.homeLook.clamp(0, kThemes.length - 1)].name,
                onTap: () => _push(const ThemesPage()),
              ),
            ]),
            const USectionHead('Explore'),
            rows([
              for (final (id, title, sub) in explore)
                if (dests[id] case final d?)
                  URow(
                    key: ValueKey('ultra-menu-$id'),
                    icon: d.icon,
                    title: title,
                    subtitle: sub,
                    onTap: () => openDest(context, d),
                  ),
              URow(
                key: const ValueKey('ultra-menu-earn'),
                icon: Icons.savings_outlined,
                title: 'Earn',
                subtitle: 'Coins, referrals and rewards',
                onTap: () => _push(const EarningsScreen()),
              ),
            ]),
            const USectionHead('Settings'),
            rows([
              for (final c in [...groups[0], ...groups[1]])
                if (!skip.contains(c.title)) card(c),
            ]),
            const USectionHead('Account & help'),
            rows([for (final c in groups[2]) card(c)]),
          ],
        ),
      ),
    );
  }

  Future<void> _clearCache() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    await VideoPool.instance.releaseAll();
    _toast('Temporary media cache cleared.');
  }

  Future<void> _openAbout() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const EditableLabel(
            'app_settings.AppSettingsScreen', 'About NowssB',
            style: TextStyle(color: kNeutralInk, fontWeight: FontWeight.w800)),
        content: const EditableLabel(
          'app_settings.AppSettingsScreen',
          'NowssB · Shabdapathy\nNatural Origin Word Science\nVersion 9.5.0\n\nnowssb.com',
          style: TextStyle(color: kNeutralInk, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: kNeutralInk),
            child:
                const EditableLabel('app_settings.AppSettingsScreen', 'Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openWebsite();
            },
            style: TextButton.styleFrom(foregroundColor: kNeutralInk),
            child: const EditableLabel(
                'app_settings.AppSettingsScreen', 'Website'),
          ),
        ],
      ),
    );
  }

  Future<void> _openWebsite() async {
    await _openUrl('https://nowssb.com');
  }

  Future<void> _openUrl(String url) async {
    var opened = false;
    try {
      opened =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && mounted) _toast('Could not open $url');
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const EditableLabel(
            'app_settings.DeleteAccount', 'Delete your account?',
            style: TextStyle(color: kNeutralInk, fontWeight: FontWeight.w800)),
        content: const EditableLabel(
          'app_settings.DeleteAccount',
          'Your profile, practice data, wishlist, notifications and sign-in are erased. Purchases and plans cannot be restored afterwards; cancel any active subscription in your device settings first. This cannot be undone.',
          style: TextStyle(color: kNeutralMuted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: kNeutralInk),
            child: const EditableLabel(
                'app_settings.DeleteAccount', 'Keep my account'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const EditableLabel('app_settings.DeleteAccount', 'Delete',
                style: TextStyle(
                    color: Color(0xFFB3261E), fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _toast('Deleting your account…');
    final r = await AccountDeletion.deleteMyAccount();
    if (!mounted) return;
    _toast(r.message);
    if (!r.ok) return;
    NotificationBanner.items.value = const [];
    AuthGate.askForAccount();
    Navigator.of(context, rootNavigator: true)
        .popUntil((route) => route.isFirst);
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xB3000000),
      builder: (ctx) => const _SignOutDialog(),
    );
    if (ok != true || !mounted) return;
    // "Remember me" keeps the person's own choice; signing out doesn't untick
    // it (that silently turned the next session's notifications off).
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

  void _toast(String msg) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _confirmClearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const EditableLabel(
            'app_settings.AppSettingsScreen', 'Clear practice history?',
            style: TextStyle(color: kNeutralInk)),
        content: const EditableLabel(
          'app_settings.AppSettingsScreen',
          'Session logs will be removed. This cannot be undone.',
          style: TextStyle(color: kNeutralMuted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: kNeutralInk),
            child:
                const EditableLabel('app_settings.AppSettingsScreen', 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const EditableLabel(
                'app_settings.AppSettingsScreen', 'Clear',
                style: TextStyle(color: Color(0xFFB3261E))),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await PracticeProgress.instance.clearAll();
      if (mounted) _toast('Practice history cleared.');
    }
  }
}

class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Material(
              color: Colors.white,
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: kNeutralLine),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: kNeutralIconBg,
                        shape: BoxShape.circle,
                      ),
                      child:
                          const IconlyIcon(Icons.logout_rounded, color: Colors.black),
                    ),
                    const SizedBox(height: 14),
                    const EditableLabel(
                      'app_settings.SignOutDialog',
                      'Sign out?',
                      style: TextStyle(
                        color: kNeutralInk,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const EditableLabel(
                      'app_settings.SignOutDialog',
                      'You will need to choose an account the next time you sign in.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kNeutralMuted, height: 1.4),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: kNeutralInk,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.pop(context, true),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: EditableLabel(
                              'app_settings.SignOutDialog',
                              'Sign out',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Material(
                          color: kNeutralCard,
                          child: InkWell(
                            onTap: () => Navigator.pop(context, false),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border:
                                    Border.all(color: kNeutralLine),
                              ),
                              child: const EditableLabel(
                                'app_settings.SignOutDialog',
                                'Stay signed in',
                                style: TextStyle(
                                  color: kNeutralInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x1AE8D5A3),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0x4DE8D5A3)),
      ),
      child: EditableLabel(
        'app_settings.Badge',
        label,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: NwsbColors.goldLight,
        ),
      ),
    );
  }
}

class _Sec extends StatelessWidget {
  const _Sec({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: EditableLabel(
              'app_settings.Sec',
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.6,
                color: Color(0x73FFFFFF),
              ),
            ),
          ),
          HeavyGlassPanel(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            radius: 22,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    this.sub,
    required this.onTap,
    this.last = false,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  final bool last;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return NestedDarkWrap(
      margin: EdgeInsets.only(bottom: last ? 0 : 8),
      onTap: onTap,
      child: Row(
        children: [
          IconlyIcon(icon,
              size: 22,
              color: danger ? const Color(0xD9F87171) : NwsbColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditableLabel(
                  'app_settings.NavRow',
                  title,
                  style: TextStyle(
                    color: danger ? const Color(0xD9F87171) : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    sub!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0x73FFFFFF),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconlyIcon(
            Icons.chevron_right,
            size: 16,
            color: danger ? const Color(0x80F87171) : const Color(0x55FFFFFF),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.sub,
    required this.value,
    required this.onChanged,
    this.last = false,
  });
  final IconData icon;
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return NestedDarkWrap(
      margin: EdgeInsets.only(bottom: last ? 0 : 8),
      onTap: () {
        AppHaptics.selection();
        onChanged(!value);
      },
      child: Row(
        children: [
          IconlyIcon(icon, size: 22, color: NwsbColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditableLabel(
                  'app_settings.ToggleRow',
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                EditableLabel(
                  'app_settings.ToggleRow',
                  sub,
                  style: const TextStyle(
                    color: Color(0x73FFFFFF),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: (v) {
              AppHaptics.selection();
              onChanged(v);
            },
            activeColor: NwsbColors.goldLight,
          ),
        ],
      ),
    );
  }
}

class _PillRow extends StatelessWidget {
  const _PillRow({
    required this.icon,
    required this.title,
    required this.sub,
    required this.pill,
    required this.onTap,
    this.last = false,
  });
  final IconData icon;
  final String title;
  final String sub;
  final String pill;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return NestedDarkWrap(
      margin: EdgeInsets.only(bottom: last ? 0 : 8),
      onTap: onTap,
      child: Row(
        children: [
          IconlyIcon(icon, size: 22, color: NwsbColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditableLabel(
                  'app_settings.PillRow',
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                EditableLabel(
                  'app_settings.PillRow',
                  sub,
                  style: const TextStyle(
                    color: Color(0x73FFFFFF),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x1AE8D5A3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              pill,
              style: const TextStyle(
                color: NwsbColors.goldLight,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.id,
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });
  final String id, title, sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: id == 'black' || id == 'neo'
              ? Colors.black
              : const Color(0xFF0E1A2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? NwsbColors.goldLight : const Color(0x24FFFFFF),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: const Color(0x59000000),
              child: Column(
                children: [
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: selected
                          ? NwsbColors.goldLight
                          : const Color(0xBFFFFFFF),
                    ),
                  ),
                  EditableLabel(
                    'app_settings.ThemeCard',
                    sub,
                    style: const TextStyle(
                      fontSize: 7,
                      color: Color(0x73FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
