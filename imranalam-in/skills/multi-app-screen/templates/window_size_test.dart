import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/core/layout/adaptive.dart';

void main() {
  test('window size classes follow the Material breakpoints', () {
    expect(WindowSize.of(402), WindowSize.compact); // iPhone 18 Pro
    expect(WindowSize.of(466), WindowSize.compact); // iPhone Duo
    expect(WindowSize.of(744), WindowSize.medium); // iPad mini portrait
    expect(WindowSize.of(1032), WindowSize.expanded); // iPad Pro 13" portrait
  });

  group('twoPaneSplit', () {
    test('single pane on phones and medium widths', () {
      expect(twoPaneSplit(const Size(402, 874), const []), isNull);
      expect(twoPaneSplit(const Size(744, 1133), const []), isNull);
    });

    test('expanded width: 40% for the library, clamped', () {
      expect(twoPaneSplit(const Size(1032, 1376), const []), const PaneSplit(primaryWidth: 412.8, gap: 0));
      expect(twoPaneSplit(const Size(1376, 1032), const []), const PaneSplit(primaryWidth: 460, gap: 0));
      expect(twoPaneSplit(const Size(860, 600), const []), const PaneSplit(primaryWidth: 360, gap: 0));
    });

    const hinge = DisplayFeature(
      bounds: Rect.fromLTRB(420, 0, 452, 900),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    );

    test('a vertical hinge splits exactly at the hinge, even below expanded width', () {
      expect(twoPaneSplit(const Size(872, 900), const [hinge]), const PaneSplit(primaryWidth: 420, gap: 32));
    });

    test('in RTL the primary pane is the physical right side of the hinge', () {
      expect(
        twoPaneSplit(const Size(872, 900), const [hinge], textDirection: TextDirection.rtl),
        const PaneSplit(primaryWidth: 420, gap: 32),
      );
      const offCenter = DisplayFeature(
        bounds: Rect.fromLTRB(400, 0, 400, 900),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      expect(
        twoPaneSplit(const Size(840, 900), const [offCenter], textDirection: TextDirection.rtl),
        const PaneSplit(primaryWidth: 440, gap: 0),
      );
    });

    test('a flat fold does not split; a half-opened (book) fold does', () {
      const flat = DisplayFeature(
        bounds: Rect.fromLTRB(400, 0, 400, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      );
      const book = DisplayFeature(
        bounds: Rect.fromLTRB(400, 0, 400, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      expect(twoPaneSplit(const Size(800, 800), const [flat]), isNull);
      expect(twoPaneSplit(const Size(800, 800), const [book]), const PaneSplit(primaryWidth: 400, gap: 0));
    });

    test('horizontal hinges and cutouts are ignored', () {
      const horizontal = DisplayFeature(
        bounds: Rect.fromLTRB(0, 400, 800, 420),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      const cutout = DisplayFeature(
        bounds: Rect.fromLTRB(380, 0, 420, 30),
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      );
      expect(twoPaneSplit(const Size(800, 900), const [horizontal, cutout]), isNull);
    });
  });
}
