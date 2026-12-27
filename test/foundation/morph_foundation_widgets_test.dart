import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

void main() {
  test('MorphSurfaceGeometry.buildPath generates non-empty paths for all shapes',
      () {
    const rect = Rect.fromLTWH(0, 0, 120, 48);
    final radius = BorderRadius.circular(24);

    final circle = MorphSurfaceGeometry.buildPath(
      rect,
      isCircle: true,
      useSuperellipse: false,
      borderRadius: radius,
      textDirection: TextDirection.ltr,
    );
    final rrect = MorphSurfaceGeometry.buildPath(
      rect,
      isCircle: false,
      useSuperellipse: false,
      borderRadius: radius,
      textDirection: TextDirection.ltr,
    );
    final squircle = MorphSurfaceGeometry.buildPath(
      rect,
      isCircle: false,
      useSuperellipse: true,
      borderRadius: radius,
      textDirection: TextDirection.ltr,
    );

    expect(circle.getBounds(), rect);
    expect(rrect.getBounds(), rect);
    expect(squircle.getBounds().width, closeTo(rect.width, 0.5));
    expect(squircle.getBounds().height, closeTo(rect.height, 0.5));
  });

  testWidgets('MorphPressableScale scales down on press and fires onPressed',
      (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: MorphPressableScale(
              pressedScale: 0.90,
              onPressed: () => taps++,
              child: const SizedBox(
                width: 80,
                height: 40,
                child: Text('Press'),
              ),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.text('Press')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.90,
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      1.0,
    );
  });

  testWidgets('MorphActionOrb renders Material and Cupertino states cleanly',
      (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          style: MorphUiStyle.cupertino,
        ),
        home: Scaffold(
          body: Center(
            child: MorphActionOrb(
              icon: Icons.add,
              tooltip: 'Create',
              prominence: MorphActionOrbProminence.primary,
              enableHaptics: false,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphPressableScale), findsOneWidget);
    expect(find.bySemanticsLabel('Create'), findsOneWidget);
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    // Loading state blocks taps.
    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.dark,
          style: MorphUiStyle.material,
        ),
        home: Scaffold(
          body: Center(
            child: MorphActionOrb(
              icon: Icons.sync,
              tooltip: 'Sync',
              loading: true,
              enableHaptics: false,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(MorphPressableScale), findsNothing);
    await tester.tap(find.byTooltip('Sync'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets(
      'AdaptiveMorphNavScaffold exposes MorphChromeInsetsScope matching dock inset',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? chromeBottom;
    bool? chromeMinimized;
    double? mediaBottom;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphThemeData(style: MorphUiStyle.cupertino, enableHaptics: false),
          ],
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: const <MorphNavDestination>[
            MorphNavDestination(label: 'Home', icon: Icons.home_outlined),
            MorphNavDestination(label: 'Settings', icon: Icons.settings_outlined),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          body: Builder(
            builder: (context) {
              chromeBottom = MorphChromeInsetsScope.bottomInsetOf(context);
              chromeMinimized =
                  MorphChromeInsetsScope.isBottomMinimizedOf(context);
              mediaBottom = MediaQuery.paddingOf(context).bottom;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    expect(chromeBottom, mediaBottom);
    expect(chromeBottom, greaterThan(60.0));
    expect(chromeMinimized, isFalse);
  });

  testWidgets(
      'MorphGlassSurface.buildFrostedBlurFilter composes vibrancy boost and degrades cleanly at 1.0',
      (tester) async {
    final neutral = MorphGlassSurface.buildFrostedBlurFilter(
      sigma: 12.0,
      isDark: false,
      saturation: 1.0,
    );
    expect(
      neutral,
      ui.ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0, tileMode: TileMode.clamp),
    );

    final vibrantLight = MorphGlassSurface.buildFrostedBlurFilter(
      sigma: 12.0,
      isDark: false,
    );
    expect(vibrantLight, isNot(equals(neutral)));

    final vibrantDark = MorphGlassSurface.buildFrostedBlurFilter(
      sigma: 12.0,
      isDark: true,
    );
    expect(vibrantDark, isNot(equals(neutral)));
    expect(vibrantDark, isNot(equals(vibrantLight)));

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(style: MorphUiStyle.cupertino),
        ),
        home: const Scaffold(
          body: MorphGlassSurface(
            child: SizedBox(width: 120, height: 48),
          ),
        ),
      ),
    );

    final filterWidget =
        tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    expect(filterWidget.filter, equals(vibrantLight));
  });
}
