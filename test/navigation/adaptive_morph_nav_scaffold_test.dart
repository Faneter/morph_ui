import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

const List<MorphNavDestination> _destinations = <MorphNavDestination>[
  MorphNavDestination(
    label: 'Feed',
    icon: Icons.article_outlined,
    selectedIcon: Icons.article,
  ),
  MorphNavDestination(
    label: 'Stats',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
  ),
  MorphNavDestination(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

class _StatefulScrollTab extends StatefulWidget {
  const _StatefulScrollTab({
    required this.scrollController,
  });

  final ScrollController scrollController;

  @override
  State<_StatefulScrollTab> createState() => _StatefulScrollTabState();
}

class _StatefulScrollTabState extends State<_StatefulScrollTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        ElevatedButton(
          onPressed: () => setState(() => _count++),
          child: Text('Count: $_count'),
        ),
        Expanded(
          child: ListView.builder(
            controller: widget.scrollController,
            padding: MorphNavScope.contentPaddingOf(
              context,
              const EdgeInsets.all(16),
            ),
            itemCount: 40,
            itemBuilder: (context, index) => SizedBox(
              height: 72,
              child: Text('Row $index'),
            ),
          ),
        ),
      ],
    );
  }
}

void main() {
  testWidgets(
      'narrow viewport shows dock and automatically injects bottom inset without doubling',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? measuredBottom;
    bool? usingRail;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(style: MorphUiStyle.material, enableHaptics: false),
          ],
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          action: MorphNavAction(
            icon: Icons.add,
            tooltip: 'Add',
            onPressed: () {},
          ),
          body: Builder(
            builder: (context) {
              measuredBottom = MediaQuery.paddingOf(context).bottom;
              usingRail = MorphNavScope.isUsingRailOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    expect(find.byType(MorphFloatingNavBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(usingRail, isFalse);
    expect(measuredBottom, isNotNull);
    expect(measuredBottom!, greaterThan(60.0));
    expect(measuredBottom!, lessThan(120.0));
  });

  testWidgets('wide viewport shows NavigationRail and collapses bottom padding',
      (tester) async {
    tester.view.physicalSize = const Size(840, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    bool? usingRail;
    double? bottomPadding;
    final reselected = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(style: MorphUiStyle.material, enableHaptics: false),
          ],
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          onDestinationReselected: reselected.add,
          action: MorphNavAction(
            icon: Icons.add,
            tooltip: 'Add',
            onPressed: () {},
          ),
          body: Builder(
            builder: (context) {
              usingRail = MorphNavScope.isUsingRailOf(context);
              bottomPadding = MorphNavScope.bottomPaddingOf(context, extra: 20);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(MorphFloatingNavBar), findsNothing);
    expect(usingRail, isTrue);
    expect(bottomPadding, 20.0);

    await tester.tap(find.text('Feed'));
    await tester.pumpAndSettle();
    expect(reselected, <int>[0]);
  });

  testWidgets('preserves widget state and scroll offset across breakpoint resize',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(style: MorphUiStyle.material, enableHaptics: false),
          ],
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          body: _StatefulScrollTab(scrollController: scrollController),
        ),
      ),
    );

    await tester.tap(find.text('Count: 0'));
    await tester.pump();
    expect(find.text('Count: 1'), findsOneWidget);

    scrollController.jumpTo(320);
    await tester.pump();
    expect(scrollController.offset, 320);

    // Expand to rail mode.
    tester.view.physicalSize = const Size(840, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Count: 1'), findsOneWidget);
    expect(scrollController.offset, 320);

    // Collapse back to floating dock mode.
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    expect(find.byType(MorphFloatingNavBar), findsOneWidget);
    expect(find.text('Count: 1'), findsOneWidget);
    expect(scrollController.offset, 320);
  });

  testWidgets(
      'MorphLazyIndexedStack builds lazily and gates hidden tab rebuilds',
      (tester) async {
    final notifier = ChangeNotifier();
    addTearDown(notifier.dispose);
    final buildCounts = <int>[0, 0, 0];
    int active = 0;
    late StateSetter hostSetState;

    Widget tabBuilder(BuildContext context, int i) {
      buildCounts[i]++;
      return Text('Tab $i build ${buildCounts[i]}');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            hostSetState = setState;
            return MorphLazyIndexedStack(
              index: active,
              itemCount: 3,
              rebuildListenable: notifier,
              itemBuilder: tabBuilder,
            );
          },
        ),
      ),
    );

    expect(buildCounts, <int>[1, 0, 0]);

    // Notify while tab 0 is visible -> only tab 0 rebuilds.
    notifier.notifyListeners();
    await tester.pump();
    expect(buildCounts, <int>[2, 0, 0]);

    // Switch to tab 1 -> tab 1 builds lazily for the first time, tab 2 untouched.
    hostSetState(() => active = 1);
    await tester.pump();
    expect(buildCounts, <int>[2, 1, 0]);

    // Notify while tab 1 is active -> tab 0 is hidden so it must NOT rebuild.
    notifier.notifyListeners();
    await tester.pump();
    expect(buildCounts, <int>[2, 2, 0]);

    // Return to tab 0 -> dirty hidden tab catches up with exactly 1 rebuild.
    hostSetState(() => active = 0);
    await tester.pump();
    expect(buildCounts, <int>[3, 2, 0]);
  });
}
