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
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
      extensions: <ThemeExtension<dynamic>>[
        MorphNavThemeData(style: style, enableHaptics: false),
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
}
