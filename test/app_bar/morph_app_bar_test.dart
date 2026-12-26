import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrapApp({
  required Widget home,
  required MorphUiStyle style,
  MorphAppBarVariant appBarVariant = MorphAppBarVariant.floating,
  Brightness brightness = Brightness.light,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    themeAnimationDuration: Duration.zero,
    theme: MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: brightness,
      morphTheme: MorphThemeData(
        style: style,
        appBarVariant: appBarVariant,
        enableHaptics: false,
      ),
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 800),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: textDirection,
        child: home,
      ),
    ),
  );
}

void main() {
  group('MorphAppBar', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Material 3 renders zero BackdropFilter and left-aligns title ($brightness)',
        (tester) async {
          await tester.pumpWidget(
            _wrapApp(
              style: MorphUiStyle.material,
              brightness: brightness,
              home: Scaffold(
                appBar: const MorphAppBar(
                  title: Text('Dashboard'),
                  floatingActions: true,
                  actions: <Widget>[
                    IconButton(
                      onPressed: null,
                      icon: Icon(Icons.settings_outlined),
                    ),
                  ],
                ),
                body: ListView.builder(
                  itemCount: 40,
                  itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
                ),
              ),
            ),
          );

          expect(find.byType(BackdropFilter), findsNothing);
          final toolbar =
              tester.widget<NavigationToolbar>(find.byType(NavigationToolbar));
          expect(toolbar.centerMiddle, isFalse);

          // Scroll down to trigger scrolled-under tonal state.
          await tester.drag(find.byType(ListView), const Offset(0, -200));
          await tester.pumpAndSettle();

          expect(find.byType(BackdropFilter), findsNothing);
        },
      );

      testWidgets(
        'Cupertino classic centers title and toggles frosted glass on scroll ($brightness)',
        (tester) async {
          await tester.pumpWidget(
            _wrapApp(
              style: MorphUiStyle.cupertino,
              brightness: brightness,
              home: Scaffold(
                appBar: const MorphAppBar(
                  variant: MorphAppBarVariant.classic,
                  title: Text('Schedule'),
                ),
                body: ListView.builder(
                  itemCount: 40,
                  itemBuilder: (_, i) => ListTile(title: Text('Item $i')),
                ),
              ),
            ),
          );

          final toolbar =
              tester.widget<NavigationToolbar>(find.byType(NavigationToolbar));
          expect(toolbar.centerMiddle, isTrue);
          // At rest there is zero BackdropFilter.
          expect(find.byType(BackdropFilter), findsNothing);

          // Scroll down -> frosted glass backing appears.
          await tester.drag(find.byType(ListView), const Offset(0, -240));
          await tester.pumpAndSettle();
          expect(find.byType(BackdropFilter), findsOneWidget);

          // Scroll back to top -> returns to transparent rest state.
          await tester.drag(find.byType(ListView), const Offset(0, 400));
          await tester.pumpAndSettle();
          expect(find.byType(BackdropFilter), findsNothing);
        },
      );
    }

    testWidgets(
      'scrolledUnderGlass false keeps zero BackdropFilter in Cupertino classic',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
                variant: MorphAppBarVariant.classic,
                title: Text('Flat'),
                scrolledUnderGlass: false,
                forceScrolledUnder: true,
              ),
              body: SizedBox.expand(),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'explicit centerTitle override overrides adaptive default',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.material,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: Text('Centered M3'),
                centerTitle: true,
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(
          tester
              .widget<NavigationToolbar>(find.byType(NavigationToolbar))
              .centerMiddle,
          isTrue,
        );

        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: Text('Left Cupertino'),
                centerTitle: false,
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(
          tester
              .widget<NavigationToolbar>(find.byType(NavigationToolbar))
              .centerMiddle,
          isFalse,
        );
      },
    );

    testWidgets(
      'floatingActions wraps Cupertino classic actions in MorphGlassSurface and stays tappable',
      (tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                variant: MorphAppBarVariant.classic,
                title: const Text('Actions'),
                floatingActions: true,
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Add',
                    icon: const Icon(Icons.add),
                    onPressed: () => tapped += 1,
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(MorphGlassSurface), findsOneWidget);
        expect(find.byType(BackdropFilter), findsOneWidget);

        await tester.tap(find.byTooltip('Add'));
        await tester.pump();
        expect(tapped, 1);
      },
    );

    testWidgets(
      'theme appBarVariant defaults to floating, respects classic, and allows widget override',
      (tester) async {
        // Theme classic -> frosted full-width bar on scroll.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            appBarVariant: MorphAppBarVariant.classic,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: Text('Classic Global'),
                forceScrolledUnder: true,
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(BackdropGroup), findsNothing);
        expect(find.byType(BackdropFilter), findsOneWidget);

        // Component floating overrides theme classic.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            appBarVariant: MorphAppBarVariant.classic,
            home: const Scaffold(
              appBar: MorphAppBar(
                variant: MorphAppBarVariant.floating,
                title: Text('Floating Override'),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'floating actionsGrouping auto merges plain icons, keeps self-surfaced pills unwrapped, supports separate and none',
      (tester) async {
        var searchTaps = 0;
        var moreTaps = 0;

        // 1 plain IconButton -> 1 circular 44x44 orb.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('Single'),
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.search),
                    onPressed: () => searchTaps += 1,
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        final singleGlass =
            tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface));
        expect(singleGlass.isCircle, isTrue);
        expect(
          tester.getSize(find.byType(MorphGlassSurface)),
          const Size(44, 44),
        );

        // 2 plain IconButtons -> 1 merged capsule, both tappable.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('Merged'),
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.search),
                    onPressed: () => searchTaps += 1,
                  ),
                  IconButton(
                    tooltip: 'More',
                    icon: const Icon(Icons.more_horiz),
                    onPressed: () => moreTaps += 1,
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(MorphGlassSurface), findsOneWidget);
        final mergedGlass =
            tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface));
        expect(mergedGlass.isCircle, isFalse);
        expect(find.byType(MorphAppBarGroup), findsOneWidget);

        await tester.tap(find.byTooltip('Search'));
        await tester.tap(find.byTooltip('More'));
        await tester.pump();
        expect(searchTaps, 1);
        expect(moreTaps, 1);

        // Mixed [MorphPill, IconButton] -> zero double-glass wrapping.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('Mixed'),
                actions: <Widget>[
                  const MorphPill(label: 'Synced'),
                  IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () {},
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(MorphGlassSurface), findsOneWidget);
        expect(find.byType(MorphAppBarGroup), findsNothing);

        // separate -> 2 circular islands.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('Separate'),
                actionsGrouping: MorphAppBarActionsGrouping.separate,
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.search),
                    onPressed: () {},
                  ),
                  IconButton(
                    tooltip: 'More',
                    icon: const Icon(Icons.more_horiz),
                    onPressed: () {},
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        final separateSurfaces = tester
            .widgetList<MorphGlassSurface>(find.byType(MorphGlassSurface))
            .toList();
        expect(separateSurfaces, hasLength(2));
        expect(separateSurfaces.every((s) => s.isCircle), isTrue);

        // none -> zero auto-wrapping.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('None'),
                actionsGrouping: MorphAppBarActionsGrouping.none,
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.search),
                    onPressed: () {},
                  ),
                  IconButton(
                    tooltip: 'More',
                    icon: const Icon(Icons.more_horiz),
                    onPressed: () {},
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(MorphGlassSurface), findsNothing);
      },
    );

    testWidgets(
      'MorphAppBarButton, MorphAppBarGroup, and MorphAppBarIsland render glass in Cupertino and zero blur in Material',
      (tester) async {
        var upgradeTaps = 0;

        // Cupertino chat layout (orb + pill with centerTitle: false + orb).
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                leading: MorphAppBarButton.icon(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onPressed: () {},
                ),
                centerTitle: false,
                title: MorphAppBarButton.pill(
                  icon: Icons.auto_awesome,
                  label: 'Upgrade',
                  onPressed: () => upgradeTaps += 1,
                ),
                actions: <Widget>[
                  MorphAppBarGroup(
                    children: <Widget>[
                      MorphAppBarButton.icon(
                        icon: Icons.search,
                        tooltip: 'Search',
                        onPressed: () {},
                      ),
                      MorphAppBarButton.icon(
                        icon: Icons.more_horiz,
                        tooltip: 'More',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  const MorphAppBarIsland(
                    child: Text('Beta'),
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        // 1 leading orb + 1 title pill + 1 shared group + 1 island = 4 surfaces (no double-glass).
        expect(find.byType(MorphGlassSurface), findsNWidgets(4));
        expect(find.byType(BackdropGroup), findsOneWidget);

        await tester.tap(find.text('Upgrade'));
        await tester.pump();
        expect(upgradeTaps, 1);

        // Material 3: zero BackdropFilter and zero MorphGlassSurface.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.material,
            home: Scaffold(
              appBar: MorphAppBar(
                leading: MorphAppBarButton.icon(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onPressed: () {},
                ),
                title: MorphAppBarButton.pill(
                  icon: Icons.auto_awesome,
                  label: 'Upgrade',
                  onPressed: () {},
                ),
                actions: <Widget>[
                  MorphAppBarGroup(
                    children: <Widget>[
                      MorphAppBarButton.icon(
                        icon: Icons.search,
                        tooltip: 'Search',
                        onPressed: () {},
                      ),
                      MorphAppBarButton.icon(
                        icon: Icons.more_horiz,
                        tooltip: 'More',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(MorphGlassSurface), findsNothing);
      },
    );

    testWidgets(
      'floating top scrim fades in on scroll, resets with key, respects disableAnimations, and can be disabled',
      (tester) async {
        Widget buildBar({
          required int tab,
          bool? showTopScrim,
          bool disableAnimations = false,
        }) {
          return _wrapApp(
            style: MorphUiStyle.cupertino,
            disableAnimations: disableAnimations,
            home: Scaffold(
              appBar: MorphAppBar(
                title: const Text('Projects'),
                scrolledUnderResetKey: tab,
                showTopScrim: showTopScrim,
              ),
              body: ListView.builder(
                itemCount: 40,
                itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildBar(tab: 0));
        expect(find.byType(AnimatedOpacity), findsOneWidget);
        expect(
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
          0.0,
        );

        await tester.drag(find.byType(ListView), const Offset(0, -240));
        await tester.pumpAndSettle();
        expect(
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
          1.0,
        );

        // Reset key clears scrim opacity back to 0.
        await tester.pumpWidget(buildBar(tab: 1, disableAnimations: true));
        final resetOpacity =
            tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
        expect(resetOpacity.opacity, 0.0);
        expect(resetOpacity.duration, Duration.zero);

        // showTopScrim: false omits AnimatedOpacity completely.
        await tester.pumpWidget(buildBar(tab: 2, showTopScrim: false));
        expect(find.byType(AnimatedOpacity), findsNothing);
      },
    );

    testWidgets(
      'floating implied drawer, close, and back buttons render as circular glass orbs',
      (tester) async {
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
            home: Builder(
              builder: (context) => Scaffold(
                drawer: const Drawer(child: Text('Drawer Menu')),
                appBar: const MorphAppBar(title: Text('Home')),
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) => const Scaffold(
                          appBar: MorphAppBar(title: Text('Modal')),
                          body: SizedBox.expand(),
                        ),
                      ),
                    ),
                    child: const Text('Modal'),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
        expect(
          tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface)).isCircle,
          isTrue,
        );

        await tester.tap(find.text('Modal'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
      },
    );

    testWidgets(
      'floating leading circular orbs stay 44x44 and vertically centered across all leading modes',
      (tester) async {
        void expectCenteredOrb() {
          final surfaceFinder = find.byType(MorphGlassSurface);
          expect(surfaceFinder, findsOneWidget);
          final surface = tester.widget<MorphGlassSurface>(surfaceFinder);
          expect(surface.isCircle, isTrue);
          expect(tester.getSize(surfaceFinder), const Size(44, 44));
          final toolbarCenterY =
              tester.getCenter(find.byType(NavigationToolbar)).dy;
          final orbCenterY = tester.getCenter(surfaceFinder).dy;
          expect(orbCenterY, closeTo(toolbarCenterY, 0.01));
        }

        // 1. Implied drawer orb.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              drawer: Drawer(child: Text('Drawer Menu')),
              appBar: MorphAppBar(title: Text('Drawer')),
              body: SizedBox.expand(),
            ),
          ),
        );
        expectCenteredOrb();

        // 2. Custom MorphAppBarButton.icon leading.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                leading: MorphAppBarButton.icon(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onPressed: () {},
                ),
                title: const Text('Button'),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expectCenteredOrb();

        // 3. Plain IconButton leading auto-wrapped as circular orb.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                leading: IconButton(
                  tooltip: 'Info',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () {},
                ),
                title: const Text('Plain'),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expectCenteredOrb();

        // 4. Custom leading with explicit leadingWidth: 52.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                leadingWidth: 52,
                leading: MorphAppBarButton.icon(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back',
                  onPressed: () {},
                ),
                title: const Text('Wide'),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expectCenteredOrb();

        // 5. Implied back orb (pushed route) & 6. implied close orb (fullscreenDialog).
        await tester.pumpWidget(
          MaterialApp(
            themeAnimationDuration: Duration.zero,
            theme: MorphThemePresets.buildTheme(
              seedColor: const Color(0xFF007AFF),
              brightness: Brightness.light,
              morphTheme: const MorphThemeData(
                style: MorphUiStyle.cupertino,
                enableHaptics: false,
              ),
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const Scaffold(
                            appBar: MorphAppBar(title: Text('Detail')),
                            body: SizedBox.expand(),
                          ),
                        ),
                      ),
                      child: const Text('Push Detail'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => const Scaffold(
                            appBar: MorphAppBar(title: Text('Modal')),
                            body: SizedBox.expand(),
                          ),
                        ),
                      ),
                      child: const Text('Push Modal'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Push Detail'));
        await tester.pumpAndSettle();
        expectCenteredOrb();
        await tester.tap(find.byIcon(Icons.chevron_left_rounded));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Push Modal'));
        await tester.pumpAndSettle();
        expectCenteredOrb();
      },
    );

    testWidgets(
      'automaticallyImplyLeading pops route and mirrors Cupertino chevron in RTL',
      (tester) async {
        for (final direction in TextDirection.values) {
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
              builder: (context, child) => Directionality(
                textDirection: direction,
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const Scaffold(
                            appBar: MorphAppBar(title: Text('Detail')),
                            body: SizedBox.expand(),
                          ),
                        ),
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();

          final expectedIcon = direction == TextDirection.rtl
              ? Icons.chevron_right_rounded
              : Icons.chevron_left_rounded;
          expect(find.byIcon(expectedIcon), findsOneWidget);

          await tester.tap(find.byIcon(expectedIcon));
          await tester.pumpAndSettle();
          expect(find.text('Open'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'automaticallyImplyLeading renders BackButton in Material and pops',
      (tester) async {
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
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(
                          appBar: MorphAppBar(title: Text('Material Detail')),
                          body: SizedBox.expand(),
                        ),
                      ),
                    ),
                    child: const Text('Push'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Push'));
        await tester.pumpAndSettle();
        expect(find.byType(BackButton), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Push'), findsOneWidget);
      },
    );
  });

  group('MorphAppBarTitleButton', () {
    testWidgets(
      'capsule and inline variants render properly across Material and Cupertino',
      (tester) async {
        var taps = 0;

        // Material capsule: zero BackdropFilter.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.material,
            home: Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  icon: Icons.calendar_month_outlined,
                  label: '2026-12',
                  tabularFigures: true,
                  tooltip: 'Switch month',
                  onTap: () => taps += 1,
                ),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byTooltip('Switch month'), findsOneWidget);
        expect(find.bySemanticsLabel('Switch month'), findsOneWidget);

        await tester.tap(find.byType(MorphAppBarTitleButton));
        await tester.pump();
        expect(taps, 1);

        // Cupertino capsule: ClipRSuperellipse, optional glass mode.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  icon: Icons.calendar_month_outlined,
                  label: '2026-12',
                  useGlass: true,
                  showChevron: false,
                  onTap: () => taps += 1,
                ),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MorphGlassSurface), findsOneWidget);
        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);

        // Cupertino inline with subtitle.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  label: 'Week 8 · Current',
                  subtitle: 'Dec 21 - Dec 27',
                  variant: MorphAppBarTitleButtonVariant.inline,
                  onTap: () => taps += 1,
                ),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(find.text('Week 8 · Current'), findsOneWidget);
        expect(find.text('Dec 21 - Dec 27'), findsOneWidget);
        await tester.tap(find.byType(MorphAppBarTitleButton));
        await tester.pump();
        expect(taps, 2);
      },
    );

    testWidgets(
      'MorphAppBarTitleButton defaults to glass in floating bar and non-glass in classic bar or explicit false',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  icon: Icons.folder_outlined,
                  label: 'Floating Glass',
                ),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(MorphGlassSurface), findsOneWidget);

        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  icon: Icons.folder_outlined,
                  label: 'Explicit Off',
                  useGlass: false,
                ),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(find.byType(MorphGlassSurface), findsNothing);
      },
    );

    testWidgets(
      'floating title capsule stays 44dp tall and aligned with action orbs, and non-floating islands do not stretch to 56dp',
      (tester) async {
        // 1. Default floating title capsule vs 44x44 trailing orb.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                centerTitle: false,
                title: MorphAppBarTitleButton(
                  icon: Icons.calendar_month_outlined,
                  label: '2026-12',
                  tabularFigures: true,
                  onTap: () {},
                ),
                actions: <Widget>[
                  MorphAppBarButton.icon(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () {},
                  ),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );

        final titleSurface = find.descendant(
          of: find.byType(MorphAppBarTitleButton),
          matching: find.byType(MorphGlassSurface),
        );
        final actionSurface = find.descendant(
          of: find.byType(MorphAppBarButton),
          matching: find.byType(MorphGlassSurface),
        );
        expect(tester.getSize(titleSurface).height, 44.0);
        expect(tester.getSize(actionSurface), const Size(44.0, 44.0));
        expect(
          tester.getCenter(titleSurface).dy,
          closeTo(tester.getCenter(actionSurface).dy, 0.01),
        );

        // 2. Custom backgroundColor floating title capsule also stays 44dp.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                centerTitle: false,
                title: MorphAppBarTitleButton(
                  icon: Icons.calendar_month_outlined,
                  label: '2026-12',
                  backgroundColor: Colors.blue.withValues(alpha: 0.2),
                  onTap: () {},
                ),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(tester.getSize(titleSurface).height, 44.0);

        // 3. Floating title capsule with subtitle does not overflow or stretch to 56dp.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  label: 'Week 8',
                  subtitle: 'Dec 21 - Dec 27',
                  onTap: () {},
                ),
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(titleSurface).height, lessThan(56.0));
        expect(tester.getSize(titleSurface).height, greaterThanOrEqualTo(44.0));

        // 4. Non-floating Material 3 MorphAppBarIsland (circle & capsule) stays 44dp.
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.material,
            home: const Scaffold(
              appBar: MorphAppBar(
                centerTitle: false,
                leading: MorphAppBarIsland(
                  key: Key('circle_island'),
                  isCircle: true,
                  child: Icon(Icons.menu_rounded),
                ),
                title: MorphAppBarIsland(
                  key: Key('capsule_island'),
                  child: Text('Beta'),
                ),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );
        expect(
          tester.getSize(find.byKey(const Key('circle_island'))),
          const Size(44.0, 44.0),
        );
        expect(
          tester.getSize(find.byKey(const Key('capsule_island'))).height,
          44.0,
        );
      },
    );

    testWidgets(
      'non-glass Cupertino classic capsule uses ClipRSuperellipse and handles ellipsis overflow',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
                variant: MorphAppBarVariant.classic,
                title: MorphAppBarTitleButton(
                  icon: Icons.folder_outlined,
                  label: 'Extremely Long Semester Title That Must Truncate Cleanly',
                  maxWidth: 160,
                ),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(ClipRSuperellipse), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        final text = tester.widget<Text>(
          find.text(
            'Extremely Long Semester Title That Must Truncate Cleanly',
          ),
        );
        expect(text.overflow, TextOverflow.ellipsis);
        expect(text.maxLines, 1);
      },
    );

    testWidgets(
      'mirrors leading icon and chevron order in RTL',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            textDirection: TextDirection.rtl,
            home: const Scaffold(
              appBar: MorphAppBar(
                title: MorphAppBarTitleButton(
                  icon: Icons.calendar_month_outlined,
                  label: 'Month',
                ),
              ),
              body: SizedBox.expand(),
            ),
          ),
        );

        final iconRect =
            tester.getRect(find.byIcon(Icons.calendar_month_outlined));
        final chevronRect =
            tester.getRect(find.byIcon(Icons.keyboard_arrow_down_rounded));
        // In RTL, leading icon is placed to the right of the trailing chevron.
        expect(iconRect.center.dx, greaterThan(chevronRect.center.dx));
      },
    );

    testWidgets(
      'scrolledUnderResetKey clears scrolled-under state unless forceScrolledUnder is set',
      (tester) async {
        Widget buildBar({required int tab, bool? forceScrolledUnder}) {
          return _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
                variant: MorphAppBarVariant.classic,
                title: const Text('Tabs'),
                scrolledUnderResetKey: tab,
                forceScrolledUnder: forceScrolledUnder,
              ),
              body: ListView.builder(
                itemCount: 40,
                itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildBar(tab: 0));
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.drag(find.byType(ListView), const Offset(0, -240));
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsOneWidget);

        // Changing scrolledUnderResetKey clears scrolled glass.
        await tester.pumpWidget(buildBar(tab: 1));
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNothing);

        // forceScrolledUnder takes precedence over reset key.
        await tester.pumpWidget(buildBar(tab: 2, forceScrolledUnder: true));
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsOneWidget);
      },
    );
  });
}
