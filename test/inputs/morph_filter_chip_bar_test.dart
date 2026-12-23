import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  required MorphUiStyle style,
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
    home: Directionality(
      textDirection: textDirection,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  const options = <MorphFilterChipOption<String>>[
    MorphFilterChipOption<String>(value: 'all', label: 'All'),
    MorphFilterChipOption<String>(value: 'expense', label: 'Expense'),
    MorphFilterChipOption<String>(value: 'income', label: 'Income'),
    MorphFilterChipOption<String>(
      value: 'disabled',
      label: 'Locked',
      enabled: false,
    ),
  ];

  for (final brightness in Brightness.values) {
    testWidgets(
      'Material single-select renders zero BackdropFilter and updates selection ($brightness)',
      (tester) async {
        String selected = 'all';
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              style: MorphUiStyle.material,
              brightness: brightness,
              child: MorphFilterChipBar<String>(
                options: options,
                selectedValue: selected,
                onSelected: (v) => setState(() => selected = v),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        await tester.tap(find.text('Expense'));
        await tester.pump();
        expect(selected, 'expense');

        // Disabled chip ignores tap.
        await tester.tap(find.text('Locked'));
        await tester.pump();
        expect(selected, 'expense');
      },
    );

    testWidgets(
      'Cupertino multi-select renders ClipRSuperellipse with zero BackdropFilter ($brightness)',
      (tester) async {
        final selected = <String>{'all'};
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              style: MorphUiStyle.cupertino,
              brightness: brightness,
              child: MorphFilterChipBar<String>(
                options: options,
                selectedValues: selected,
                onSelected: (v) => setState(() {
                  if (!selected.add(v)) selected.remove(v);
                }),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(ClipRSuperellipse), findsNWidgets(options.length));

        await tester.tap(find.text('Income'));
        await tester.pump();
        expect(selected, containsAll(<String>['all', 'income']));

        await tester.tap(find.text('All'));
        await tester.pump();
        expect(selected, equals(<String>{'income'}));
      },
    );
  }

  testWidgets(
    'expanded row lays out equal-width quick-date pills and exposes selected semantics',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            style: MorphUiStyle.cupertino,
            child: MorphFilterChipBar<String>(
              scrollable: false,
              expanded: true,
              selectedValue: 'today',
              onSelected: (_) {},
              options: const <MorphFilterChipOption<String>>[
                MorphFilterChipOption<String>(value: 'today', label: 'Today'),
                MorphFilterChipOption<String>(value: 'tmr', label: 'Tomorrow'),
                MorphFilterChipOption<String>(value: 'next', label: 'Next Day'),
              ],
            ),
          ),
        );

        final w1 = tester.getSize(find.byType(ClipRSuperellipse).at(0)).width;
        final w2 = tester.getSize(find.byType(ClipRSuperellipse).at(1)).width;
        final w3 = tester.getSize(find.byType(ClipRSuperellipse).at(2)).width;
        expect((w1 - w2).abs(), lessThan(0.5));
        expect((w2 - w3).abs(), lessThan(0.5));

        final node = tester.getSemantics(find.text('Today'));
        expect(node.flagsCollection.isSelected, Tristate.isTrue);
      } finally {
        semanticsHandle.dispose();
      }
    },
  );

  testWidgets(
    'supports removable chips, trailing widget, and RTL ordering',
    (tester) async {
      var deleted = 0;
      var tapped = 0;

      await tester.pumpWidget(
        _wrap(
          style: MorphUiStyle.cupertino,
          textDirection: TextDirection.rtl,
          child: MorphFilterChipBar<String>(
            selectedValue: 'tag',
            onSelected: (_) => tapped += 1,
            trailing: const Icon(Icons.calendar_today_outlined),
            options: <MorphFilterChipOption<String>>[
              MorphFilterChipOption<String>(
                value: 'tag',
                label: '#Travel',
                removable: true,
                onDeleted: () => deleted += 1,
              ),
              const MorphFilterChipOption<String>(
                value: 'all',
                label: 'All',
              ),
            ],
          ),
        ),
      );

      final firstRect = tester.getRect(find.text('#Travel'));
      final secondRect = tester.getRect(find.text('All'));
      final trailingRect =
          tester.getRect(find.byIcon(Icons.calendar_today_outlined));
      expect(firstRect.center.dx, greaterThan(secondRect.center.dx));
      expect(secondRect.center.dx, greaterThan(trailingRect.center.dx));

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(deleted, 1);
      expect(tapped, 0);

      await tester.tap(find.text('#Travel'));
      await tester.pump();
      expect(tapped, 1);
    },
  );
}
