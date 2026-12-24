/// The app's own switches, remembered between launches.
///
/// Two of them matter and both are real behaviour rather than decoration:
///
///   fashionPlus  Motion mode. Off, a page background is the clip's own
///                first frame — a still, costing nothing. On, it plays.
///                This is the switch the website calls Fashion Plus and it
///                is the one that trades battery for movement, so it is off
///                by default and the page that turns it on says so.
///
///   fashionHome  Which home. The dark one or the pale neumorphic one.
///
/// Written through [ChangeNotifier] so a screen rebuilds the moment the
/// switch moves, and through SharedPreferences so it survives a relaunch.
library;

import 'fashion_bg_dim.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quotes_remote.dart';

class Settings extends ChangeNotifier {
  Settings._();
  static final Settings instance = Settings._();

  static const _kPlus = 'nwsb_fashplus';
  static const _kHome = 'nwsb_home_mode';

  /// Normal's second look (Dec 23, Ribon: Normal and Fashion each get 2 UIs).
  /// 0 = Normal #1 (the existing pale home), 1 = Normal #2 (Ultra Simple).
  /// The Fashion family's second look is [zenStyle] (Classic / Trending).
  static const _kNormalLook = 'nwsb_normal_look';

  /// The look a fresh install starts on when nothing is saved yet:
  /// 1 = Ultra Simple (Ribon, Dec 23: "make the ultra simple ui as the
  /// default"). Older widget tests that were written for the Simple home pin
  /// this to 0 in test/flutter_test_config.dart.
  static int defaultNormalLook = 1;
  static const _kZenStyle = 'nwsb_zen_style';
  static const _kVideo = 'nwsb_fashplus_video';
  static const _kImage = 'nwsb_fashplus_image';
  static const _kHomeBgVideo = 'nwsb_home_bg_video';
  static const _kHomeBgImage = 'nwsb_home_bg_image';
  static const _kEq = 'nwsb_player_eq';
  static const _kEqBands = 'nwsb_player_eq_bands';
  static const _kSpatial = 'nwsb_player_spatial';
  static const _kHealing = 'nwsb_home_healing';
  static const _kQuality = 'nwsb_player_quality';
  static const _kBass = 'nwsb_player_bass';
  static const _kStageMusic = 'nwsb_stage_music';
  static const _kPlayerCaptions = 'nwsb_player_captions';
  static const _kStageBed = 'nwsb_stage_bed';
  static const _kVoiceBoost = 'nwsb_voice_boost';
  static const _kSpeed = 'nwsb_player_speed';
  static const _kPracticeVolume = 'nwsb_practice_volume';
  static const _kCrossfade = 'nwsb_player_crossfade';
  static const _kSleep = 'nwsb_player_sleep';
  static const _kDownload = 'nwsb_player_download';
  static const _kPlaylist = 'nwsb_player_playlist';
  static const _kNowPlaying = 'nwsb_player_now_playing';
  static const _kNowView = 'nwsb_player_now_view';
  static const _kLastTab = 'nwsb_last_tab';
  static const _kLaunched = 'nwsb_has_launched';
  static const _kFirstSetup = 'nwsb_first_setup_done';
  static const _kNavShape = 'nwsb_nav_shape';
  static const _kNavColor = 'nwsb_nav_color';
  static const _kNavCorner = 'nwsb_nav_rect_corner';
  static const _kNavSlots = 'nwsb_nav_slots';
  static const _kHero = 'nwsb_hero_style';
  static const _kQuickActions = 'nwsb_quick_actions';
  static const _kThoughts = 'nwsb_shared_thoughts';

  /// One selected Fashion Plus film plays behind every primary page while
  /// motion mode is enabled.
  static const fashionVideos = <String>[
    'assets/video/fashion-plus-bg-5.mp4',
    'assets/video/fashion-plus-bg-6.mp4',
    'assets/video/fashion-plus-bg-ember.mp4',
    'assets/video/fashion-plus-bg-silver.mp4',
  ];
  static const fashionVideoNames = <String>[
    'Falling Diamonds',
    'Violet Silk',
    'Ember Silk',
    'Silver Thread',
  ];

  /// Home background films. The first is the original purple wave film that
  /// has always played behind the dark home; red and white are the same film
  /// recoloured, so the motion is identical. Index 0 is the default.
  static const homeBgVideos = <String>[
    'assets/video/subscription-bg.mp4',
    'assets/video/home-bg-red.mp4',
    'assets/video/home-bg-white.mp4',
  ];
  static const homeBgVideoNames = <String>[
    'Purple waves',
    'Red waves',
    'White waves',
  ];

  /// Still pictures of the same waves, for people who want a fixed
  /// background. Picking one shows it whether motion is on or off.
  static const homeBgImages = <String>[
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
  ];
  static const homeBgImageNames = <String>[
    'Purple waves',
    'Red waves',
    'White waves',
    'Dark waves',
  ];

  /// A saved still is used only while Fashion Plus is off. With no saved
  /// image, the normal NowssB black background is intentionally shown.
  static const fashionImages = <String>[
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
  ];
  static const fashionImageNames = <String>[
    'Zen',
    'Store',
    'Word Atelier',
    'Meanings Clean',
    'Meanings Brand',
    'Meanings Swirl',
    'Meanings Device',
    'eBooks Headphones',
    'eBooks Pair',
  ];

  /// Label for [fashionImages] entry [i]. Never throws: the two lists are
  /// edited by hand and an image without a name still gets a usable chip.
  static String fashionImageName(int i) =>
      i >= 0 && i < fashionImageNames.length
          ? fashionImageNames[i]
          : 'Background ${i + 1}';

  // First launch is intentionally still and pale; users opt into motion and
  // the dark Fashion home from the visible controls.
  bool _fashionPlus = true;
  bool _fashionHome = false;
  int _normalLook = defaultNormalLook;
  int _zenStyle = 0;
  int _fashionVideo = 1;
  int _fashionImage = -1;
  int _backgroundTransition = 0;
  int _homeBgVideo = 0;
  int _homeBgImage = -1;
  String _eq = 'flat';
  List<double> _eqBands = const [0, 0, 0, 0, 0];
  bool _spatial = false;
  bool _showHealing = false;
  String _quality = 'Normal';
  bool _bassBoost = false;
  bool _stageMusic = true;
  bool _playerCaptions = true;
  String _stageBed = 'chords';
  int _voiceBoost = 0;
  double _speed = 1.0;
  double _practiceVolume = 0.80;
  String _crossfade = 'Off';
  String _sleepTimer = 'Off';
  bool _downloadOnly = false;
  String _playlist = 'Classic';
  String _nowPlaying = 'On';
  // Now Playing View used to share _playlist with Playlist View, so picking
  // one changed the other.
  String _nowView = 'Classic';
  int _lastTab = 0;
  bool _showSplash = true;

  /// First-install setup flow (screens/first_setup.dart). Done by default so
  /// nothing shows it before [load] has read the phone.
  bool _firstSetupDone = true;
  String _navShape = 'pill';
  String _navColor = 'black';
  String _navCorner = 'rounded';
  List<String> _navSlots = [
    'connect',
    'practice',
    'library',
    'store',
    'profile'
  ];

  /// Website `heroStyle()` / `nwsb_hero_style`: `plain` | `full` | `tv`.
  String _heroStyle = 'plain';

  /// Quick actions sheet shortcut ids (both homes).
  static const defaultQuickActions = <String>[
    'notifications',
    'store',
    'player',
    'zenplus',
  ];
  static const availableQuickActions = <String>[
    'notifications',
    'store',
    'player',
    'zenplus',
  ];
  List<String> _quickActions = List<String>.from(defaultQuickActions);
  List<String> _sharedThoughts = const [];

  /// Motion mode: do page backgrounds play, or hold their first frame?
  bool get fashionPlus => _fashionPlus;

  /// Which home is behind the Connect tab.
  bool get fashionHome => _fashionHome;

  /// Which look the NowssB (Zen) home wears: 0 Classic (the glass look it
  /// has always had), 1 Trending (every section and page in the Today's
  /// Trending card grammar — theme/fashion_trending.dart).
  int get zenStyle => _zenStyle;
  static const zenStyleNames = <String>['Classic', 'Trending'];
  String get zenStyleName => zenStyleNames[_zenStyle];

  /// Trending is on AND the user is on the NowssB home.
  bool get zenTrendingActive => _fashionHome && _zenStyle == 1;


  /// 0 = Normal #1 (the existing pale home), 1 = Normal #2 (Ultra Simple).
  int get normalLook => _normalLook;

  /// 0 = Fashion #1 Classic, 1 = Fashion #2 Trending.
  int get fashionLook => _zenStyle.clamp(0, 1);

  /// The one of four looks in use: 0 Normal #1, 1 Normal #2 Ultra Simple,
  /// 2 Fashion #1 Classic, 3 Fashion #2 Trending.
  int get homeLook => _fashionHome ? 2 + fashionLook : _normalLook;

  /// Normal #2, the Ultra Simple look.
  bool get ultraSimple => !_fashionHome && _normalLook == 1;

  int get fashionVideoIndex => _fashionVideo;
  int get fashionImageIndex => _fashionImage;
  String get fashionVideoAsset => fashionVideos[_fashionVideo];
  String? get fashionImageAsset =>
      _fashionImage < 0 ? null : fashionImages[_fashionImage];
  int get backgroundTransition => _backgroundTransition;

  /// Chosen home background film (index into [homeBgVideos]).
  int get homeBgVideoIndex => _homeBgVideo;

  /// Chosen still home background (index into [homeBgImages]), or -1 when a
  /// film is chosen.
  int get homeBgImageIndex => _homeBgImage;

  /// The film that plays behind the home (its poster shows in Still).
  String get homeBgVideoAsset => homeBgVideos[_homeBgVideo];

  /// The still picture behind the home, or null when a film is chosen.
  String? get homeBgImageAsset =>
      _homeBgImage < 0 ? null : homeBgImages[_homeBgImage];

  /// Poster of the chosen film, for previews and Still.
  String get homeBgVideoPoster =>
      'assets/store/nowssb-store-mark.png';
  String get eq => _eq;
  List<double> get eqBands => List<double>.unmodifiable(_eqBands);
  bool get spatialAudio => _spatial;

  /// Optional home block. Off until someone adds it from Widgets.
  bool get showHealing => _showHealing;
  String get quality => _quality;
  bool get bassBoost => _bassBoost;

  /// Teacher stage recordings play over the soft music that ducks under the
  /// voice (on), or as the cleaned voice alone (off).
  bool get stageMusic => _stageMusic;

  /// Player: show the quote / Devanagari pill and karaoke captions.
  bool get playerCaptions => _playerCaptions;
  Future<void> setPlayerCaptions(bool on) async {
    if (_playerCaptions == on) return;
    _playerCaptions = on;
    await _save(_kPlayerCaptions, on);
    notifyListeners();
  }

  /// Background under the teacher's stage recordings: 'chords' (the
  /// default), 'drone', 'pad', 'bowl', 'bansuri' or 'tanpura'
  /// ([stageMusic] false = voice only).
  String get stageBed => _stageBed;

  /// Extra loudness for the teacher's recordings, in dB: 0, 6 or 12.
  int get voiceBoost => _voiceBoost;
  double get speed => _speed;
  double get practiceVolume => _practiceVolume;
  String get crossfade => _crossfade;
  String get sleepTimer => _sleepTimer;
  bool get downloadOnly => _downloadOnly;
  String get playlist => _playlist;
  String get nowPlaying => _nowPlaying;
  String get nowView => _nowView;
  int get lastTab => _lastTab;
  bool get showSplash => _showSplash;
  bool get needsFirstSetup => !_firstSetupDone;
  String get navShape => _navShape;
  String get navColor => _navColor;
  String get navCorner => _navCorner;
  /// Shortcuts that did nothing when tapped (they only reopened Quick
  /// access) are dropped from saved bars too.
  static const deadNavSlots = {'wordscience', 'search', 'chat', 'ai', 'streak', 'everything', 'routines'};

  List<String> get navSlots {
    final live = [for (final id in _navSlots) if (!deadNavSlots.contains(id)) id];
    return List.unmodifiable(live.isEmpty
        ? const ['connect', 'practice', 'library', 'store', 'profile']
        : live);
  }

  /// Fashion hero look — part082.js `heroStyle()`.
  String get heroStyle => _heroStyle;

  /// Shortcut ids shown in the Normal home Quick actions carousel.
  List<String> get quickActions => List.unmodifiable(_quickActions);

  /// A line pinned for today from admin mode (content/quotes `live`).
  /// Empty uses today's line from [quoteFor].
  String get liveQuote => QuoteStore.instance.live;

  /// Quotes published from admin mode changed — screens that show a quote
  /// rebuild through this notifier.
  void remoteChanged() => notifyListeners();

  /// Lines a person typed to share. Kept on this phone even when unsigned.
  List<String> get sharedThoughts => List.unmodifiable(_sharedThoughts);

  String quoteFor(DateTime day) {
    const fallback = <String>[
      'A quiet word is enough to begin the day.',
      'Without a weapon in hand, words guided the world.',
      'Sit with the sound until the word feels natural to say.',
      'Without a weapon in hand, the enlightened Mahaveer Buddha guided the world, not by the sword, but by the power of Natural Origin Words',
      'What you repeat becomes the path you walk.',
      'Last light is for the word you still need.',
      'Rest is a practice. Let the tone finish.',
    ];
    final published = QuoteStore.instance.lineFor(day);
    if (published.isNotEmpty) return published;
    final i = (day.weekday - 1).clamp(0, 6);
    return fallback[i];
  }

  String get todayQuote {
    final live = liveQuote.trim();
    if (live.isNotEmpty) return live;
    return quoteFor(DateTime.now());
  }

  Future<void> load() async {
    await FashionBgDim.instance.load();
    try {
      final p = await SharedPreferences.getInstance();
      _fashionPlus = p.getBool(_kPlus) ?? true;
      _fashionHome = p.getBool(_kHome) ?? false;
      _normalLook = (p.getInt(_kNormalLook) ?? defaultNormalLook) == 1 ? 1 : 0;
      final savedZen = p.getInt(_kZenStyle) ?? 0;
      // The old "NowssB Sotto" look (zen style 2, look 4) is no longer a
      // theme: its dark Liquid Glass tabs now live inside the Player. A saved
      // Sotto falls back to the default look 0.
      if (savedZen == 2) {
        _zenStyle = 0;
        _fashionHome = false;
        _normalLook = 0;
      } else {
        _zenStyle = _validIndex(savedZen, zenStyleNames.length, fallback: 0);
      }
      _fashionVideo = _validIndex(
        p.getInt(_kVideo) ?? _fashionVideo,
        fashionVideos.length,
        fallback: 1,
      );
      _fashionImage = _validImageIndex(p.getInt(_kImage) ?? _fashionImage);
      _homeBgVideo = _validIndex(
        p.getInt(_kHomeBgVideo) ?? 0,
        homeBgVideos.length,
        fallback: 0,
      );
      final hb = p.getInt(_kHomeBgImage) ?? -1;
      _homeBgImage = hb >= 0 && hb < homeBgImages.length ? hb : -1;
      _eq = p.getString(_kEq) ?? _eq;
      _eqBands = _parseBands(p.getString(_kEqBands));
      _spatial = p.getBool(_kSpatial) ?? _spatial;
      _showHealing = p.getBool(_kHealing) ?? _showHealing;
      _quality = p.getString(_kQuality) ?? _quality;
      _bassBoost = p.getBool(_kBass) ?? _bassBoost;
      _stageMusic = p.getBool(_kStageMusic) ?? _stageMusic;
      _playerCaptions = p.getBool(_kPlayerCaptions) ?? _playerCaptions;
      _stageBed = p.getString(_kStageBed) ?? _stageBed;
      _voiceBoost = p.getInt(_kVoiceBoost) ?? _voiceBoost;
      if (![0, 6, 12].contains(_voiceBoost)) _voiceBoost = 0;
      _speed = p.getDouble(_kSpeed) ?? _speed;
      _practiceVolume = (p.getDouble(_kPracticeVolume) ?? _practiceVolume).clamp(0.0, 1.0);
      _crossfade = p.getString(_kCrossfade) ?? _crossfade;
      _sleepTimer = p.getString(_kSleep) ?? _sleepTimer;
      _downloadOnly = p.getBool(_kDownload) ?? _downloadOnly;
      _playlist = p.getString(_kPlaylist) ?? _playlist;
      _nowPlaying = p.getString(_kNowPlaying) ?? _nowPlaying;
      _nowView = p.getString(_kNowView) ?? _nowView;
      _lastTab = _validIndex(p.getInt(_kLastTab) ?? 0, 5, fallback: 0);
      final shape = p.getString(_kNavShape);
      final color = p.getString(_kNavColor);
      final corner = p.getString(_kNavCorner);
      if (['default', 'pill', 'rect'].contains(shape)) _navShape = shape!;
      if (['glass', 'black'].contains(color)) _navColor = color!;
      if (['rounded', 'edge'].contains(corner)) _navCorner = corner!;
      final slots = p.getStringList(_kNavSlots);
      if (slots != null && slots.isNotEmpty) _navSlots = slots.take(5).toList();
      final hero = p.getString(_kHero);
      if (hero == 'full' || hero == 'tv' || hero == 'plain') {
        _heroStyle = hero!;
      }
      final qa = p.getStringList(_kQuickActions);
      if (qa != null && qa.isNotEmpty) {
        _quickActions = sanitizeQuickActions(qa);
      }
      _sharedThoughts = p.getStringList(_kThoughts) ?? const [];
      final launchedBefore = p.getBool(_kLaunched) ?? false;
      _showSplash = !launchedBefore;
      // A fresh install shows the setup flow once. An app that was already
      // opened before this flow existed counts as set up.
      final setup = p.getBool(_kFirstSetup);
      if (setup == null) {
        // Remember the answer now: this load also marks the app launched,
        // so a later load could not tell a fresh install any more.
        _firstSetupDone = launchedBefore;
        await p.setBool(_kFirstSetup, launchedBefore);
      } else {
        _firstSetupDone = setup;
      }
      await p.setBool(_kLaunched, true);
      notifyListeners();
    } catch (_) {
      // A platform that refuses storage is not a reason to fail to start.
      // The defaults are the safe ones: still backgrounds, pale home.
    }
  }

  /// Ends the first-install setup and applies the chosen home.
  Future<void> completeFirstSetup({required bool nowssbHome}) async {
    _firstSetupDone = true;
    if (_fashionHome != nowssbHome) {
      _fashionHome = nowssbHome;
      _advanceBackgroundTransition();
      await _save(_kHome, nowssbHome);
    }
    await _save(_kFirstSetup, true);
    notifyListeners();
  }

  /// Picks one of the four looks (see [homeLook]).
  Future<void> setHomeLook(int look) async {
    final l = look >= 4 || look < 0 ? 0 : look;
    final fashion = l >= 2;
    final variant = fashion ? (l - 2) : l;
    var changed = false;
    if (!fashion && _normalLook != variant) {
      _normalLook = variant;
      await _saveInt(_kNormalLook, variant);
      changed = true;
    }
    if (fashion && _zenStyle != variant) {
      _zenStyle = variant;
      await _saveInt(_kZenStyle, variant);
      changed = true;
    }
    if (_fashionHome != fashion) {
      _fashionHome = fashion;
      _advanceBackgroundTransition();
      await _save(_kHome, fashion);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> setFashionPlus(bool on) async {
    if (_fashionPlus == on) return;
    _fashionPlus = on;
    _advanceBackgroundTransition();
    await _save(_kPlus, on);
    notifyListeners();
  }

  Future<void> setFashionHome(bool on) async {
    if (_fashionHome == on) return;
    _fashionHome = on;
    _advanceBackgroundTransition();
    await _save(_kHome, on);
    notifyListeners();
  }

  Future<void> setZenStyle(int style) async {
    final next = _validIndex(style, zenStyleNames.length, fallback: 0);
    if (_zenStyle == next) return;
    _zenStyle = next;
    await _saveInt(_kZenStyle, next);
    notifyListeners();
  }

  Future<void> setFashionVideo(int index) async {
    final next = _validIndex(index, fashionVideos.length, fallback: 1);
    if (_fashionVideo == next) return;
    _fashionVideo = next;
    _advanceBackgroundTransition();
    await _saveInt(_kVideo, next);
  }

  Future<void> setFashionImage(int? index) async {
    final next = index == null ? -1 : _validImageIndex(index);
    if (_fashionImage == next) return;
    _fashionImage = next;
    _advanceBackgroundTransition();
    await _saveInt(_kImage, next);
  }

  /// Picks a home background film. Clears any chosen still.
  Future<void> setHomeBgVideo(int index) async {
    final next = _validIndex(index, homeBgVideos.length, fallback: 0);
    if (_homeBgVideo == next && _homeBgImage < 0) return;
    _homeBgVideo = next;
    _homeBgImage = -1;
    _advanceBackgroundTransition();
    notifyListeners();
    await _saveInt(_kHomeBgVideo, next);
    await _saveInt(_kHomeBgImage, -1);
  }

  /// Picks a still home background picture.
  Future<void> setHomeBgImage(int index) async {
    if (index < 0 || index >= homeBgImages.length) return;
    if (_homeBgImage == index) return;
    _homeBgImage = index;
    _advanceBackgroundTransition();
    notifyListeners();
    await _saveInt(_kHomeBgImage, index);
  }

  static int _validIndex(int index, int length, {required int fallback}) =>
      index >= 0 && index < length ? index : fallback;

  static int _validImageIndex(int index) =>
      index >= 0 && index < fashionImages.length ? index : -1;

  Future<void> addSharedThought(String value) async {
    final text = value.trim();
    if (text.isEmpty) return;
    _sharedThoughts = [text, ..._sharedThoughts].take(40).toList();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kThoughts, _sharedThoughts);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setQuickActions(List<String> ids) async {
    final next = sanitizeQuickActions(ids);
    if (listEquals(_quickActions, next)) return;
    _quickActions = next;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kQuickActions, _quickActions);
    } catch (_) {}
    notifyListeners();
  }

  static List<String> sanitizeQuickActions(List<String> ids) {
    final seen = <String>{};
    final out = <String>[];
    for (final id in ids) {
      if (!availableQuickActions.contains(id) || !seen.add(id)) continue;
      out.add(id);
      if (out.length >= 6) break;
    }
    return out.isEmpty ? List<String>.from(defaultQuickActions) : out;
  }

  Future<void> setHeroStyle(String value) async {
    final next = (value == 'full' || value == 'tv') ? value : 'plain';
    if (_heroStyle == next) return;
    _heroStyle = next;
    await _saveString(_kHero, next);
    notifyListeners();
  }

  Future<void> setEq(String value) async {
    _eq = value;
    _eqBands = _bandsForPreset(value);
    await _saveString(_kEq, value);
    await _saveString(_kEqBands, _eqBands.join(','));
    notifyListeners();
  }

  Future<void> setEqBands(List<double> bands) async {
    _eqBands = [
      for (final v in bands.take(5)) v.clamp(-1.0, 1.0),
    ];
    while (_eqBands.length < 5) {
      _eqBands.add(0);
    }
    _eq = 'custom';
    await _saveString(_kEq, _eq);
    await _saveString(_kEqBands, _eqBands.join(','));
    notifyListeners();
  }

  Future<void> setSpatial(bool value) async {
    _spatial = value;
    await _save(_kSpatial, value);
    notifyListeners();
  }

  Future<void> setShowHealing(bool value) async {
    _showHealing = value;
    await _save(_kHealing, value);
    notifyListeners();
  }

  static List<double> _bandsForPreset(String value) {
    return switch (value) {
      'deep' => [0.85, 0.45, 0.0, -0.25, -0.4],
      'bright' => [-0.35, -0.1, 0.2, 0.6, 0.85],
      'focus' => [-0.2, 0.15, 0.75, 0.35, -0.05],
      'custom' => [0.25, 0.55, 0.1, 0.4, 0.65],
      _ => [0, 0, 0, 0, 0],
    };
  }

  static List<double> _parseBands(String? raw) {
    if (raw == null || raw.isEmpty) return const [0, 0, 0, 0, 0];
    final parts = raw.split(',');
    if (parts.length < 5) return const [0, 0, 0, 0, 0];
    return [
      for (final p in parts.take(5))
        double.tryParse(p.trim())?.clamp(-1.0, 1.0) ?? 0,
    ];
  }

  Future<void> setQuality(String value) async {
    _quality = value;
    await _saveString(_kQuality, value);
    notifyListeners();
  }

  bool get qualityHigh => _quality.toLowerCase() == 'high';
  Future<void> toggleQuality() async =>
      setQuality(qualityHigh ? 'Normal' : 'High');
  Future<void> setStageMusic(bool on) async {
    _stageMusic = on;
    await _save(_kStageMusic, on);
    notifyListeners();
  }

  Future<void> setVoiceBoost(int db) async {
    _voiceBoost = [0, 6, 12].contains(db) ? db : 0;
    await _saveInt(_kVoiceBoost, _voiceBoost);
    notifyListeners();
  }

  /// Picks the stage background: 'chords', 'drone', 'pad', 'bowl',
  /// 'bansuri', 'tanpura', or 'voice' (none).
  Future<void> setStageBed(String bed) async {
    if (bed == 'voice') {
      _stageMusic = false;
      await _save(_kStageMusic, false);
    } else {
      _stageMusic = true;
      _stageBed = bed;
      await _save(_kStageMusic, true);
      await _saveString(_kStageBed, bed);
    }
    notifyListeners();
  }

  Future<void> toggleBass() async {
    _bassBoost = !_bassBoost;
    await _save(_kBass, _bassBoost);
    notifyListeners();
  }

  Future<void> setSpeed(double value) async {
    _speed = value;
    await _saveDouble(_kSpeed, value);
    notifyListeners();
  }

  Future<void> setPracticeVolume(double value) async {
    final next = value.clamp(0.0, 1.0);
    if ((_practiceVolume - next).abs() < 0.005) return;
    _practiceVolume = next;
    await _saveDouble(_kPracticeVolume, next);
    notifyListeners();
  }

  Future<void> setCrossfade(String value) async {
    _crossfade = value;
    await _saveString(_kCrossfade, value);
    notifyListeners();
  }

  Future<void> setSleepTimer(String value) async {
    _sleepTimer = value;
    await _saveString(_kSleep, value);
    notifyListeners();
  }

  Future<void> toggleDownloadOnly() async {
    _downloadOnly = !_downloadOnly;
    await _save(_kDownload, _downloadOnly);
    notifyListeners();
  }

  Future<void> setPlaylist(String value) async {
    _playlist = value;
    await _saveString(_kPlaylist, value);
    notifyListeners();
  }

  Future<void> setNowView(String value) async {
    _nowView = value;
    await _saveString(_kNowView, value);
    notifyListeners();
  }

  Future<void> setNowPlaying(String value) async {
    _nowPlaying = value;
    await _saveString(_kNowPlaying, value);
    notifyListeners();
  }

  Future<void> setLastTab(int value) async {
    _lastTab = _validIndex(value, 5, fallback: 0);
    await _saveInt(_kLastTab, _lastTab);
    notifyListeners();
  }

  Future<void> setNavConfig(
      {String? shape,
      String? color,
      String? corner,
      List<String>? slots}) async {
    if (shape != null) _navShape = shape;
    if (color != null) _navColor = color;
    if (corner != null) _navCorner = corner;
    if (slots != null && slots.isNotEmpty) _navSlots = slots.take(5).toList();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kNavShape, _navShape);
      await p.setString(_kNavColor, _navColor);
      await p.setString(_kNavCorner, _navCorner);
      await p.setStringList(_kNavSlots, _navSlots);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> resetNavConfig() => setNavConfig(
        shape: 'default',
        color: 'glass',
        corner: 'rounded',
        slots: ['connect', 'practice', 'library', 'store', 'profile'],
      );

  /// A tab does not change the selected asset, but it should still make the
  /// background arrive gently rather than appearing as a hard cut.
  void fadeBackgroundForNavigation() => _advanceBackgroundTransition();

  void _advanceBackgroundTransition() {
    _backgroundTransition++;
    notifyListeners();
  }

  Future<void> _saveString(String k, String v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(k, v);
    } catch (_) {}
  }

  Future<void> _save(String k, bool v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(k, v);
    } catch (_) {}
  }

  Future<void> _saveDouble(String k, double v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setDouble(k, v);
    } catch (_) {}
  }

  Future<void> _saveInt(String k, int v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(k, v);
    } catch (_) {}
  }
}
