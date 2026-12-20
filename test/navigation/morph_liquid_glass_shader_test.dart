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
}
