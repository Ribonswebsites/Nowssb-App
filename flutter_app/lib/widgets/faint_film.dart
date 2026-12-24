/// The one background film for the whole app, mounted once under the
/// navigator so it does not restart when a page opens.
library;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// While a store word page is open, the app's one background film is
/// hidden and does not play. Released when the page is popped. This does
/// not change Still / Moving ([Settings.fashionPlus]).
class FaintFilmPause {
  FaintFilmPause._();
  static final ValueNotifier<int> _holds = ValueNotifier(0);
  static Listenable get listenable => _holds;
  static bool get paused => _holds.value > 0;
  static void hold() => _holds.value++;
  static void release() {
    if (_holds.value > 0) _holds.value--;
  }

  @visibleForTesting
  static void debugReset() => _holds.value = 0;
}

class FaintFilm extends StatelessWidget {
  const FaintFilm({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(color: NwsbColors.deep);
  }
}
