import 'package:flutter/services.dart';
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

  testWidgets(
      'scrollBehavior compact minimizes on vertical scroll down, ignores horizontal, and restores on scroll up',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    bool? isMinimized;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(
              style: MorphUiStyle.cupertino,
              scrollBehavior: MorphNavScrollBehavior.compact,
              enableHaptics: false,
            ),
          ],
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          body: Builder(
            builder: (context) {
              isMinimized = MorphNavScope.isMinimizedOf(context);
              return Column(
                children: <Widget>[
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      key: const ValueKey<String>('horizontal_list'),
                      scrollDirection: Axis.horizontal,
                      itemCount: 20,
                      itemBuilder: (context, i) => SizedBox(
                        width: 100,
                        child: Text('Chip $i'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: const ValueKey<String>('vertical_list'),
                      controller: scrollController,
                      itemCount: 40,
                      itemBuilder: (context, i) => SizedBox(
                        height: 80,
                        child: Text('Item $i'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(isMinimized, isFalse);

    // Horizontal scrolling must not minimize the dock.
    await tester.drag(
      find.byKey(const ValueKey<String>('horizontal_list')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(isMinimized, isFalse);

    // Vertical scroll down minimizes the dock into compact mode.
    await tester.drag(
      find.byKey(const ValueKey<String>('vertical_list')),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(isMinimized, isTrue);
    expect(
      tester.widget<MorphFloatingNavBar>(find.byType(MorphFloatingNavBar)).compact,
      isTrue,
    );

    // Vertical scroll up restores expanded mode.
    await tester.drag(
      find.byKey(const ValueKey<String>('vertical_list')),
      const Offset(0, 120),
    );
    await tester.pumpAndSettle();
    expect(isMinimized, isFalse);
    expect(
      tester.widget<MorphFloatingNavBar>(find.byType(MorphFloatingNavBar)).compact,
      isFalse,
    );
  });

  testWidgets(
      'scrollBehavior hide fades dock out, ignores pointers, and restores on tab switch',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    int active = 0;
    late StateSetter hostSetState;
    bool? isMinimized;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(
              style: MorphUiStyle.material,
              scrollBehavior: MorphNavScrollBehavior.hide,
              enableHaptics: false,
            ),
          ],
        ),
        home: StatefulBuilder(
          builder: (context, setState) {
            hostSetState = setState;
            return AdaptiveMorphNavScaffold(
              destinations: _destinations,
              selectedIndex: active,
              onDestinationSelected: (i) => setState(() => active = i),
              body: Builder(
                builder: (context) {
                  isMinimized = MorphNavScope.isMinimizedOf(context);
                  return ListView.builder(
                    key: const ValueKey<String>('hide_list'),
                    itemCount: 40,
                    itemBuilder: (context, i) => SizedBox(
                      height: 80,
                      child: Text('Line $i'),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );

    expect(isMinimized, isFalse);

    await tester.drag(
      find.byKey(const ValueKey<String>('hide_list')),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(isMinimized, isTrue);

    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.opacity, 0.0);

    final ignorePointer = tester.widget<IgnorePointer>(
      find.ancestor(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(IgnorePointer),
      ).first,
    );
    expect(ignorePointer.ignoring, isTrue);

    // Changing selectedIndex restores the dock.
    hostSetState(() => active = 1);
    await tester.pumpAndSettle();
    expect(isMinimized, isFalse);
    final restoredOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byType(MorphFloatingNavBar),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(restoredOpacity.opacity, 1.0);
  });

  testWidgets('RTL wide viewport places NavigationRail on the right of body',
      (tester) async {
    tester.view.physicalSize = const Size(840, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            MorphNavThemeData(style: MorphUiStyle.material, enableHaptics: false),
          ],
        ),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AdaptiveMorphNavScaffold(
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            body: const Center(
              child: Text('Body Content', key: ValueKey<String>('rtl_body')),
            ),
          ),
        ),
      ),
    );

    final railCenter = tester.getCenter(find.byType(NavigationRail));
    final bodyCenter = tester.getCenter(
      find.byKey(const ValueKey<String>('rtl_body')),
    );
    expect(railCenter.dx, greaterThan(bodyCenter.dx));
  });

  testWidgets(
      'extendBodyBehindAppBar forwards top inset in narrow and wide rail modes',
      (tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? chromeTop;
    double? scopeTop;
    EdgeInsets? chromePad;

    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            extensions: const <ThemeExtension<dynamic>>[
              MorphThemeData(style: MorphUiStyle.cupertino, enableHaptics: false),
            ],
          ),
          home: AdaptiveMorphNavScaffold(
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            extendBodyBehindAppBar: true,
            appBar: const MorphAppBar(title: Text('Glass Top')),
            body: Builder(
              builder: (context) {
                chromeTop = MorphChromeInsetsScope.topPaddingOf(context);
                scopeTop = MorphNavScope.topPaddingOf(context);
                chromePad = MorphNavScope.chromePaddingOf(
                  context,
                  base: const EdgeInsets.symmetric(horizontal: 16),
                );
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpAt(const Size(390, 800));
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).extendBodyBehindAppBar,
        isTrue);
    expect(chromeTop, greaterThanOrEqualTo(kToolbarHeight));
    expect(scopeTop, greaterThanOrEqualTo(kToolbarHeight));
    expect(chromePad?.top, greaterThanOrEqualTo(kToolbarHeight));
    expect(chromePad?.left, 16.0);

    await pumpAt(const Size(840, 800));
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).extendBodyBehindAppBar,
        isTrue);
    expect(chromeTop, greaterThanOrEqualTo(kToolbarHeight));
    expect(scopeTop, greaterThanOrEqualTo(kToolbarHeight));
    expect(tester.getTopLeft(find.byType(NavigationRail)).dy,
        greaterThanOrEqualTo(kToolbarHeight));
  });

  testWidgets(
      'bottomAccessory stacks above dock, shares BackdropGroup, and exposes combined bottom inset on frame 1',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? mediaBottom;
    double? scopeBottom;
    double? chromeBottom;

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            enableHaptics: false,
          ),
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
          bottomAccessory: const MorphFloatingComposer(
            key: ValueKey<String>('composer'),
            hintText: 'Quick entry',
          ),
          body: Builder(
            builder: (context) {
              mediaBottom = MediaQuery.paddingOf(context).bottom;
              scopeBottom = MorphNavScope.bottomPaddingOf(context, extra: 0);
              chromeBottom = MorphChromeInsetsScope.bottomInsetOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    final navRect = tester.getRect(find.byType(MorphFloatingNavBar));
    final composerRect =
        tester.getRect(find.byKey(const ValueKey<String>('composer')));

    expect(composerRect.bottom, lessThanOrEqualTo(navRect.top + 8.1));
    expect(find.byType(BackdropGroup), findsOneWidget);
    expect(mediaBottom, isNotNull);
    expect(mediaBottom!, greaterThan(110.0));
    expect(scopeBottom, closeTo(mediaBottom!, 0.1));
    expect(chromeBottom, closeTo(mediaBottom!, 0.1));
  });

  testWidgets(
      'bottomAccessory lifts independently with keyboard while dock stays stationary and tray anchors above composer',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    Widget buildApp({required bool expanded, required double trayHeight}) {
      return MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.material,
            enableHaptics: false,
          ),
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          bottomAccessoryGap: 8.0,
          isBottomAccessoryExpanded: expanded,
          bottomAccessory: const MorphFloatingComposer(
            key: ValueKey<String>('composer'),
            hintText: 'Formula',
          ),
          bottomAccessoryTray: MorphComposerTray(
            key: const ValueKey<String>('tray'),
            animateSize: false,
            child: SizedBox(height: trayHeight, child: const Text('Preview')),
          ),
          body: const SizedBox.expand(),
        ),
      );
    }

    await tester.pumpWidget(buildApp(expanded: false, trayHeight: 60));
    await tester.pumpAndSettle();

    final idleNavBottom =
        tester.getRect(find.byType(MorphFloatingNavBar)).bottom;
    final idleComposerBottom =
        tester.getRect(find.byKey(const ValueKey<String>('composer'))).bottom;

    // Open soft keyboard (300dp) and expand tray.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpWidget(buildApp(expanded: true, trayHeight: 60));
    await tester.pumpAndSettle();

    final kbNavBottom =
        tester.getRect(find.byType(MorphFloatingNavBar)).bottom;
    final kbComposerRect =
        tester.getRect(find.byKey(const ValueKey<String>('composer')));
    final trayRectSmall =
        tester.getRect(find.byKey(const ValueKey<String>('tray')));

    // Dock stays stationary behind the keyboard.
    expect(kbNavBottom, closeTo(idleNavBottom, 0.5));
    // Composer lifts cleanly to viewInsets.bottom + gap (800 - 300 - 8 = 492).
    expect(kbComposerRect.bottom, closeTo(492.0, 0.5));
    expect(kbComposerRect.bottom, lessThan(idleComposerBottom));
    // Tray anchors directly above composer with 8dp gap.
    expect(trayRectSmall.bottom, closeTo(kbComposerRect.top - 8.0, 0.5));

    // Growing tray height expands upward without moving the composer.
    await tester.pumpWidget(buildApp(expanded: true, trayHeight: 140));
    await tester.pumpAndSettle();

    final kbComposerRectAfter =
        tester.getRect(find.byKey(const ValueKey<String>('composer')));
    final trayRectLarge =
        tester.getRect(find.byKey(const ValueKey<String>('tray')));

    expect(kbComposerRectAfter.top, closeTo(kbComposerRect.top, 0.5));
    expect(kbComposerRectAfter.bottom, closeTo(kbComposerRect.bottom, 0.5));
    expect(trayRectLarge.bottom, closeTo(kbComposerRectAfter.top - 8.0, 0.5));
    expect(trayRectLarge.top, lessThan(trayRectSmall.top));
  });

  testWidgets(
      'expanded bottomAccessory dismisses via barrier tap, PopScope back, and Escape key',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    var dismissCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.material,
            enableHaptics: false,
          ),
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          isBottomAccessoryExpanded: true,
          onDismissBottomAccessory: () => dismissCount += 1,
          bottomAccessory: const MorphFloatingComposer(
            key: ValueKey<String>('composer'),
            hintText: 'Formula',
          ),
          bottomAccessoryTray: const MorphComposerTray(
            child: Text('Tray content'),
          ),
          body: const Center(child: Text('Body')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap background barrier area near the top.
    await tester.tapAt(const Offset(195, 120));
    await tester.pump();
    expect(dismissCount, 1);

    // System back button intercepted by PopScope.
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    expect(dismissCount, 2);

    // Escape key dismissal.
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(dismissCount, 3);
  });

  testWidgets(
      'hideAccessoryOnScroll toggles composer visibility and respects false override',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? chromeBottom;

    Future<void> pumpMode({
      required MorphNavScrollBehavior behavior,
      required bool hideAccessoryOnScroll,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MorphThemePresets.buildTheme(
            seedColor: const Color(0xFF007AFF),
            brightness: Brightness.light,
            morphTheme: const MorphThemeData(
              style: MorphUiStyle.material,
              enableHaptics: false,
            ),
          ),
          home: AdaptiveMorphNavScaffold(
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            scrollBehavior: behavior,
            hideAccessoryOnScroll: hideAccessoryOnScroll,
            bottomAccessory: const MorphFloatingComposer(
              key: ValueKey<String>('composer'),
              hintText: 'Formula',
            ),
            body: Builder(
              builder: (context) {
                chromeBottom = MorphChromeInsetsScope.bottomInsetOf(context);
                return ListView.builder(
                  key: const ValueKey<String>('scroll_list'),
                  itemCount: 40,
                  itemBuilder: (_, i) => SizedBox(
                    height: 80,
                    child: Text('Row $i'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // compact + hideAccessoryOnScroll: true -> fades out on scroll down.
    await pumpMode(
      behavior: MorphNavScrollBehavior.compact,
      hideAccessoryOnScroll: true,
    );
    await tester.drag(
      find.byKey(const ValueKey<String>('scroll_list')),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();

    final hiddenOpacity = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('composer')),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(hiddenOpacity.opacity, 0.0);

    // Scroll back up -> restores composer.
    await tester.drag(
      find.byKey(const ValueKey<String>('scroll_list')),
      const Offset(0, 160),
    );
    await tester.pumpAndSettle();

    final restoredOpacity = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('composer')),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(restoredOpacity.opacity, 1.0);

    // hide + hideAccessoryOnScroll: false -> stays visible and chromeInset tracks composer.
    await pumpMode(
      behavior: MorphNavScrollBehavior.hide,
      hideAccessoryOnScroll: false,
    );
    await tester.drag(
      find.byKey(const ValueKey<String>('scroll_list')),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();

    final pinnedOpacity = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('composer')),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(pinnedOpacity.opacity, 1.0);
    expect(chromeBottom, greaterThanOrEqualTo(50.0));
  });

  testWidgets(
      'wide NavigationRail mode centers and caps bottomAccessory width in LTR and RTL',
      (tester) async {
    tester.view.physicalSize = const Size(960, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    double? chromeBottom;

    Future<void> pumpDir(TextDirection dir) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MorphThemePresets.buildTheme(
            seedColor: const Color(0xFF007AFF),
            brightness: Brightness.light,
            morphTheme: const MorphThemeData(
              style: MorphUiStyle.material,
              enableHaptics: false,
            ),
          ),
          home: Directionality(
            textDirection: dir,
            child: AdaptiveMorphNavScaffold(
              destinations: _destinations,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              bottomAccessoryMaxWidth: 640.0,
              bottomAccessory: const MorphFloatingComposer(
                key: ValueKey<String>('composer'),
                hintText: 'Wide composer',
              ),
              body: Builder(
                builder: (context) {
                  chromeBottom = MorphChromeInsetsScope.bottomInsetOf(context);
                  return const SizedBox.expand(key: ValueKey<String>('pane'));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpDir(TextDirection.ltr);
    final ltrPane = tester.getRect(find.byKey(const ValueKey<String>('pane')));
    final ltrComposer =
        tester.getRect(find.byKey(const ValueKey<String>('composer')));
    expect(ltrComposer.width, closeTo(640.0, 0.5));
    expect(ltrComposer.center.dx, closeTo(ltrPane.center.dx, 0.5));
    expect(chromeBottom, greaterThanOrEqualTo(50.0));

    await pumpDir(TextDirection.rtl);
    final rtlPane = tester.getRect(find.byKey(const ValueKey<String>('pane')));
    final rtlComposer =
        tester.getRect(find.byKey(const ValueKey<String>('composer')));
    expect(rtlComposer.width, closeTo(640.0, 0.5));
    expect(rtlComposer.center.dx, closeTo(rtlPane.center.dx, 0.5));
  });

  testWidgets(
      'breakpoint resize preserves bottomAccessory text and body scroll offset',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final scrollController = ScrollController();
    final textController = TextEditingController();
    addTearDown(scrollController.dispose);
    addTearDown(textController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.material,
            enableHaptics: false,
          ),
        ),
        home: AdaptiveMorphNavScaffold(
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          bottomAccessory: MorphFloatingComposer(
            key: const ValueKey<String>('composer'),
            controller: textController,
            hintText: 'Draft',
          ),
          body: _StatefulScrollTab(scrollController: scrollController),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Tea 15 + Cake 20');
    scrollController.jumpTo(260);
    await tester.pump();

    tester.view.physicalSize = const Size(840, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(textController.text, 'Tea 15 + Cake 20');
    expect(scrollController.offset, 260);

    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    expect(find.byType(MorphFloatingNavBar), findsOneWidget);
    expect(textController.text, 'Tea 15 + Cake 20');
    expect(scrollController.offset, 260);
  });
}
