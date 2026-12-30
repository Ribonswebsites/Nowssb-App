/// Guards for the crash / lag causes: decoder ceiling, pool bypasses, and
/// the Google sign-in wait.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/media/video_pool.dart';

void main() {
  test('the decoder ceiling stays inside what a phone can hold', () {
    expect(VideoPool.maxLive, lessThanOrEqualTo(8));
    expect(VideoPool.maxLiveGlassHome, lessThanOrEqualTo(VideoPool.maxLive));
    expect(VideoPool.openAtOnce, lessThanOrEqualTo(3));
  });

  test('Google sign-in does not revoke the grant before the picker', () {
    for (final path in [
      'lib/screens/auth_gate.dart',
      'lib/screens/nwsb_sign_in_sheet.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src, isNot(contains('_google.disconnect()')),
          reason: '$path still disconnects Google before sign-in');
      expect(src, contains('_google.signOut()'));
      expect(src, contains('_google.signIn()'));
    }
  });

  test('login and player loops go through the pool, not raw controllers', () {
    const pooled = [
      'lib/widgets/login_stage.dart',
      'lib/screens/player_pre_entry_screen.dart',
      'lib/screens/player_sotto.dart',
      'lib/screens/player_dycp_kit.dart',
      'lib/screens/ultra/ultra_nav.dart',
      'lib/screens/sotto/sotto_live_practice.dart',
      'lib/widgets/listen_speak_visuals.dart',
      'lib/widgets/sections/glassy_carousel_section.dart',
    ];
    for (final path in pooled) {
      final src = File(path).readAsStringSync();
      expect(src, isNot(contains('VideoPlayerController.asset')),
          reason: '$path still opens a decoder the pool cannot see');
      expect(src, isNot(contains('VideoPlayerController.file')),
          reason: '$path still opens a decoder the pool cannot see');
    }
    expect(
      File('lib/widgets/login_stage.dart').readAsStringSync(),
      contains('PooledMutedLoop'),
    );
  });

  test('startup does not wait on the referral network', () {
    final src = File('lib/data/earn_wallet.dart').readAsStringSync();
    expect(src, contains('unawaited(_pullFirebaseRewards())'));
    expect(src, isNot(contains('await _pullFirebaseRewards()')));
  });
}
