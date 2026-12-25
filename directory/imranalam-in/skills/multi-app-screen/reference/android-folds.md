# Android folds as test devices

A Flutter example to adapt to the project.

```dart
// Android fold screens for widget tests: copy to the project's test/ folder and run every
// screen on each of `androidFolds`. Sizes are in dp, as Flutter sees them (pixels / density).
//
// The 1:1 and 4:3 entries are the emulator profiles Google Play asks for screenshots from
// (`foldable_1_1`, `foldable_4_3`), measured on 2026-12-25. Android reports their crease as a
// zero-width fold in the middle of the inner screen.
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType, Rect, Size;

class FoldDevice {
  const FoldDevice(this.name, this.size, [this.features = const []]);
  final String name;
  final Size size;
  final List<DisplayFeature> features;
}

const _flat = DisplayFeatureState.postureFlat;
const _half = DisplayFeatureState.postureHalfOpened;

/// A zero-width crease running top to bottom (book) or side to side (tabletop).
DisplayFeature _crease(Size s, DisplayFeatureState state, {bool tabletop = false}) => DisplayFeature(
      bounds: tabletop ? Rect.fromLTWH(0, s.height / 2, s.width, 0) : Rect.fromLTWH(s.width / 2, 0, 0, s.height),
      type: DisplayFeatureType.fold,
      state: state,
    );

const squareInner = Size(864, 864); // 2106x2106 at 390 dpi
const squareInnerSmall = Size(802, 802); // the size in Google's test list: just under 840
const squareOuter = Size(432, 768); // 1053x1872
const wideInner = Size(1024, 768); // 2688x2016 at 420 dpi
const wideInnerTurned = Size(768, 1024);
const wideOuter = Size(480, 768); // 1260x2016
const narrowOuter = Size(337, 841); // tall, narrow cover of older folds (884x2208)
const tallInner = Size(673, 841); // tall inner screen of older folds (1768x2208)

final androidFolds = <FoldDevice>[
  const FoldDevice('1:1 fold, closed', squareOuter),
  FoldDevice('1:1 fold, open', squareInner, [_crease(squareInner, _flat)]),
  FoldDevice('1:1 fold, small, open', squareInnerSmall, [_crease(squareInnerSmall, _flat)]),
  FoldDevice('1:1 fold, book', squareInner, [_crease(squareInner, _half)]),
  FoldDevice('1:1 fold, tabletop', squareInner, [_crease(squareInner, _half, tabletop: true)]),
  const FoldDevice('4:3 fold, closed', wideOuter),
  FoldDevice('4:3 fold, open', wideInner, [_crease(wideInner, _flat)]),
  FoldDevice('4:3 fold, open and turned', wideInnerTurned, [_crease(wideInnerTurned, _flat, tabletop: true)]),
  FoldDevice('4:3 fold, book', wideInner, [_crease(wideInner, _half)]),
  FoldDevice('4:3 fold, tabletop', wideInnerTurned, [_crease(wideInnerTurned, _half, tabletop: true)]),
  const FoldDevice('narrow cover', narrowOuter),
  FoldDevice('tall fold, open', tallInner, [_crease(tallInner, _flat)]),
  FoldDevice('tall fold, book', tallInner, [_crease(tallInner, _half)]),
];
```
