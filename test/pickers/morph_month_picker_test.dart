import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _host({
  required MorphUiStyle style,
  required Future<void> Function(BuildContext context) onOpen,
  Brightness brightness = Brightness.light,
  TextDirection textDirection = TextDirection.ltr,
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
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => onOpen(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('MorphMonth value helpers work accurately', () {
    final parsed = MorphMonth.tryParse('2026-04');
    expect(parsed, const MorphMonth(2026, 4));
    expect(parsed!.formatIso(), '2026-04');
    expect(parsed.toDateTime(), DateTime(2026, 4));
    expect(MorphMonth.fromDateTime(DateTime(2026, 12, 23)),
        const MorphMonth(2026, 12));
    expect(MorphMonth.tryParse('2026-13'), isNull);
    expect(MorphMonth.tryParse('invalid'), isNull);
    expect(
      const MorphMonth(2025, 12).compareTo(const MorphMonth(2026, 1)),
      lessThan(0),
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'Material picker renders zero BackdropFilter, dots, and returns tapped month ($brightness)',
      (tester) async {
        MorphMonth? result;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.material,
            brightness: brightness,
            onOpen: (ctx) async {
              result = await showMorphMonthPicker(
                context: ctx,
                initialMonth: const MorphMonth(2026, 12),
                currentMonth: const MorphMonth(2026, 12),
                hasDataIndicator: (m) =>
                    m == const MorphMonth(2026, 3) ||
                    m == const MorphMonth(2026, 12),
              );
            },
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        // Dot renders for unselected month with data, hidden on selected month.
        expect(find.byKey(const ValueKey<String>('morph_month_dot_2026-03')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('morph_month_dot_2026-12')),
            findsNothing);

        await tester.tap(find.text('Mar'));
        await tester.pumpAndSettle();
        expect(result, const MorphMonth(2026, 3));
      },
    );

    testWidgets(
      'Cupertino picker renders ClipRSuperellipse and supports year switching ($brightness)',
      (tester) async {
        MorphMonth? result;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.cupertino,
            brightness: brightness,
            onOpen: (ctx) async {
              result = await showMorphMonthPicker(
                context: ctx,
                initialMonth: const MorphMonth(2026, 5),
                currentMonth: const MorphMonth(2026, 12),
                firstYear: 2025,
                lastYear: 2027,
              );
            },
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.byType(ClipRSuperellipse), findsWidgets);

        await tester.tap(find.byTooltip('Previous year'));
        await tester.pumpAndSettle();
        expect(find.text('2025'), findsOneWidget);
        // Previous year button disabled at lower bound firstYear.
        final prevBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('Previous year'),
            matching: find.byType(IconButton),
          ),
        );
        expect(prevBtn.onPressed, isNull);

        await tester.tap(find.text('2025'));
        await tester.pumpAndSettle();
        expect(find.byType(YearPicker), findsOneWidget);

        await tester.tap(find.text('2027'));
        await tester.pumpAndSettle();
        expect(find.byType(YearPicker), findsNothing);
        expect(find.text('2027'), findsOneWidget);

        await tester.tap(find.text('Jul'));
        await tester.pumpAndSettle();
        expect(result, const MorphMonth(2027, 7));
      },
    );
  }

  testWidgets(
    'This Month and Cancel actions return expected results and RTL mirrors chevrons',
    (tester) async {
      MorphMonth? result = const MorphMonth(2020, 1);

      await tester.pumpWidget(
        _host(
          style: MorphUiStyle.cupertino,
          textDirection: TextDirection.rtl,
          onOpen: (ctx) async {
            result = await showMorphMonthPicker(
              context: ctx,
              initialMonth: const MorphMonth(2024, 2),
              currentMonth: const MorphMonth(2026, 12),
            );
          },
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // In RTL, Previous year shows right chevron, Next year shows left chevron.
      final prevIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byTooltip('Previous year'),
          matching: find.byType(Icon),
        ),
      );
      expect(prevIcon.icon, Icons.chevron_right_rounded);

      await tester.tap(find.text('This Month'));
      await tester.pumpAndSettle();
      expect(result, const MorphMonth(2026, 12));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    },
  );
}
