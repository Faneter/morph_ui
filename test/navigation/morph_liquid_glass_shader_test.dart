import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

const List<MorphNavDestination> _destinations = <MorphNavDestination>[
  MorphNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  MorphNavDestination(
    label: 'Explore',
    icon: Icons.explore_outlined,
    selectedIcon: Icons.explore,
  ),
  MorphNavDestination(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

void main() {
  tearDown(() {
    MorphLiquidGlassShader.debugReset();
  });

  test('liquid_glass.frag compiles, loads, and accepts uniform slots 2..16',
      () async {
    final program = await MorphLiquidGlassShader.prewarm();
    expect(program, isNotNull);
    expect(MorphLiquidGlassShader.isLoaded, isTrue);
    expect(MorphLiquidGlassShader.hasFailed, isFalse);

    // Calling prewarm again returns the cached instance.
    final second = await MorphLiquidGlassShader.prewarm();
    expect(identical(second, program), isTrue);

    final shader = program!.fragmentShader();
    addTearDown(shader.dispose);

    // Dock / orb mode (magnification 0.0)
    expect(
      () => MorphLiquidGlassShader.configureShader(
        shader,
        cornerRatio: 0.5,
        refraction: 17.0,
        dispersion: 1.4,
        rimIntensity: 0.42,
        isRtl: false,
        isDark: true,
        useSuperellipse: true,
        blurRadius: 6.0,
        bevelWidth: 28.0,
        widgetRect: const Rect.fromLTWH(24.0, 1500.0, 600.0, 120.0),
        saturation: 1.24,
        magnification: 0.0,
      ),
      returnsNormally,
    );

    // Route B droplet lens mode (blurRadius 0.0, magnification 0.098)
    expect(
      () => MorphLiquidGlassShader.configureShader(
        shader,
        cornerRatio: 0.5,
        refraction: 15.2,
        dispersion: 1.4,
        rimIntensity: 0.55,
        isRtl: true,
        isDark: false,
        useSuperellipse: true,
        blurRadius: 0.0,
        bevelWidth: 26.0,
        widgetRect: const Rect.fromLTWH(180.0, 1488.0, 260.0, 152.0),
        saturation: 1.24,
        magnification: 0.098,
      ),
      returnsNormally,
    );
  });

  testWidgets(
      'shader mode falls back cleanly to grouped blur when shader filters unsupported',
      (tester) async {
    MorphLiquidGlassShader.debugIsSupportedOverride = false;

    for (final brightness in Brightness.values) {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              brightness: brightness,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF007AFF),
                brightness: brightness,
              ),
              extensions: const <ThemeExtension<dynamic>>[
                MorphNavThemeData(
                  style: MorphUiStyle.cupertino,
                  glassEffect: MorphGlassEffect.shader,
                  enableHaptics: false,
                ),
              ],
            ),
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                extendBody: true,
                body: const SizedBox.expand(),
                bottomNavigationBar: MorphFloatingNavBar(
                  destinations: _destinations,
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                  action: MorphNavAction(
                    icon: Icons.add,
                    tooltip: 'Add',
                    prominence: MorphNavActionProminence.primary,
                    onPressed: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNWidgets(2));
      }
    }
  });

  testWidgets('toggling glassEffect between shader and blur disposes cleanly',
      (tester) async {
    MorphLiquidGlassShader.debugIsSupportedOverride = false;

    Widget buildHost(MorphGlassEffect effect) {
      return MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: <ThemeExtension<dynamic>>[
            MorphNavThemeData(
              style: MorphUiStyle.cupertino,
              glassEffect: effect,
              enableHaptics: false,
            ),
          ],
        ),
        home: Scaffold(
          extendBody: true,
          body: const SizedBox.expand(),
          bottomNavigationBar: MorphFloatingNavBar(
            destinations: _destinations,
            selectedIndex: 1,
            onDestinationSelected: (_) {},
            action: MorphNavAction(
              icon: Icons.refresh,
              tooltip: 'Sync',
              onPressed: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildHost(MorphGlassEffect.shader));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(buildHost(MorphGlassEffect.blur));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(buildHost(MorphGlassEffect.shader));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Unmount widget tree cleanly.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'cupertino blur mode renders hollow shadow and rim CustomPaint cleanly in light and dark',
      (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            brightness: brightness,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF007AFF),
              brightness: brightness,
            ),
            extensions: const <ThemeExtension<dynamic>>[
              MorphNavThemeData(
                style: MorphUiStyle.cupertino,
                glassEffect: MorphGlassEffect.blur,
                enableHaptics: false,
              ),
            ],
          ),
          home: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: 1,
              onDestinationSelected: (_) {},
              action: MorphNavAction(
                icon: Icons.add,
                tooltip: 'Add',
                prominence: MorphNavActionProminence.primary,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(BackdropGroup), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNWidgets(2));
      // Each MorphGlassSurface mounts both hollow-shadow and top-layer rim painters.
      final glassPaints = find.descendant(
        of: find.byType(MorphGlassSurface),
        matching: find.byType(CustomPaint),
      );
      expect(glassPaints, findsAtLeastNWidgets(2));
    }
  });

  testWidgets(
      'shader widgetRect tracks keyboard lift and dismissal at paint time without rebuilding const composer',
      (tester) async {
    const dpr = 2.0;
    tester.view.physicalSize = const Size(390 * dpr, 800 * dpr);
    tester.view.devicePixelRatio = dpr;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      MorphLiquidGlassShader.debugReset();
    });

    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);

    final recordedRects = <Rect>[];
    MorphLiquidGlassShader.debugOnConfigureWidgetRect = recordedRects.add;

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            glassEffect: MorphGlassEffect.shader,
            enableHaptics: false,
          ),
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          bottomAccessoryGap: 8.0,
          bottomAccessory: const MorphFloatingComposer(
            key: ValueKey<String>('shader_composer'),
            hintText: 'Formula',
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();

    final composerFinder = find.byKey(const ValueKey<String>('shader_composer'));
    final idleLogicalRect = tester.getRect(composerFinder);
    final idlePhysicalRect = Rect.fromLTWH(
      idleLogicalRect.left * dpr,
      idleLogicalRect.top * dpr,
      idleLogicalRect.width * dpr,
      idleLogicalRect.height * dpr,
    );
    expect(
      recordedRects.any((r) => (r.top - idlePhysicalRect.top).abs() < 1.0),
      isTrue,
    );

    // Open keyboard (300 logical px): composer lifts without rebuilding.
    recordedRects.clear();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * dpr);
    await tester.pumpAndSettle();

    final kbLogicalRect = tester.getRect(composerFinder);
    expect(kbLogicalRect.top, lessThan(idleLogicalRect.top - 200));
    final kbPhysicalTop = kbLogicalRect.top * dpr;
    expect(
      recordedRects.any((r) => (r.top - kbPhysicalTop).abs() < 1.0),
      isTrue,
    );

    // Dismiss keyboard: composer drops back down without rebuilding and u_rect updates.
    recordedRects.clear();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    final restoredLogicalRect = tester.getRect(composerFinder);
    expect(restoredLogicalRect.top, closeTo(idleLogicalRect.top, 1.0));
    expect(
      recordedRects.any((r) => (r.top - idlePhysicalRect.top).abs() < 1.0),
      isTrue,
    );
  });

  testWidgets(
      'toggling MorphGlassSurface glassEffect preserves focus and EditableTextState across BackdropGroup blur and shader',
      (tester) async {
    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);
    addTearDown(MorphLiquidGlassShader.debugReset);

    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    MorphGlassEffect? overrideEffect;
    late StateSetter hostSetState;

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            glassEffect: MorphGlassEffect.shader,
            enableHaptics: false,
          ),
        ),
        home: Scaffold(
          body: BackdropGroup(
            child: StatefulBuilder(
              builder: (context, setState) {
                hostSetState = setState;
                return Center(
                  child: MorphFloatingComposer(
                    focusNode: focusNode,
                    glassEffect: overrideEffect,
                    hintText: 'Formula',
                    onTap: () => setState(
                      () => overrideEffect = MorphGlassEffect.blur,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final stateBefore = tester.state<EditableTextState>(find.byType(EditableText));
    expect(focusNode.hasFocus, isFalse);

    // Single tap toggles shader -> blur inside onTap; focus and EditableTextState survive.
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    final stateAfterBlur = tester.state<EditableTextState>(find.byType(EditableText));
    expect(overrideEffect, MorphGlassEffect.blur);
    expect(focusNode.hasFocus, isTrue);
    expect(identical(stateBefore, stateAfterBlur), isTrue);

    // Toggling back blur -> shader also preserves focus and EditableTextState.
    hostSetState(() => overrideEffect = null);
    await tester.pumpAndSettle();

    final stateAfterShader = tester.state<EditableTextState>(find.byType(EditableText));
    expect(focusNode.hasFocus, isTrue);
    expect(identical(stateBefore, stateAfterShader), isTrue);
  });
}
