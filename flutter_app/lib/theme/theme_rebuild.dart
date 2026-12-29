/// Rebuilds every mounted widget after Grove ↔ Classic changes.
///
/// Screens read [groveOn] (a global getter) while they build. Most of them
/// never listen to [Settings], and many of those widgets are `const`, so a
/// parent rebuild leaves the old look on screen until something else happens
/// to rebuild that element — sometimes minutes later, often never.
///
/// Marking the whole tree dirty forces every `build` to read the new value
/// on the next frame, including off-stage tabs, pushed routes and overlays.
library;

import 'package:flutter/widgets.dart';

/// Schedules a rebuild of the entire mounted tree. Safe to call when no
/// widgets are attached (tests, startup).
void rebuildThemedApp() {
  final root = WidgetsBinding.instance.rootElement;
  if (root == null) return;

  void visit(Element element) {
    if (!element.mounted) return;
    element.markNeedsBuild();
    element.visitChildren(visit);
  }

  visit(root);
}
