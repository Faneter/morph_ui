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

  testWidgets(
      'shader widgetRect recovers from Cupertino route pop parallax and frame-0 setState',
      (tester) async {
    const dpr = 2.0;
    const pillSize = Size(140, 44);
    const pillLeft = 16.0;
    const pillTop = 48.0;
    tester.view.physicalSize = const Size(390 * dpr, 800 * dpr);
    tester.view.devicePixelRatio = dpr;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      MorphLiquidGlassShader.debugReset();
    });

    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);

    final recordedRects = <Rect>[];
    MorphLiquidGlassShader.debugOnConfigureWidgetRect = (rect) {
      if ((rect.width - pillSize.width * dpr).abs() < 1.0 &&
          (rect.height - pillSize.height * dpr).abs() < 1.0) {
        recordedRects.add(rect);
      }
    };

    int refreshCount = 0;
    BuildContext? pushedContext;

    Widget buildHome(BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: pillTop),
                Padding(
                  padding: const EdgeInsets.only(left: pillLeft),
                  child: MorphGlassSurface(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      width: pillSize.width,
                      height: pillSize.height,
                      child: Center(child: Text('r$refreshCount')),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context)
                        .push<void>(
                          PageRouteBuilder<void>(
                            transitionDuration:
                                const Duration(milliseconds: 350),
                            reverseTransitionDuration:
                                const Duration(milliseconds: 350),
                            pageBuilder: (ctx, _, _) {
                              pushedContext = ctx;
                              return const Scaffold(
                                body: Center(child: Text('Settings')),
                              );
                            },
                            transitionsBuilder:
                                (_, animation, _, child) {
                              return SlideTransition(
                                position: animation.drive(
                                  Tween<Offset>(
                                    begin: const Offset(1.0, 0.0),
                                    end: Offset.zero,
                                  ),
                                ),
                                child: child,
                              );
                            },
                          ),
                        )
                        .then((_) {
                          setState(() => refreshCount += 1);
                        });
                  },
                  child: const Text('Open settings'),
                ),
              ],
            ),
          );
        },
      );
    }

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
        onGenerateRoute: (settings) {
          return PageRouteBuilder<void>(
            settings: settings,
            transitionDuration: const Duration(milliseconds: 350),
            reverseTransitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (ctx, _, _) => buildHome(ctx),
            transitionsBuilder: (_, _, secondaryAnimation, child) {
              // Mirrors CupertinoPageTransition parallax shift (-1/3 width).
              return SlideTransition(
                position: secondaryAnimation.drive(
                  Tween<Offset>(
                    begin: Offset.zero,
                    end: const Offset(-1.0 / 3.0, 0.0),
                  ),
                ),
                child: child,
              );
            },
          );
        },
      ),
    );
    await tester.pump();

    expect(recordedRects, isNotEmpty);
    expect(recordedRects.last.left, closeTo(pillLeft * dpr, 1.0));
    expect(recordedRects.last.top, closeTo(pillTop * dpr, 1.0));

    // Push CupertinoPageRoute so home sits under secondaryAnimation parallax.
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(pushedContext, isNotNull);

    // Pop route: Navigator.push future resolves on frame 0 and calls setState
    // while the home route is still shifted ~-1/3 screen width.
    recordedRects.clear();
    Navigator.of(pushedContext!).pop();
    await tester.pump();
    expect(refreshCount, 1);
    expect(recordedRects.any((r) => r.left < 0), isTrue);

    // Finish pop transition with zero further setState on home screen.
    await tester.pumpAndSettle();
    expect(recordedRects.last.left, closeTo(pillLeft * dpr, 1.0));
    expect(recordedRects.last.top, closeTo(pillTop * dpr, 1.0));
  });

  testWidgets(
      'shader widgetRect tracks AnimatedSlide outlasting AnimatedOpacity to final resting rect',
      (tester) async {
    const dpr = 2.0;
    const barSize = Size(240, 48);
    tester.view.physicalSize = const Size(390 * dpr, 800 * dpr);
    tester.view.devicePixelRatio = dpr;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      MorphLiquidGlassShader.debugReset();
    });

    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);

    final recordedRects = <Rect>[];
    MorphLiquidGlassShader.debugOnConfigureWidgetRect = (rect) {
      if ((rect.width - barSize.width * dpr).abs() < 1.0 &&
          (rect.height - barSize.height * dpr).abs() < 1.0) {
        recordedRects.add(rect);
      }
    };

    bool hidden = false;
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
          body: Align(
            alignment: Alignment.bottomCenter,
            child: StatefulBuilder(
              builder: (context, setState) {
                hostSetState = setState;
                return AnimatedSlide(
                  offset: hidden ? const Offset(0, 1.25) : Offset.zero,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: hidden ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: const MorphGlassSurface(
                      child: SizedBox(
                        width: 240,
                        height: 48,
                        child: Center(child: Text('Dock')),
                      ),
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

    expect(recordedRects, isNotEmpty);
    final idlePhysicalTop = recordedRects.last.top;

    // Hide (slide down past viewport edge).
    hostSetState(() => hidden = true);
    await tester.pumpAndSettle();

    // Restore: AnimatedOpacity finishes at 180ms while AnimatedSlide continues to 240ms.
    recordedRects.clear();
    hostSetState(() => hidden = false);
    await tester.pumpAndSettle();

    expect(recordedRects, isNotEmpty);
    expect(recordedRects.last.top, closeTo(idlePhysicalTop, 1.0));
  });
}
