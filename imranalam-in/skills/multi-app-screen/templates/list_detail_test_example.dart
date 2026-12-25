// EXAMPLE from a real app: it won't compile as it is. Replace the imports, fakes and screens with your own.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/app/providers.dart';
import 'package:your_app/app/theme.dart';
import 'package:your_app/core/services/firebase_services.dart';
import 'package:your_app/features/auth/auth_service.dart';
import 'package:your_app/features/documents/presentation/document_screen.dart';
import 'package:your_app/features/documents/presentation/home_screen.dart';
import 'package:your_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_env.dart';

Future<TestDevice> _pumpHome(WidgetTester tester, Size size) async {
  late TestDevice d;
  await tester.runAsync(() async {
    d = await TestDevice.create();
    await d.repo.createDocument(title: 'Lease agreement', imagePaths: [await d.sampleImage('lease')]);
  });
  addTearDown(() => tester.runAsync(d.dispose));
  SharedPreferences.setMockInitialValues({'ui.onboarded': true, 'tips.multiSelect': true});
  final prefs = await SharedPreferences.getInstance();
  final flags = await FeatureFlags.load(firebaseReady: false);

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        featureFlagsProvider.overrideWithValue(flags),
        fileStoreProvider.overrideWithValue(d.files),
        authServiceProvider.overrideWithValue(AuthService(firebaseReady: false)),
        databaseProvider.overrideWithValue(d.db),
        repositoryProvider.overrideWithValue(d.repo),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(),
      ),
    ),
  );
  await _settle(tester);
  return d;
}

/// Lets Drift's stream queries (real async) deliver, then settles frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// HomeScreen schedules an idle in-app-review check after 4 s, and Drift
/// closes stream queries on zero-length timers once widgets unmount: flush
/// both before the test ends.
Future<void> _drainTimers(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 10));
}

void main() {
  testWidgets('tablet width: library and an empty detail pane; tapping a document opens it there',
      (tester) async {
    await _pumpHome(tester, const Size(1280, 900));

    expect(find.text('No document open'), findsOneWidget);
    expect(find.byType(DocumentScreen), findsNothing);

    await tester.tap(find.text('Lease agreement'));
    await _settle(tester);

    expect(find.byType(DocumentScreen), findsOneWidget);
    expect(find.text('No document open'), findsNothing);
    // Embedded: no back arrow in the detail pane.
    expect(find.descendant(of: find.byType(DocumentScreen), matching: find.byType(BackButton)), findsNothing);
    // Still on the same route: the library stays visible next to it.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Lease agreement'), findsWidgets);
    await _drainTimers(tester);
  });

  testWidgets('deleting the open document closes the detail pane', (tester) async {
    final d = await _pumpHome(tester, const Size(1280, 900));
    await tester.tap(find.text('Lease agreement'));
    await _settle(tester);
    expect(find.byType(DocumentScreen), findsOneWidget);

    await tester.runAsync(() async {
      final docs = await d.repo.watchDocuments().first;
      await d.repo.deleteDocument(docs.single.document.id);
    });
    await _settle(tester);

    expect(find.byType(DocumentScreen), findsNothing);
    expect(find.text('No document open'), findsOneWidget);
    await _drainTimers(tester);
  });

  testWidgets('phone width: single pane, no detail placeholder', (tester) async {
    await _pumpHome(tester, const Size(402, 874));

    expect(find.text('Lease agreement'), findsOneWidget);
    expect(find.text('No document open'), findsNothing);
    expect(find.byType(VerticalDivider), findsNothing);
    await _drainTimers(tester);
  });
}
