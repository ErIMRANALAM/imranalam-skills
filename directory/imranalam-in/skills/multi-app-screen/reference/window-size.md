# Window size classes and the two-pane split

A Flutter example to adapt to the project.

```dart
import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

/// Material 3 window size classes by width (logical pixels).
enum WindowSize {
  /// Phones, folded foldables, narrow split-screen.
  compact,

  /// Small tablets in portrait, unfolded book-style foldables.
  medium,

  /// Tablets in landscape, large tablets in either orientation, desktops.
  expanded;

  static WindowSize of(double width) =>
      width >= 840 ? expanded : (width >= 600 ? medium : compact);
}

/// How a screen is split into a primary pane (e.g. the library) and a
/// secondary pane (e.g. the open document).
@immutable
class PaneSplit {
  const PaneSplit({required this.primaryWidth, required this.gap});

  /// Width of the primary pane, which sits on the reading-start side.
  final double primaryWidth;

  /// Space between the panes: a hinge's width on foldables, 0 otherwise
  /// (callers draw a hairline divider then).
  final double gap;

  @override
  bool operator ==(Object other) =>
      other is PaneSplit && other.primaryWidth == primaryWidth && other.gap == gap;

  @override
  int get hashCode => Object.hash(primaryWidth, gap);

  @override
  String toString() => 'PaneSplit(primary: $primaryWidth, gap: $gap)';
}

/// Decides whether to show two panes and where to split.
///
/// - A vertical hinge, or a fold that is half-opened (book posture), splits
///   the screen exactly at the feature, so no content sits under the hinge.
/// - Otherwise, from [WindowSize.expanded] width, the primary pane gets
///   [primaryFraction] of the width, clamped to [minPrimary]..[maxPrimary].
/// - Returns null for a single pane.
///
/// [features] are in the same coordinates as [size] (full-screen widgets can
/// pass `MediaQuery.displayFeaturesOf(context)` directly). In right-to-left
/// layouts the primary pane is on the physical right, so its width is the
/// space to the right of the hinge.
PaneSplit? twoPaneSplit(
  Size size,
  List<DisplayFeature> features, {
  TextDirection textDirection = TextDirection.ltr,
  double primaryFraction = 0.4,
  double minPrimary = 360,
  double maxPrimary = 460,
}) {
  for (final f in features) {
    final separates = f.type == DisplayFeatureType.hinge ||
        (f.type == DisplayFeatureType.fold && f.state == DisplayFeatureState.postureHalfOpened);
    final b = f.bounds;
    final vertical = b.top <= 0 && b.bottom >= size.height && b.width < size.width / 2;
    if (!separates || !vertical) continue;
    final left = b.left.clamp(0.0, size.width);
    final right = (size.width - b.right).clamp(0.0, size.width);
    // Each side needs room for a usable pane.
    if (left < 280 || right < 280) continue;
    return PaneSplit(
      primaryWidth: textDirection == TextDirection.rtl ? right : left,
      gap: b.width,
    );
  }
  if (WindowSize.of(size.width) != WindowSize.expanded) return null;
  final primary = (size.width * primaryFraction).clamp(minPrimary, maxPrimary);
  return PaneSplit(primaryWidth: primary.toDouble(), gap: 0);
}

/// Horizontal padding that centers content of at most [maxWidth] in a
/// full-width scroll view (so the scrollbar and over-scroll stay at the
/// screen edge), but never less than [min].
double readableInset(BuildContext context, {double maxWidth = 720, double min = 16}) =>
    math.max(min, (MediaQuery.sizeOf(context).width - maxWidth) / 2);

/// Centers [child] and caps its width so lines and rows stay easy to scan
/// on tablets (settings rows, search results, onboarding text).
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}
```
