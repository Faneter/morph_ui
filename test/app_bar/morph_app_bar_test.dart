import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrapApp({
  required Widget home,
  required MorphUiStyle style,
  Brightness brightness = Brightness.light,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: brightness,
      morphTheme: MorphThemeData(
        style: style,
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
        'Cupertino centers title and toggles frosted glass on scroll ($brightness)',
        (tester) async {
          await tester.pumpWidget(
            _wrapApp(
              style: MorphUiStyle.cupertino,
              brightness: brightness,
              home: Scaffold(
                appBar: const MorphAppBar(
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
      'scrolledUnderGlass false keeps zero BackdropFilter in Cupertino',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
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
      'floatingActions wraps Cupertino actions in MorphGlassSurface and stays tappable',
      (tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: Scaffold(
              appBar: MorphAppBar(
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
      'non-glass Cupertino capsule uses ClipRSuperellipse and handles ellipsis overflow',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            style: MorphUiStyle.cupertino,
            home: const Scaffold(
              appBar: MorphAppBar(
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
