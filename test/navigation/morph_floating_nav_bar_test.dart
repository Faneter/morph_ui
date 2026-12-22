import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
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
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  ),
];

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.material,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F766E),
        brightness: brightness,
      ),
      extensions: <ThemeExtension<dynamic>>[
        MorphNavThemeData(
          style: style,
          useSuperellipse: useSuperellipse,
          enableHaptics: false,
        ),
      ],
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 800),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          extendBody: true,
          body: const SizedBox.expand(),
          bottomNavigationBar: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('material mode uses StadiumBorder Material with zero BackdropFilter',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphFloatingNavBar(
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
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(BackdropGroup), findsNothing);

    final materials = tester.widgetList<Material>(
      find.descendant(
        of: find.byType(MorphGlassSurface),
        matching: find.byType(Material),
      ),
    );
    expect(
      materials.any((m) => m.shape is StadiumBorder),
      isTrue,
    );
  });

  testWidgets('cupertino mode wraps islands in BackdropGroup with grouped blur',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.refresh,
            tooltip: 'Refresh',
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.byType(BackdropGroup), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNWidgets(2));
  });

  testWidgets('tap switches tab and tapping active tab fires reselect only',
      (tester) async {
    final selectedCalls = <int>[];
    final reselectedCalls = <int>[];

    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: selectedCalls.add,
          onDestinationReselected: reselectedCalls.add,
        ),
      ),
    );

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(selectedCalls, isEmpty);
    expect(reselectedCalls, <int>[0]);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(selectedCalls, <int>[2]);
    expect(reselectedCalls, <int>[0]);
  });

  testWidgets(
      'continuous horizontal drag previews without early switch and commits on release',
      (tester) async {
    final selectedCalls = <int>[];
    int current = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: current,
              onDestinationSelected: (i) {
                selectedCalls.add(i);
                setState(() => current = i);
              },
            ),
          );
        },
      ),
    );

    final start = tester.getCenter(find.text('Home'));
    final end = tester.getCenter(find.text('Profile'));
    final gesture = await tester.startGesture(start);

    // Move across the middle tab without releasing.
    final mid = Offset((start.dx + end.dx) / 2, start.dy);
    await gesture.moveTo(mid);
    await tester.pump(const Duration(milliseconds: 50));
    expect(selectedCalls, isEmpty);

    await gesture.moveTo(end);
    await tester.pump(const Duration(milliseconds: 50));
    expect(selectedCalls, isEmpty);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(selectedCalls, <int>[2]);
  });

  testWidgets('cancelled horizontal drag snaps back without firing callback',
      (tester) async {
    final selectedCalls = <int>[];

    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: selectedCalls.add,
        ),
      ),
    );

    final start = tester.getCenter(find.text('Home'));
    final end = tester.getCenter(find.text('Profile'));
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(end);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.cancel();
    await tester.pumpAndSettle();

    expect(selectedCalls, isEmpty);
  });

  testWidgets('action orb supports null, primary, tonal, loading, and disabled',
      (tester) async {
    var taps = 0;

    // Single pill mode (action == null)
    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    expect(find.byType(Tooltip), findsNothing);

    // Primary interactive orb
    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.add,
            tooltip: 'Create',
            prominence: MorphNavActionProminence.primary,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    // Loading state blocks taps and displays spinner
    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.refresh,
            tooltip: 'Sync',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('Sync'));
    await tester.pump();
    expect(taps, 1);

    // Disabled state blocks taps
    await tester.pumpWidget(
      _wrap(
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.refresh,
            tooltip: 'Sync',
            enabled: false,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sync'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('disableAnimations settles immediately on index change',
      (tester) async {
    int current = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            disableAnimations: true,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: current,
              onDestinationSelected: (i) => setState(() => current = i),
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(current, 2);
  });

  testWidgets('RTL reverses drag direction and renders badges', (tester) async {
    final selectedCalls = <int>[];
    final badged = <MorphNavDestination>[
      const MorphNavDestination(
        label: 'Home',
        icon: Icons.home_outlined,
        badge: Text('3', key: ValueKey<String>('home_badge')),
      ),
      const MorphNavDestination(
        label: 'Explore',
        icon: Icons.explore_outlined,
      ),
      const MorphNavDestination(
        label: 'Profile',
        icon: Icons.person_outline,
      ),
    ];

    await tester.pumpWidget(
      _wrap(
        textDirection: TextDirection.rtl,
        child: MorphFloatingNavBar(
          destinations: badged,
          selectedIndex: 0,
          onDestinationSelected: selectedCalls.add,
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('home_badge')), findsOneWidget);

    // In RTL, Home (index 0) is on the right and Profile (index 2) is on the left.
    final homeCenter = tester.getCenter(find.text('Home'));
    final profileCenter = tester.getCenter(find.text('Profile'));
    expect(homeCenter.dx, greaterThan(profileCenter.dx));

    final gesture = await tester.startGesture(
      homeCenter,
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveTo(profileCenter);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(selectedCalls, <int>[2]);
  });

  testWidgets(
      'cupertino superellipse toggle switches between ClipRSuperellipse and ClipRRect',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: true,
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );

    expect(find.byType(ClipRSuperellipse), findsOneWidget);
    final superellipseDecorated = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect(
      superellipseDecorated.any(
        (d) =>
            d.decoration is ShapeDecoration &&
            (d.decoration as ShapeDecoration).shape
                is RoundedSuperellipseBorder,
      ),
      isTrue,
    );

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);
  });

  testWidgets(
      'compact mode shrinks dock, hides visible labels, keeps semantics, and avoids overflow',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            disableAnimations: true,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: 0,
              compact: true,
              onDestinationSelected: (_) {},
              action: MorphNavAction(
                icon: Icons.add,
                tooltip: 'Add',
                prominence: MorphNavActionProminence.primary,
                onPressed: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('Home'), findsNothing);
        expect(find.bySemanticsLabel('Home'), findsOneWidget);

        final dockSurface = tester.getSize(
          find.byType(MorphGlassSurface).first,
        );
        expect(dockSurface.height, 48.0);
        final orbSurface = tester.getSize(
          find.byType(MorphGlassSurface).last,
        );
        expect(orbSurface.height, 48.0);
      }
    }
  });

  testWidgets('dark mode renders material and cupertino orbs cleanly',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final prominence in MorphNavActionProminence.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: Brightness.dark,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: 1,
              onDestinationSelected: (_) {},
              action: MorphNavAction(
                icon: Icons.sync,
                tooltip: 'Sync',
                prominence: prominence,
                onPressed: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('RTL places pill dock to the right of the circular action orb',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        textDirection: TextDirection.rtl,
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.add,
            tooltip: 'Add',
            onPressed: () {},
          ),
        ),
      ),
    );

    final dockCenter = tester.getCenter(find.byType(MorphGlassSurface).first);
    final orbCenter = tester.getCenter(find.byTooltip('Add'));
    expect(dockCenter.dx, greaterThan(orbCenter.dx));
  });

  testWidgets(
      'cupertino press-lift and rubber-band edge drag settle cleanly without errors',
      (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphFloatingNavBar(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: selected.add,
          action: MorphNavAction(
            icon: Icons.add,
            tooltip: 'Add',
            onPressed: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dockRect = tester.getRect(find.byType(MorphGlassSurface).first);
    final gesture = await tester.startGesture(
      Offset(dockRect.left + 40, dockRect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 60));

    // Drag well past the right boundary to exercise hyperbolic rubber-band overscroll.
    await gesture.moveTo(Offset(dockRect.right + 80, dockRect.center.dy));
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.moveBy(const Offset(4, 0));
    await tester.pump(const Duration(milliseconds: 80));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(selected, <int>[2]);
  });

  testWidgets(
      'Route B droplet mounts a 3rd BackdropFilter only while pressed and unmounts on settle',
      (tester) async {
    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);
    addTearDown(MorphLiquidGlassShader.debugReset);

    Widget buildHost({required bool enableDropletLens}) {
      return MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: <ThemeExtension<dynamic>>[
            MorphNavThemeData(
              style: MorphUiStyle.cupertino,
              glassEffect: MorphGlassEffect.shader,
              enableDropletLens: enableDropletLens,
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
              onPressed: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildHost(enableDropletLens: true));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNWidgets(2));

    final dockCenter = tester.getCenter(find.byType(MorphGlassSurface).first);
    final gesture = await tester.startGesture(dockCenter);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(BackdropFilter), findsNWidgets(3));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNWidgets(2));

    // When disabled (Route A), stays at 2 BackdropFilters even while pressed.
    await tester.pumpWidget(buildHost(enableDropletLens: false));
    await tester.pumpAndSettle();
    final gestureA = await tester.startGesture(dockCenter);
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    await gestureA.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'cupertino pointer down immediately glides droplet toward pressed tab without dragging',
      (tester) async {
    final selected = <int>[];
    int current = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: current,
              onDestinationSelected: (i) {
                selected.add(i);
                setState(() => current = i);
              },
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    final dockRect = tester.getRect(find.byType(MorphGlassSurface).first);
    final profileCenter = tester.getCenter(find.text('Profile'));

    // Hold down on Profile without moving the finger at all.
    final gesture = await tester.startGesture(profileCenter);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    // Must not commit prematurely while held.
    expect(selected, isEmpty);

    final pillDuringHold = tester.widget<PositionedDirectional>(
      find.descendant(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(PositionedDirectional),
      ).first,
    );
    expect(pillDuringHold.start, greaterThan(dockRect.width * 0.45));

    // Cancelling the press snaps back to Home without firing callback.
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(selected, isEmpty);

    final pillAfterCancel = tester.widget<PositionedDirectional>(
      find.descendant(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(PositionedDirectional),
      ).first,
    );
    expect(pillAfterCancel.start, lessThan(dockRect.width * 0.1));

    // Tapping Profile commits cleanly.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(selected, <int>[2]);
  });

  testWidgets(
      'Route B release after pressing non-active tab glides smoothly without height jump or reversal',
      (tester) async {
    await tester.runAsync(() => MorphLiquidGlassShader.prewarm());
    MorphLiquidGlassShader.debugIsSupportedOverride = true;
    MorphLiquidGlassShader.debugFilterBuilderOverride =
        (_) => ui.ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0);
    addTearDown(MorphLiquidGlassShader.debugReset);

    final selected = <int>[];
    int current = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              extensions: const <ThemeExtension<dynamic>>[
                MorphNavThemeData(
                  style: MorphUiStyle.cupertino,
                  glassEffect: MorphGlassEffect.shader,
                  enableDropletLens: true,
                  enableHaptics: false,
                ),
              ],
            ),
            home: Scaffold(
              extendBody: true,
              body: const SizedBox.expand(),
              bottomNavigationBar: MorphFloatingNavBar(
                destinations: _destinations,
                selectedIndex: current,
                onDestinationSelected: (i) {
                  selected.add(i);
                  setState(() => current = i);
                },
                action: MorphNavAction(
                  icon: Icons.add,
                  tooltip: 'Add',
                  onPressed: () {},
                ),
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    final profileCenter = tester.getCenter(find.text('Profile'));
    final gesture = await tester.startGesture(profileCenter);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    PositionedDirectional readDroplet() {
      return tester
          .widgetList<PositionedDirectional>(
            find.descendant(
              of: find.byType(MorphFloatingNavBar),
              matching: find.byType(PositionedDirectional),
            ),
          )
          .last;
    }

    expect(find.byType(BackdropFilter), findsNWidgets(3));
    final beforeRelease = readDroplet();
    await gesture.up();

    // Sample frame-by-frame immediately after release commit.
    double prevHeight = beforeRelease.height!;
    double prevStart = beforeRelease.start!;
    var sawActiveLensDuringGlide = false;

    for (var frame = 0; frame < 18; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final filterCount = find.byType(BackdropFilter).evaluate().length;
      if (frame < 5) {
        expect(filterCount, 3);
        sawActiveLensDuringGlide = true;
      }
      if (filterCount == 3) {
        final droplet = readDroplet();
        // Guard against killing _tabVel mid-flight causing an abrupt height spike.
        expect(droplet.height! - prevHeight, lessThanOrEqualTo(3.0));
        // Must continue gliding forward toward Profile without reversing.
        expect(droplet.start!, greaterThanOrEqualTo(prevStart - 0.5));
        prevHeight = droplet.height!;
        prevStart = droplet.start!;
      }
    }

    expect(sawActiveLensDuringGlide, isTrue);
    expect(selected, <int>[2]);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(BackdropFilter), findsNWidgets(2));
  });

  testWidgets(
      'off-center tap near edge of non-active tab centers cleanly without overscroll',
      (tester) async {
    final selected = <int>[];
    int current = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            child: MorphFloatingNavBar(
              destinations: _destinations,
              selectedIndex: current,
              onDestinationSelected: (i) {
                selected.add(i);
                setState(() => current = i);
              },
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    final dockRect = tester.getRect(find.byType(MorphGlassSurface).first);
    // Press near the very right edge inside Profile (raw > 2.0).
    final gesture = await tester.startGesture(
      Offset(dockRect.right - 8.0, dockRect.center.dy),
    );
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final pill = tester.widget<PositionedDirectional>(
      find.descendant(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(PositionedDirectional),
      ).first,
    );
    final innerWidth = dockRect.width - 8.0;
    final itemWidth = innerWidth / _destinations.length;
    final pillCenter = pill.start! + pill.width! * 0.5;
    final expectedProfileCenter = itemWidth * 2.5;
    expect((pillCenter - expectedProfileCenter).abs(), lessThan(2.0));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(selected, <int>[2]);
  });
}
