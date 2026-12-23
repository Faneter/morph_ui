import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    themeAnimationDuration: Duration.zero,
    theme: MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: brightness,
      morphTheme: MorphThemeData(
        style: style,
        useSuperellipse: useSuperellipse,
        enableHaptics: false,
      ),
    ),
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: disableAnimations,
        textScaler: textScaler,
      ),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders dual styles across light & dark with zero BackdropFilter',
      (tester) async {
    final handle = tester.ensureSemantics();
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        var expanded = false;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              style: style,
              brightness: brightness,
              child: MorphCollapsibleHeader(
                title: '2026-12',
                summary: '12 entries',
                badge: const MorphPill(
                  label: '1 pending',
                  size: MorphPillSize.compact,
                ),
                trailing: const Icon(Icons.more_horiz, size: 18),
                highlighted: true,
                expanded: expanded,
                onToggle: () => setState(() => expanded = !expanded),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('2026-12'), findsOneWidget);
        expect(find.text('12 entries'), findsOneWidget);
        expect(find.text('1 pending'), findsOneWidget);
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsWidgets);
          expect(find.byType(InkWell), findsNothing);
        } else {
          expect(find.byType(InkWell), findsOneWidget);
        }

        await tester.tap(find.text('2026-12'));
        await tester.pumpAndSettle();
        expect(expanded, isTrue);
        final semantics = tester.getSemantics(find.text('2026-12'));
        expect(semantics.flagsCollection.isExpanded, isNotNull);
      }
    }
    handle.dispose();
  });

  testWidgets('supports showSurface: false and useSuperellipse toggle',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: MorphCollapsibleHeader(
          title: 'Today · 3 items',
          showSurface: false,
          dense: true,
          expanded: false,
          onToggle: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);
    expect(find.text('Today · 3 items'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphCollapsibleHeader(
          title: 'Flat Material',
          showSurface: false,
          expanded: true,
          onToggle: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InkWell), findsOneWidget);
  });

  testWidgets('rotates leading chevron in LTR/RTL and trailing chevron downward',
      (tester) async {
    // Leading chevron in LTR: 0.0 -> 0.25
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.ltr,
        disableAnimations: true,
        child: MorphCollapsibleHeader(
          title: 'Month LTR',
          chevronPosition: MorphCollapsibleChevronPosition.leading,
          expanded: false,
          onToggle: () {},
        ),
      ),
    );
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0.0,
    );

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.ltr,
        disableAnimations: true,
        child: MorphCollapsibleHeader(
          title: 'Month LTR',
          chevronPosition: MorphCollapsibleChevronPosition.leading,
          expanded: true,
          onToggle: () {},
        ),
      ),
    );
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0.25,
    );

    // Leading chevron in RTL: 0.0 -> -0.25
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.rtl,
        disableAnimations: true,
        child: MorphCollapsibleHeader(
          title: 'Month RTL',
          chevronPosition: MorphCollapsibleChevronPosition.leading,
          expanded: true,
          onToggle: () {},
        ),
      ),
    );
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      -0.25,
    );

    // Trailing chevron: 0.0 -> 0.5
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        disableAnimations: true,
        child: MorphCollapsibleHeader(
          title: 'Trailing',
          chevronPosition: MorphCollapsibleChevronPosition.trailing,
          expanded: true,
          onToggle: () {},
        ),
      ),
    );
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0.5,
    );
  });

  testWidgets('supports custom header, disabled onToggle: null, and large textScaler',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textScaler: const TextScaler.linear(1.6),
        child: const MorphCollapsibleHeader(
          header: Text('Custom Sliver Header Title Wrapping Smoothly'),
          expanded: false,
          onToggle: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Custom Sliver Header Title Wrapping Smoothly'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
