import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _buildNavHost({
  required MorphUiStyle style,
  required MorphNavScrollBehavior scrollBehavior,
  required void Function(BuildContext context) onBodyContext,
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
    builder: (context, child) => Directionality(
      textDirection: textDirection,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
    ),
    home: AdaptiveMorphNavScaffold(
      scrollBehavior: scrollBehavior,
      destinations: const <MorphNavDestination>[
        MorphNavDestination(label: 'Feed', icon: Icons.dynamic_feed_outlined),
        MorphNavDestination(label: 'Settings', icon: Icons.tune_outlined),
      ],
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      body: Builder(
        builder: (context) {
          onBodyContext(context);
          return ListView.builder(
            itemCount: 60,
            itemBuilder: (_, i) => SizedBox(
              height: 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Row $i'),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  tearDown(MorphToast.dismissActive);

  group('MorphToast visual styles and tones', () {
    for (final brightness in Brightness.values) {
      for (final tone in MorphToastTone.values) {
        testWidgets(
          'Material renders $tone with zero BackdropFilter ($brightness)',
          (tester) async {
            addTearDown(MorphToast.dismissActive);
            late BuildContext hostContext;

            await tester.pumpWidget(
              MaterialApp(
                theme: MorphThemePresets.buildTheme(
                  seedColor: const Color(0xFF007AFF),
                  brightness: brightness,
                  morphTheme: const MorphThemeData(
                    style: MorphUiStyle.material,
                    enableHaptics: false,
                  ),
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (context) {
                      hostContext = context;
                      return const SizedBox.expand();
                    },
                  ),
                ),
              ),
            );

            showMorphToast(
              hostContext,
              message: 'Toast $tone',
              tone: tone,
              duration: Duration.zero,
            );
            await tester.pumpAndSettle();

            expect(find.text('Toast $tone'), findsOneWidget);
            expect(find.byType(BackdropFilter), findsNothing);
          },
        );

        testWidgets(
          'Cupertino renders $tone with glass blur and superellipse ($brightness)',
          (tester) async {
            addTearDown(MorphToast.dismissActive);
            late BuildContext hostContext;

            await tester.pumpWidget(
              MaterialApp(
                theme: MorphThemePresets.buildTheme(
                  seedColor: const Color(0xFF007AFF),
                  brightness: brightness,
                  morphTheme: const MorphThemeData(
                    style: MorphUiStyle.cupertino,
                    enableHaptics: false,
                  ),
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (context) {
                      hostContext = context;
                      return const SizedBox.expand();
                    },
                  ),
                ),
              ),
            );

            showMorphToast(
              hostContext,
              message: 'Glass $tone',
              tone: tone,
              duration: Duration.zero,
            );
            await tester.pumpAndSettle();

            expect(find.text('Glass $tone'), findsOneWidget);
            expect(find.byType(BackdropFilter), findsOneWidget);
            expect(find.byType(ClipRSuperellipse), findsOneWidget);
          },
        );
      }
    }
  });

  group('MorphToast chrome inset avoidance (4 modes)', () {
    testWidgets(
      'avoids expanded, compact, hidden docks and wide NavigationRail',
      (tester) async {
        addTearDown(() {
          MorphToast.dismissActive();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        tester.view.physicalSize = const Size(390, 800);
        tester.view.devicePixelRatio = 1.0;

        late BuildContext bodyCtx;

        // 1. Narrow expanded dock.
        await tester.pumpWidget(
          _buildNavHost(
            style: MorphUiStyle.cupertino,
            scrollBehavior: MorphNavScrollBehavior.none,
            onBodyContext: (ctx) => bodyCtx = ctx,
          ),
        );
        await tester.pumpAndSettle();

        final expandedDockRect =
            tester.getRect(find.byType(MorphFloatingNavBar));
        showMorphToast(
          bodyCtx,
          message: 'Expanded toast',
          duration: Duration.zero,
        );
        await tester.pumpAndSettle();
        final expandedToastRect = tester.getRect(find.byType(MorphToast));
        expect(expandedToastRect.bottom, lessThanOrEqualTo(expandedDockRect.top));
        MorphToast.dismissActive();
        await tester.pumpAndSettle();

        // 2. Narrow compact dock (scrolled down).
        await tester.pumpWidget(
          _buildNavHost(
            style: MorphUiStyle.cupertino,
            scrollBehavior: MorphNavScrollBehavior.compact,
            onBodyContext: (ctx) => bodyCtx = ctx,
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -180));
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<MorphFloatingNavBar>(find.byType(MorphFloatingNavBar))
              .compact,
          isTrue,
        );
        final compactDockRect =
            tester.getRect(find.byType(MorphFloatingNavBar));
        showMorphToast(
          bodyCtx,
          message: 'Compact toast',
          duration: Duration.zero,
        );
        await tester.pumpAndSettle();
        final compactToastRect = tester.getRect(find.byType(MorphToast));
        expect(compactToastRect.bottom, greaterThan(expandedToastRect.bottom));
        expect(compactToastRect.bottom, lessThanOrEqualTo(compactDockRect.top));
        MorphToast.dismissActive();
        await tester.pumpAndSettle();

        // 3. Narrow hidden dock (scrolled down).
        await tester.pumpWidget(
          _buildNavHost(
            style: MorphUiStyle.cupertino,
            scrollBehavior: MorphNavScrollBehavior.hide,
            onBodyContext: (ctx) => bodyCtx = ctx,
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -180));
        await tester.pumpAndSettle();

        expect(MorphChromeInsetsScope.isBottomMinimizedOf(bodyCtx), isTrue);
        showMorphToast(
          bodyCtx,
          message: 'Hidden toast',
          duration: Duration.zero,
        );
        await tester.pumpAndSettle();
        final hiddenToastRect = tester.getRect(find.byType(MorphToast));
        expect((800.0 - hiddenToastRect.bottom - 12.0).abs(), lessThan(2.0));
        expect(hiddenToastRect.bottom, greaterThan(compactToastRect.bottom));
        MorphToast.dismissActive();
        await tester.pumpAndSettle();

        // 4. Wide NavigationRail (900x800).
        tester.view.physicalSize = const Size(900, 800);
        await tester.pumpWidget(
          _buildNavHost(
            style: MorphUiStyle.cupertino,
            scrollBehavior: MorphNavScrollBehavior.none,
            onBodyContext: (ctx) => bodyCtx = ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        showMorphToast(
          bodyCtx,
          message:
              'Wide rail toast message verifying maxWidth constraint stays readable',
          duration: Duration.zero,
        );
        await tester.pumpAndSettle();
        final railToastRect = tester.getRect(find.byType(MorphToast));
        expect((800.0 - railToastRect.bottom - 12.0).abs(), lessThan(2.0));
        expect(railToastRect.width, lessThanOrEqualTo(480.0));
      },
    );

    testWidgets('lifts above keyboard viewInsets.bottom', (tester) async {
      addTearDown(() {
        MorphToast.dismissActive();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);

      late BuildContext hostContext;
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
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      showMorphToast(
        hostContext,
        message: 'Above keyboard',
        duration: Duration.zero,
      );
      await tester.pumpAndSettle();

      final toastRect = tester.getRect(find.byType(MorphToast));
      expect(toastRect.bottom, lessThanOrEqualTo(800.0 - 260.0));
    });
  });

  group('MorphToast lifecycle, interaction, RTL, and accessibility', () {
    testWidgets(
      'replaces previous toast cleanly without stacking',
      (tester) async {
        addTearDown(MorphToast.dismissActive);
        late BuildContext hostContext;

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
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  hostContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        );

        final first = showMorphToast(
          hostContext,
          message: 'First message',
          duration: Duration.zero,
        );
        await tester.pump();
        expect(find.text('First message'), findsOneWidget);
        expect(first.isVisible, isTrue);

        final second = showMorphToast(
          hostContext,
          message: 'Second message',
          duration: Duration.zero,
        );
        await tester.pumpAndSettle();

        expect(first.isVisible, isFalse);
        expect(second.isVisible, isTrue);
        expect(find.byType(MorphToast), findsOneWidget);
        expect(find.text('First message'), findsNothing);
        expect(find.text('Second message'), findsOneWidget);
      },
    );

    testWidgets(
      'auto-dismisses after duration and supports manual handle dismiss',
      (tester) async {
        addTearDown(MorphToast.dismissActive);
        late BuildContext hostContext;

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
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  hostContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        );

        final autoHandle = showMorphToast(
          hostContext,
          message: 'Auto bye',
          duration: const Duration(milliseconds: 500),
        );
        await tester.pump();
        expect(autoHandle.isVisible, isTrue);
        expect(find.text('Auto bye'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 550));
        await tester.pumpAndSettle();
        expect(autoHandle.isVisible, isFalse);
        expect(find.text('Auto bye'), findsNothing);

        final manualHandle = showMorphToast(
          hostContext,
          message: 'Manual bye',
          duration: const Duration(seconds: 5),
        );
        await tester.pumpAndSettle();
        expect(manualHandle.isVisible, isTrue);

        manualHandle.dismiss();
        await tester.pumpAndSettle();
        expect(manualHandle.isVisible, isFalse);
        expect(find.text('Manual bye'), findsNothing);
      },
    );

    testWidgets('supports swipe-to-dismiss', (tester) async {
      addTearDown(MorphToast.dismissActive);
      late BuildContext hostContext;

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
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      final handle = showMorphToast(
        hostContext,
        message: 'Swipe me down',
        duration: Duration.zero,
      );
      await tester.pumpAndSettle();
      expect(find.text('Swipe me down'), findsOneWidget);

      await tester.drag(find.byType(MorphToast), const Offset(0, 140));
      await tester.pumpAndSettle();

      expect(handle.isVisible, isFalse);
      expect(find.text('Swipe me down'), findsNothing);
    });

    testWidgets('invokes action callback and dismisses toast', (tester) async {
      addTearDown(MorphToast.dismissActive);
      late BuildContext hostContext;
      var undone = 0;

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
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      final handle = showMorphToast(
        hostContext,
        message: 'Entry deleted',
        tone: MorphToastTone.warning,
        actionLabel: 'Undo',
        onAction: () => undone += 1,
        duration: Duration.zero,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(undone, 1);
      expect(handle.isVisible, isFalse);
      expect(find.text('Entry deleted'), findsNothing);
    });

    testWidgets(
      'handles disableAnimations, exposes liveRegion semantics, and mirrors in RTL',
      (tester) async {
        addTearDown(MorphToast.dismissActive);
        late BuildContext hostContext;
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: MorphThemePresets.buildTheme(
                seedColor: const Color(0xFF007AFF),
                brightness: Brightness.dark,
                morphTheme: const MorphThemeData(
                  style: MorphUiStyle.cupertino,
                  enableHaptics: false,
                ),
              ),
              builder: (context, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(disableAnimations: true),
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    hostContext = context;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          );

          final handle = showMorphToast(
            hostContext,
            message: 'Saved successfully',
            tone: MorphToastTone.success,
            actionLabel: 'View',
            onAction: () {},
            duration: Duration.zero,
          );
          await tester.pump();

          final iconRect =
              tester.getRect(find.byIcon(Icons.check_circle_rounded));
          final actionRect = tester.getRect(find.text('View'));
          // In RTL, leading tone icon sits to the right of the trailing action.
          expect(iconRect.center.dx, greaterThan(actionRect.center.dx));

          final semanticsNode = tester.getSemantics(find.byType(MorphToast));
          expect(semanticsNode.flagsCollection.isLiveRegion, isTrue);

          handle.dismiss();
          await tester.pump();
          expect(handle.isVisible, isFalse);
          expect(find.text('Saved successfully'), findsNothing);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
