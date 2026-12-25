// EXAMPLE from a real app: it won't compile as it is. Replace the imports, fakes and screens with your own.
import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/src/app.dart';
import 'package:your_app/src/controllers/finder_controller.dart';
import 'package:your_app/src/l10n/generated/app_localizations.dart';
import 'package:your_app/src/models/session_record.dart';
import 'package:your_app/src/screens/history_screen.dart';
import 'package:your_app/src/screens/settings_screen.dart';
import 'package:your_app/src/services/app_settings.dart';
import 'package:your_app/src/services/measurement_client.dart';
import 'package:your_app/src/services/session_repository.dart';
import 'package:your_app/src/theme/palette.dart';
import 'package:your_app/src/widgets/adaptive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_connectivity.dart';

class _StaticClient extends Fake implements MeasurementClient {
  @override
  bool get isConfigured => true;
  @override
  Future<double> measureLatencyMs() async => 18;
  @override
  Future<double> measureDownloadMbps({int bytes = 512 * 1024}) async => 80;
  @override
  void close() {}
}

class _Device {
  const _Device(this.name, this.size, [this.features = const []]);
  final String name;
  final Size size;
  final List<DisplayFeature> features;
}

final _devices = <_Device>[
  const _Device('small phone', Size(320, 640)),
  const _Device('phone portrait', Size(390, 844)),
  const _Device('phone landscape', Size(844, 390)),
  const _Device('tablet portrait', Size(834, 1194)),
  const _Device('tablet landscape', Size(1194, 834)),
  const _Device('foldable unfolded', Size(673, 841)),
  const _Device('duo inner portrait', Size(669, 951)),
  const _Device('duo inner landscape', Size(951, 669)),
  _Device('dual-screen hinge', const Size(1114, 720), [
    const DisplayFeature(
      bounds: Rect.fromLTWH(515, 0, 84, 720),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    ),
  ]),
  _Device('tabletop fold', const Size(412, 892), [
    const DisplayFeature(
      bounds: Rect.fromLTWH(0, 440, 412, 0),
      type: DisplayFeatureType.fold,
      state: DisplayFeatureState.postureHalfOpened,
    ),
  ]),
];

void _useDevice(WidgetTester tester, _Device device) {
  tester.view
    ..physicalSize = device.size
    ..devicePixelRatio = 1
    ..displayFeatures = device.features;
  // flutter_test draws every glyph as a full-em square (the Ahem font), about
  // twice as wide as the Roboto text the app really uses. Scale text down so
  // overflow checks reflect real glyph widths instead of test-font artifacts.
  tester.platformDispatcher.textScaleFactorTestValue = .55;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Three saved spots: 91 (Desk by the window), 63 and 42.
String _savedSpots() => jsonEncode([
  for (final (id, label, score, startedAt, connection) in [
    ('a', 'Desk by the window', 91, '2026-02-01T10:00:00.000', 'Wi-Fi'),
    ('b', 'Balcony', 63, '2026-01-15T10:00:00.000', 'Mobile data'),
    ('c', 'Sofa', 42, '2026-01-01T10:00:00.000', 'Wi-Fi'),
  ])
    {
      'id': id,
      'label': label,
      'startedAt': startedAt,
      'durationSeconds': 80,
      'bestScore': score,
      'averageDownloadMbps': score * 1.5,
      'averageLatencyMs': 20,
      'averageJitterMs': 3,
      'connection': connection,
    },
]);

Future<void> _pumpApp(
  WidgetTester tester, {
  required bool seenOnboarding,
  String? savedSpots,
}) async {
  SharedPreferences.setMockInitialValues({
    if (seenOnboarding) 'has_seen_onboarding_v1': true,
    'your_app_sessions_v1': ?savedSpots,
  });
  await tester.pumpWidget(const YourAppApp());
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

Widget _host(Widget child) => MaterialApp(
  theme: appTheme(AppPalette.light, Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => ['wifi'],
        );
  });

  for (final device in _devices) {
    group(device.name, () {
      testWidgets('onboarding fits', (tester) async {
        _useDevice(tester, device);
        await _pumpApp(tester, seenOnboarding: false);
        expect(find.text('Move around'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('home fits', (tester) async {
        _useDevice(tester, device);
        await _pumpApp(tester, seenOnboarding: true);
        expect(find.text('Find my perch'), findsOneWidget);
        expect(find.text('Saved spots'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('home with saved spots fits', (tester) async {
        _useDevice(tester, device);
        await _pumpApp(tester, seenOnboarding: true, savedSpots: _savedSpots());
        expect(find.text('YOUR BEST PERCH'), findsOneWidget);
        expect(find.text('Desk by the window'), findsWidgets);
        // The tips and stats only exist in two-pane layouts. Short two-pane
        // windows may have them below the fold of a lazy list, so only claim
        // they are present on tall ones.
        final twoPane = device.size.width >= kTwoPaneMinWidth;
        if (!twoPane) {
          expect(find.text('How it works'), findsNothing);
          expect(find.text('Best score'), findsNothing);
        } else if (device.size.height >= 800) {
          expect(find.text('How it works'), findsOneWidget);
          expect(find.text('Best score'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('finder fits', (tester) async {
        _useDevice(tester, device);
        SharedPreferences.setMockInitialValues({});
        final controller = FinderController(
          client: _StaticClient(),
          connectivity: FakeConnectivity(),
        );
        await controller.start(allowCellular: true);
        await tester.pumpWidget(
          _host(
            FinderScreen(
              controller: controller,
              repository: SessionRepository(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Finish session'), findsOneWidget);
        expect(find.textContaining('Best so far'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      });

      testWidgets('summary fits', (tester) async {
        _useDevice(tester, device);
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(
          _host(
            SummaryScreen(
              record: SessionRecord(
                id: 'a',
                label: 'x',
                startedAt: DateTime(2026, 1, 1),
                durationSeconds: 75,
                bestScore: 88,
                averageDownloadMbps: 80,
                averageLatencyMs: 18,
                averageJitterMs: 3,
                connection: 'Wi-Fi',
              ),
              repository: SessionRepository(),
              initialSpotName: 'My perch',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Save to my spots'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  group('side insets', () {
    // A notch in landscape, or the iPhone Duo cover screen's status area, eats
    // into the sides of the window. Content must stay clear of it.
    const inset = FakeViewPadding(left: 60, right: 60);

    testWidgets('history keeps its content out of the side insets', (
      tester,
    ) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'phone portrait'),
      );
      tester.view
        ..padding = inset
        ..viewPadding = inset;
      SharedPreferences.setMockInitialValues({
        'your_app_sessions_v1': _savedSpots(),
      });
      await tester.pumpWidget(
        _host(HistoryScreen(repository: SessionRepository())),
      );
      await tester.pumpAndSettle();
      final search = tester.getRect(find.byType(TextField));
      expect(search.left, greaterThanOrEqualTo(60));
      expect(search.right, lessThanOrEqualTo(390 - 60));
    });

    testWidgets('settings keeps its content out of the side insets', (
      tester,
    ) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'phone portrait'),
      );
      tester.view
        ..padding = inset
        ..viewPadding = inset;
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _host(
          SettingsScreen(
            settings: AppSettings(),
            onCheckForUpdates: () async {},
            onRateApp: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final theme = tester.getRect(find.byType(SegmentedButton<ThemeChoice>));
      expect(theme.left, greaterThanOrEqualTo(60));
      expect(theme.right, lessThanOrEqualTo(390 - 60));
    });
  });

  group('layout choices', () {
    testWidgets('tablet shows home as two panes side by side', (tester) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'tablet landscape'),
      );
      await _pumpApp(tester, seenOnboarding: true);
      final hero = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(saved.left, greaterThan(hero.right));
    });

    testWidgets('one saved spot is not highlighted against itself', (
      tester,
    ) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'phone portrait'),
      );
      await _pumpApp(
        tester,
        seenOnboarding: true,
        savedSpots: jsonEncode([
          {
            'id': 'a',
            'label': 'Only spot',
            'startedAt': '2026-02-01T10:00:00.000',
            'durationSeconds': 80,
            'bestScore': 70,
            'averageDownloadMbps': 40,
            'averageLatencyMs': 20,
            'averageJitterMs': 3,
            'connection': 'Wi-Fi',
          },
        ]),
      );
      expect(find.text('Only spot'), findsOneWidget);
      expect(find.text('YOUR BEST PERCH'), findsNothing);
    });

    testWidgets('the best perch is the highest score, not the newest', (
      tester,
    ) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'phone portrait'),
      );
      await _pumpApp(tester, seenOnboarding: true, savedSpots: _savedSpots());
      final card = find.ancestor(
        of: find.text('YOUR BEST PERCH'),
        matching: find.byType(InkWell),
      );
      expect(
        find.descendant(of: card, matching: find.text('Desk by the window')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('91')),
        findsOneWidget,
      );
    });

    testWidgets('an unfolded screen just under the breakpoint stays one column '
        'so cards are not squeezed', (tester) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'duo inner portrait'),
      );
      await _pumpApp(tester, seenOnboarding: true, savedSpots: _savedSpots());
      final hero = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(saved.top, greaterThan(hero.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the same screen in landscape uses two panes', (tester) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'duo inner landscape'),
      );
      await _pumpApp(tester, seenOnboarding: true);
      final hero = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(saved.left, greaterThan(hero.right));
    });

    testWidgets('phone keeps a single column', (tester) async {
      _useDevice(
        tester,
        _devices.firstWhere((d) => d.name == 'phone portrait'),
      );
      await _pumpApp(tester, seenOnboarding: true);
      final hero = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(saved.top, greaterThan(hero.bottom));
    });

    testWidgets('a vertical hinge keeps content off the crease', (
      tester,
    ) async {
      final device = _devices.firstWhere((d) => d.name == 'dual-screen hinge');
      _useDevice(tester, device);
      await _pumpApp(tester, seenOnboarding: true);
      final hinge = device.features.single.bounds;
      final button = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(button.right, lessThanOrEqualTo(hinge.left));
      expect(saved.left, greaterThanOrEqualTo(hinge.right));
    });

    testWidgets('a half-opened horizontal fold stacks content above and '
        'below the crease', (tester) async {
      final device = _devices.firstWhere((d) => d.name == 'tabletop fold');
      _useDevice(tester, device);
      await _pumpApp(tester, seenOnboarding: true);
      final fold = device.features.single.bounds;
      final button = tester.getRect(find.text('Find my perch'));
      final saved = tester.getRect(find.text('Saved spots'));
      expect(button.bottom, lessThanOrEqualTo(fold.top));
      expect(saved.top, greaterThanOrEqualTo(fold.bottom));
    });
  });
}
