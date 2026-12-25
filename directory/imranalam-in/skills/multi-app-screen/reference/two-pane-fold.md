# Two panes around a hinge or fold

A Flutter example to adapt to the project.

```dart
import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';

/// Width at which screens switch from one column to two panes. This covers
/// iPads (portrait and landscape), Android tablets, unfolded foldables in
/// landscape and phones in landscape. Below it each pane would be under about
/// 330 dp, which truncates the cards, so e.g. a 669 dp-wide unfolded phone in
/// portrait stays a single (centred) column.
const double kTwoPaneMinWidth = 720;

/// Widest a single reading column is allowed to get before it is centred.
const double kContentMaxWidth = 640;

/// Horizontal page margin on compact screens.
const double kPageMargin = 22;

bool isTwoPaneWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kTwoPaneMinWidth;

/// A fold or hinge that cuts the window in two.
class _Fold {
  const _Fold(this.axis, this.start, this.end);

  /// [Axis.vertical] means the window is split into a left and a right half;
  /// [Axis.horizontal] means a top and a bottom half.
  final Axis axis;

  /// Extent of the first half, measured along the split axis.
  final double start;

  /// Where the second half begins along the split axis.
  final double end;
}

/// Finds a hinge (always) or a half-opened fold that splits [size], if any.
_Fold? _foldFor(BuildContext context, Size size) {
  for (final feature in MediaQuery.displayFeaturesOf(context)) {
    final isHinge = feature.type == DisplayFeatureType.hinge;
    final isFold = feature.type == DisplayFeatureType.fold;
    if (!isHinge && !isFold) continue;
    // A fold that is lying flat is just a big screen; only react to a hinge
    // or to a fold the user has half-opened (book / laptop posture).
    if (isFold && feature.state != DisplayFeatureState.postureHalfOpened) {
      continue;
    }
    final b = feature.bounds;
    if (b.height > b.width) {
      final spansWindow = b.height >= size.height * .9;
      final nearMiddle =
          b.left > size.width * .25 && b.right < size.width * .75;
      if (spansWindow && nearMiddle) {
        return _Fold(Axis.vertical, b.left, b.right);
      }
    } else {
      final spansWindow = b.width >= size.width * .9;
      final nearMiddle =
          b.top > size.height * .25 && b.bottom < size.height * .75;
      if (spansWindow && nearMiddle) {
        return _Fold(Axis.horizontal, b.top, b.bottom);
      }
    }
  }
  return null;
}

/// A scrolling column whose content is centred and capped at [maxWidth] on
/// wide screens, while still letting the whole width scroll.
class CenteredList extends StatelessWidget {
  const CenteredList({
    required this.children,
    this.maxWidth = kContentMaxWidth,
    this.padding = const EdgeInsets.fromLTRB(kPageMargin, 16, kPageMargin, 28),
    this.onRefresh,
    super.key,
  });

  final List<Widget> children;
  final double maxWidth;
  final EdgeInsets padding;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = ((constraints.maxWidth - maxWidth) / 2).clamp(
        0.0,
        double.infinity,
      );
      final list = ListView(
        padding: padding.copyWith(
          left: padding.left + side,
          right: padding.right + side,
        ),
        children: children,
      );
      return onRefresh == null
          ? list
          : RefreshIndicator(onRefresh: onRefresh!, child: list);
    },
  );
}

/// Lays a screen out as one column on phones and as two independently
/// scrolling panes on tablets, unfolded foldables and landscape phones.
///
/// When the window is split by a hinge, or by a half-opened fold, the panes are
/// aligned to the two halves so nothing is drawn across the crease: side by
/// side for a vertical crease, stacked for a horizontal one (tabletop/laptop).
class AdaptiveTwoPane extends StatelessWidget {
  const AdaptiveTwoPane({
    required this.compact,
    required this.primary,
    required this.secondary,
    this.onRefresh,
    this.padding = const EdgeInsets.fromLTRB(kPageMargin, 16, kPageMargin, 28),
    this.primaryFlex = 5,
    this.secondaryFlex = 4,
    this.secondaryTopInset = 0,
    super.key,
  });

  /// Everything, in reading order, for the single-column layout.
  final List<Widget> compact;

  /// First pane (left, or top when split horizontally).
  final List<Widget> primary;

  /// Second pane (right, or bottom when split horizontally).
  final List<Widget> secondary;

  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;
  final int primaryFlex;
  final int secondaryFlex;

  /// Extra space above the second pane so its first item lines up with the
  /// first pane's main content rather than its header.
  final double secondaryTopInset;

  static const double _gutter = 24;

  Widget _pane(List<Widget> children, EdgeInsets padding) => CenteredList(
    maxWidth: double.infinity,
    padding: padding,
    onRefresh: onRefresh,
    children: children,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final fold = _foldFor(context, size);
      final p = padding;

      if (fold != null && fold.axis == Axis.vertical) {
        final crease = (fold.end - fold.start).clamp(0.0, double.infinity);
        return Row(
          children: [
            SizedBox(
              width: fold.start.clamp(0.0, size.width),
              child: _pane(primary, p),
            ),
            SizedBox(width: crease),
            Expanded(
              child: _pane(
                secondary,
                p.copyWith(top: p.top + secondaryTopInset),
              ),
            ),
          ],
        );
      }

      if (fold != null && fold.axis == Axis.horizontal) {
        final crease = (fold.end - fold.start).clamp(0.0, double.infinity);
        return Column(
          children: [
            SizedBox(
              height: fold.start.clamp(0.0, size.height),
              child: _pane(primary, p.copyWith(bottom: 12)),
            ),
            SizedBox(height: crease),
            Expanded(child: _pane(secondary, p.copyWith(top: 12))),
          ],
        );
      }

      if (size.width >= kTwoPaneMinWidth) {
        return Row(
          children: [
            Expanded(
              flex: primaryFlex,
              child: _pane(primary, p.copyWith(right: _gutter / 2)),
            ),
            Expanded(
              flex: secondaryFlex,
              child: _pane(
                secondary,
                p.copyWith(left: _gutter / 2, top: p.top + secondaryTopInset),
              ),
            ),
          ],
        );
      }

      return CenteredList(padding: p, onRefresh: onRefresh, children: compact);
    },
  );
}

/// Caps [child] at [maxWidth] and centres it horizontally. For fixed bars such
/// as a bottom action button, where a full-width control looks stretched on a
/// tablet.
class ContentFrame extends StatelessWidget {
  const ContentFrame({
    required this.child,
    this.maxWidth = kContentMaxWidth,
    super.key,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
```
