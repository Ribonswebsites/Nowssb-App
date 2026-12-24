/// The full-screen update experience, the "Update available" banner and the
/// required-update cover. All three only display [NwsbUpdater]; closing any of
/// them never stops a download (see lib/app_update.dart).
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';

import '../admin/template/editable.dart';
import '../app_update.dart';
import '../theme/tokens.dart';
import 'app_thinking_loader.dart';
import 'nowssb_update_screen.dart';
import 'nwsb_icon.dart';

const _bannerHeight = 52.0;

/// Wraps the app (MaterialApp.builder). While an update is pending a slim
/// banner sits under the status bar — the child's top inset grows by the
/// banner's height so nothing is covered — and a required update covers the
/// app completely. The child is always at the same place in the tree, so
/// showing or hiding the banner never rebuilds the navigator's state.
class NwsbUpdateLayer extends StatelessWidget {
  const NwsbUpdateLayer({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final updater = NwsbUpdater.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: updater.blocking,
      builder: (context, blocking, _) => ValueListenableBuilder<bool>(
        valueListenable: updater.bannerVisible,
        builder: (context, banner, _) {
          final mq = MediaQuery.of(context);
          final inset = banner && !blocking ? _bannerHeight : 0.0;
          return Stack(children: [
            MediaQuery(
              data: inset == 0
                  ? mq
                  : mq.copyWith(
                      padding: mq.padding.copyWith(top: mq.padding.top + inset),
                      viewPadding: mq.viewPadding.copyWith(top: mq.viewPadding.top + inset),
                    ),
              child: child,
            ),
            if (inset > 0)
              Positioned(
                top: mq.padding.top,
                left: 0,
                right: 0,
                height: _bannerHeight,
                child: _UpdateBanner(onTap: () {
                  final ctx = navigatorKey.currentContext;
                  if (ctx != null) showNwsbUpdateDialog(ctx);
                }),
              ),
            if (blocking) const Positioned.fill(child: _RequiredUpdateScreen()),
          ]);
        },
      ),
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final updater = NwsbUpdater.instance;
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: const Color(0xCC000000),
          child: InkWell(
            onTap: onTap,
            child: AnimatedBuilder(
              animation: updater,
              builder: (context, _) {
                final p = updater.progress;
                final String label;
                switch (updater.phase) {
                  case NwsbUpdatePhase.downloading:
                    label = p == null ? 'Downloading update…' : 'Downloading update · ${(p * 100).floor()}%';
                  case NwsbUpdatePhase.retrying:
                    label = 'Update paused — reconnecting…';
                  case NwsbUpdatePhase.verifying:
                    label = 'Checking update…';
                  case NwsbUpdatePhase.ready:
                  case NwsbUpdatePhase.installing:
                    label = 'Update ready — tap to install';
                  case NwsbUpdatePhase.failed:
                    label = 'Update paused — tap to continue';
                  case NwsbUpdatePhase.idle:
                    label = 'Update available — tap to update';
                }
                return Stack(children: [
                  if (updater.busy && p != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: LinearProgressIndicator(
                        value: p,
                        minHeight: 2,
                        color: NwsbColors.goldLight,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  const Positioned(
                    left: 8,
                    bottom: 4,
                    child: AppThinkingLoader(size: 12, state: OrbState.composing, blackCircle: true, circlePad: 2),
                  ),
                  Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const NwsbIcon(NwsbMarks.update, size: 12, color: Colors.black, strokeWidth: 1.6),
                      ),
                      const SizedBox(width: 8),
                      EditableLabel(
                        'update_prompt.UpdateBanner',
                        label,
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ]),
                  ),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }
}

bool _dialogOpen = false;

/// Shows the full-screen update experience (once at a time). Closing it any way
/// other than installing counts as "Not now" — remembered in memory only.
Future<void> showNwsbUpdateDialog(BuildContext context) async {
  if (_dialogOpen || NwsbUpdater.instance.available == null) return;
  _dialogOpen = true;
  NwsbUpdater.instance.prompted();
  try {
    await Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        fullscreenDialog: true,
        opaque: true,
        barrierColor: const Color(0xFF0D1230),
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (routeContext, _, __) => NowssBUpdateScreen(
          requiredUpdate: NwsbUpdater.instance.required,
          onDismiss: () => Navigator.of(routeContext).maybePop(),
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  } finally {
    _dialogOpen = false;
    NwsbUpdater.instance.dismissed();
  }
}

bool get nwsbUpdateDialogOpen => _dialogOpen;

/// Covers the app when this build is below the manifest's minBuild.
class _RequiredUpdateScreen extends StatelessWidget {
  const _RequiredUpdateScreen();

  @override
  Widget build(BuildContext context) {
    return const NowssBUpdateScreen(requiredUpdate: true);
  }
}
