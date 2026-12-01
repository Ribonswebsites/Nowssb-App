/// Tablet layout: breakpoints and the small helpers every page uses to fit a
/// wide screen.
///
/// Phones (under [TabletBp.rail] wide) never see any of this: every helper
/// returns its child untouched there, so the phone layout is exactly the one
/// it always was.
///
///   * under 600      phone: drawer + bottom nav, as before.
///   * 600 to 839     a nav rail on the left (see tablet_frame.dart).
///   * 840 and more   a permanent left sidebar; the homes, the Sound Library
///                    and the player also get a right panel once the centre
///                    is wide enough ([TabletBp.panel]).
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class TabletBp {
  const TabletBp._();

  /// Smallest width that is laid out as a tablet (nav rail).
  static const double rail = 600;

  /// Smallest width with the full sidebar.
  static const double wide = 840;

  /// Smallest centre width (after the sidebar) that also gets a right panel.
  static const double panel = 980;

  /// Width of the sidebar and the rail.
  static const double sidebarWidth = 256;
  static const double railWidth = 84;

  /// Width of the right panel.
  static const double panelWidth = 300;

  /// Widest the centre panel gets on a page without a right panel.
  static const double page = 720;

  /// Reading width for pages that are one column of panes and rows.
  static const double content = 760;

  /// Width for forms, sign-in and checkout-like pages.
  static const double form = 560;

  /// Width cap for bottom sheets and custom pop-ups.
  static const double sheet = 640;
}

enum TabletWidth { phone, rail, wide }

TabletWidth tabletWidthFor(double width) => width >= TabletBp.wide
    ? TabletWidth.wide
    : width >= TabletBp.rail
        ? TabletWidth.rail
        : TabletWidth.phone;

/// True when the screen this context draws on is a tablet. Reads the
/// app-wide [TabletScope] first (the centre pane is narrower than the
/// screen), then the media width.
bool isTablet(BuildContext context) {
  final scope = TabletScope.maybeOf(context);
  if (scope != null) return scope.width != TabletWidth.phone;
  return MediaQuery.sizeOf(context).width >= TabletBp.rail;
}

/// Grid columns: [phone] on a phone, else as many [minTile]-wide tiles as
/// fit [width] (never fewer than [phone], never more than [max]).
int tabletColumns(BuildContext context, double width,
    {required int phone, double minTile = 180, int max = 6}) {
  if (!isTablet(context)) return phone;
  return math.max(phone, math.min(max, (width / minTile).floor()));
}

/// The app-wide tablet state, published by TabletFrame above the navigator.
class TabletScope extends InheritedWidget {
  const TabletScope({
    super.key,
    required this.width,
    required this.framed,
    required super.child,
  });

  /// The screen's width class (not the centre pane's).
  final TabletWidth width;

  /// True while the sidebar or rail is showing beside the pages, so the
  /// shell hides its own bottom nav and mini player.
  final bool framed;

  static TabletScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabletScope>();

  /// Is the sidebar / rail on screen right now?
  static bool framedOf(BuildContext context) => maybeOf(context)?.framed ?? false;

  @override
  bool updateShouldNotify(TabletScope old) =>
      old.width != width || old.framed != framed;
}

/// Centres [child] at [maxWidth] on a tablet. A phone gets [child] as is.
///
/// Uses padding rather than a loose box so a scroll view keeps tight
/// constraints (and its scroll bar sits at the content's edge).
class TabletContent extends StatelessWidget {
  const TabletContent({
    super.key,
    required this.child,
    this.maxWidth = TabletBp.content,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!isTablet(context)) return child;
    return LayoutBuilder(builder: (context, c) {
      if (!c.hasBoundedWidth || c.maxWidth <= maxWidth) return child;
      final side = (c.maxWidth - maxWidth) / 2;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: child,
      );
    });
  }
}

/// A sliver version of [TabletContent] for CustomScrollViews.
class SliverTabletContent extends StatelessWidget {
  const SliverTabletContent({
    super.key,
    required this.sliver,
    this.maxWidth = TabletBp.content,
  });

  final Widget sliver;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!isTablet(context)) return sliver;
    return SliverLayoutBuilder(builder: (context, c) {
      final w = c.crossAxisExtent;
      if (w <= maxWidth) return sliver;
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: (w - maxWidth) / 2),
        sliver: sliver,
      );
    });
  }
}

/// Caps a full-screen pop-up or sheet at [maxWidth] on a tablet, keeping
/// it full height (tight constraints) so a sheet that lays itself out at
/// the bottom still does. A phone gets [child] as is. Taps beside the
/// capped pop-up land on its route's barrier.
class TabletSheet extends StatelessWidget {
  const TabletSheet({
    super.key,
    required this.child,
    this.maxWidth = TabletBp.sheet,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (!isTablet(context)) return child;
    return LayoutBuilder(builder: (context, c) {
      if (!c.hasBoundedWidth || c.maxWidth <= maxWidth) return child;
      return Align(
        alignment: alignment,
        child: SizedBox(
          width: maxWidth,
          height: c.hasBoundedHeight ? c.maxHeight : null,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(maxWidth, MediaQuery.sizeOf(context).height),
            ),
            child: child,
          ),
        ),
      );
    });
  }
}

/// [AspectRatio] that does not blow a picture up on a tablet: there the box
/// keeps the full width but is at most [maxHeight] tall (the picture, set
/// to cover, is cropped wider instead of growing). A phone gets a plain
/// [AspectRatio], so its layout is exactly what it was.
class TabletAspectRatio extends StatelessWidget {
  const TabletAspectRatio({
    super.key,
    required this.aspectRatio,
    this.child,
    this.maxHeight,
    this.keepShape = false,
  });

  /// Keep the true aspect ratio on a tablet: a box that would be taller than
  /// [maxHeight] gets narrower instead (centred), for things drawn to their
  /// box's width, like a device frame and the text on its screen.
  final bool keepShape;

  final double aspectRatio;
  final Widget? child;

  /// Defaults to 560 for portrait boxes and 420 for the rest.
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    if (!isTablet(context)) return AspectRatio(aspectRatio: aspectRatio, child: child);
    // The cap grows with the screen: on a big tablet a fixed 420 turned a
    // full-width picture into a thin strip cropped from its middle.
    final screenH = MediaQuery.sizeOf(context).height;
    final base = math.max(maxHeight ?? (aspectRatio < 1 ? 560 : 420),
        screenH * (aspectRatio < 1 ? 0.62 : 0.45));
    if (keepShape) {
      final cap = base;
      return LayoutBuilder(builder: (context, c) {
        final w = c.hasBoundedWidth ? c.maxWidth : cap * aspectRatio;
        final width = math.min(w, cap * aspectRatio);
        return Center(
          child: SizedBox(width: width, child: AspectRatio(aspectRatio: aspectRatio, child: child)),
        );
      });
    }
    return _CappedAspect(
      aspectRatio: aspectRatio,
      maxHeight: base,
      child: child,
    );
  }
}

class _CappedAspect extends SingleChildRenderObjectWidget {
  const _CappedAspect({required this.aspectRatio, required this.maxHeight, super.child});
  final double aspectRatio;
  final double maxHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCappedAspect(aspectRatio, maxHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderCappedAspect r) {
    r
      ..aspectRatio = aspectRatio
      ..maxHeight = maxHeight;
  }
}

class _RenderCappedAspect extends RenderProxyBox {
  _RenderCappedAspect(this._aspectRatio, this._maxHeight);

  double _aspectRatio;
  set aspectRatio(double v) {
    if (v == _aspectRatio) return;
    _aspectRatio = v;
    markNeedsLayout();
  }

  double _maxHeight;
  set maxHeight(double v) {
    if (v == _maxHeight) return;
    _maxHeight = v;
    markNeedsLayout();
  }

  Size _sizeFor(BoxConstraints c) {
    if (c.isTight) return c.smallest;
    var w = c.maxWidth;
    double h;
    if (w.isFinite) {
      h = math.min(w / _aspectRatio, _maxHeight);
    } else {
      h = math.min(c.maxHeight, _maxHeight);
      w = h * _aspectRatio;
    }
    if (h > c.maxHeight) {
      h = c.maxHeight;
      if (!c.maxWidth.isFinite) w = h * _aspectRatio;
    }
    return c.constrain(Size(w, h));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      height.isFinite ? height * _aspectRatio : 0;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      height.isFinite ? height * _aspectRatio : 0;
  @override
  double computeMinIntrinsicHeight(double width) =>
      width.isFinite ? math.min(width / _aspectRatio, _maxHeight) : 0;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      width.isFinite ? math.min(width / _aspectRatio, _maxHeight) : 0;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _sizeFor(constraints);

  @override
  void performLayout() {
    size = _sizeFor(constraints);
    child?.layout(BoxConstraints.tight(size));
  }
}

/// True on a device whose shortest side is a tablet's (600+ logical px).
///
/// Reads the physical DISPLAY first: before the first frame on Android the
/// view can still be 0x0, and once the app is portrait-locked a landscape
/// tablet letterboxes it to a narrow strip, so the view alone would call a
/// tablet a phone and keep it locked (the letterbox Ribon saw on his
/// client's tablet). The display is the whole panel either way.
bool isTabletDevice() {
  final d = WidgetsBinding.instance.platformDispatcher;
  var shortest = 0.0;
  for (final disp in d.displays) {
    if (disp.devicePixelRatio <= 0 || disp.size.isEmpty) continue;
    shortest = math.max(shortest, (disp.size / disp.devicePixelRatio).shortestSide);
  }
  for (final v in d.views) {
    if (v.devicePixelRatio <= 0 || v.physicalSize.isEmpty) continue;
    shortest = math.max(shortest, (v.physicalSize / v.devicePixelRatio).shortestSide);
  }
  return shortest >= TabletBp.rail;
}

/// Phones stay portrait; a tablet turns freely. Safe to call again: the
/// first call can run before Android has reported the display, so main()
/// repeats it after the first frame.
Future<void> applyOrientationPolicy() async {
  final tablet = isTabletDevice();
  if (_orientationTablet == tablet) return;
  _orientationTablet = tablet;
  await SystemChrome.setPreferredOrientations(
      tablet ? DeviceOrientation.values : const [DeviceOrientation.portraitUp]);
}

bool? _orientationTablet;

/// [tabletColumns] for the width of the pane this context draws in.
int tabletColumnsOf(BuildContext context,
        {required int phone, double minTile = 180, int max = 6}) =>
    tabletColumns(context, MediaQuery.sizeOf(context).width,
        phone: phone, minTile: minTile, max: max);


/// Tablet: lays named sections side by side.
///
/// [shown] is a page's list of sections (LSection widgets, as the UI Editor
/// lays them out). Each pair in [pairs] whose two ids follow each other in
/// [shown] becomes one row of two columns (flex from [flex], default 1:1),
/// once the pane is at least [minWidth] wide. Anything else, and every phone,
/// is returned as it was, so nothing is removed or reordered.
List<Widget> tabletPairs(
  BuildContext context,
  List<Widget> shown, {
  required String Function(Widget w) idOf,
  required List<(String, String)> pairs,
  Map<String, int> flex = const {},
  double minWidth = 860,
  double gap = 0,
}) {
  if (!isTablet(context) || MediaQuery.sizeOf(context).width < minWidth) return shown;
  final out = <Widget>[];
  for (var i = 0; i < shown.length; i++) {
    final a = idOf(shown[i]);
    if (i + 1 < shown.length) {
      final b = idOf(shown[i + 1]);
      if (pairs.contains((a, b))) {
        out.add(Row(
          key: ValueKey('tablet-pair-$a-$b'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: flex[a] ?? 1, child: shown[i]),
            if (gap > 0) SizedBox(width: gap),
            Expanded(flex: flex[b] ?? 1, child: shown[i + 1]),
          ],
        ));
        i++;
        continue;
      }
    }
    out.add(shown[i]);
  }
  return out;
}

/// Tablet: [children] as a grid of equal-width tiles, as many columns as
/// fit [minTile] (at most [max]), in reading order. Rows keep each tile's
/// own height. Use on a tablet only; a phone keeps its own column.
class TabletTiles extends StatelessWidget {
  const TabletTiles({super.key, required this.children, this.minTile = 400, this.max = 3, this.gap = 12});
  final List<Widget> children;
  final double minTile;
  final int max;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = math.max(1, math.min(max, ((c.maxWidth + gap) / (minTile + gap)).floor()));
        if (cols == 1) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
        }
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var k = 0; k < cols; k++) ...[
              if (k > 0) SizedBox(width: gap),
              Expanded(child: i + k < children.length ? children[i + k] : const SizedBox.shrink()),
            ],
          ]));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      });
}
