/// Daily Life shell: silk motion, tabs, first-run guide, glass bottom bar.
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/settings.dart';
import 'daily_life_assets.dart';
import 'daily_life_glass.dart';
import 'daily_life_guide.dart';
import 'daily_life_home.dart';
import 'daily_life_meditations.dart';
import 'daily_life_pages.dart';
import 'daily_life_store.dart';
import 'daily_life_theme.dart';

String dailyLifeFirstName() {
  final saved = nowssbDisplayName.value.trim();
  if (saved.isNotEmpty) return saved.split(RegExp(r'\s+')).first;
  try {
    final auth = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (auth.isNotEmpty) return auth.split(RegExp(r'\s+')).first;
  } catch (_) {}
  return 'friend';
}

Future<void> openDailyLife(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const DailyLifeShell()),
  );
}

class DailyLifeShell extends StatefulWidget {
  const DailyLifeShell({super.key});

  @override
  State<DailyLifeShell> createState() => _DailyLifeShellState();
}

class _DailyLifeShellState extends State<DailyLifeShell>
    with TickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat(reverse: true);
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  int _tab = 0;
  String? _category;
  bool _guide = false;
  bool _ready = false;
  bool _warmed = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await DailyLifeStore.instance.load();
    if (!mounted) return;
    setState(() {
      _ready = true;
      _guide = !DailyLifeStore.instance.guideSeen;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_warmed) return;
    _warmed = true;
    for (final asset in DailyLifeAssets.all) {
      precacheImage(AssetImage(asset), context, onError: (_, __) {});
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    _shine.dispose();
    super.dispose();
  }

  void _openMenu() {
    showDailyLifeMenu(
      context,
      onGuide: () => setState(() => _guide = true),
      onMeditations: () => setState(() {
        _tab = 1;
        _category = null;
      }),
      onHome: () => setState(() {
        _tab = 0;
        _category = null;
      }),
      onCloseDailyLife: () => Navigator.of(context).maybePop(),
    );
  }

  void _goTab(int i) {
    setState(() {
      _tab = i;
      if (i != 1) _category = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _drift.stop();
      _shine.stop();
    }
    final name = dailyLifeFirstName();
    return PopScope(
      canPop: _tab == 0 && !_guide,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_guide) {
          setState(() => _guide = false);
          return;
        }
        if (_tab != 0) _goTab(0);
      },
      child: Scaffold(
        backgroundColor: DailyLifeColors.orange,
        body: !_ready
            ? const ColoredBox(
                color: Color(DailyLifeAssets.silkFallback),
                child: SizedBox.expand(),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  if (_tab == 0) ...[
                    DailyLifeSilkBackdrop(animation: _drift),
                    DailyLifeShine(animation: _shine),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x33000000), Color(0x00000000), Color(0x66000000)],
                        ),
                      ),
                    ),
                  ],
                  IndexedStack(
                    index: _tab,
                    children: [
                      DailyLifeHomeTab(
                        name: name,
                        onMenu: _openMenu,
                        onRecommended: () => setState(() {
                          _tab = 1;
                          _category = null;
                        }),
                        onCategory: (c) => setState(() {
                          _tab = 1;
                          _category = c;
                        }),
                        onOpenMeditations: () => setState(() {
                          _tab = 1;
                          _category = null;
                        }),
                      ),
                      DailyLifeMeditationsTab(
                        key: ValueKey('meditations-${_category ?? 'all'}'),
                        onBack: () => _goTab(0),
                        onMenu: _openMenu,
                        category: _category,
                      ),
                      DailyLifeBreathTab(onMenu: _openMenu),
                      DailyLifeSavedTab(
                        onMenu: _openMenu,
                        onOpenMeditations: () => _goTab(1),
                      ),
                      DailyLifeProfileTab(
                        name: name,
                        onMenu: _openMenu,
                        onGuide: () => setState(() => _guide = true),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 28,
                    right: 28,
                    bottom: 18 + MediaQuery.paddingOf(context).bottom,
                    child: _DailyLifeBottomBar(index: _tab, onPick: _goTab),
                  ),
                  if (_guide)
                    DailyLifeGuideScreen(
                      onDone: () => setState(() => _guide = false),
                    ),
                ],
              ),
      ),
    );
  }
}

class _DailyLifeBottomBar extends StatelessWidget {
  const _DailyLifeBottomBar({required this.index, required this.onPick});

  final int index;
  final ValueChanged<int> onPick;

  static const _icons = <IconData>[
    Icons.spa_outlined,
    Icons.self_improvement_outlined,
    Icons.air_rounded,
    Icons.bookmark_border_rounded,
    Icons.person_outline_rounded,
  ];

  static const _labels = <String>[
    'Home',
    'Meditations',
    'Breath',
    'Saved',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return DailyLifeGlass(
      radius: 36,
      blur: 22,
      fill: const Color(0x40FFFFFF),
      border: const Color(0x73FFFFFF),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < _icons.length; i++)
            DailyLifeRoundGlass(
              tooltip: _labels[i],
              selected: index == i,
              onTap: () => onPick(i),
              size: 48,
              child: Icon(
                _icons[i],
                color: index == i ? DailyLifeColors.ink : DailyLifeColors.white,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}
