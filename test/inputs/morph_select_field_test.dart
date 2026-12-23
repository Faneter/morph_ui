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
  const sampleOptions = <MorphOptionItem<String>>[
    MorphOptionItem<String>(value: 'all', label: 'All Buildings'),
    MorphOptionItem<String>(value: 'sci', label: 'Science Hall'),
    MorphOptionItem<String>(value: 'lib', label: 'Main Library'),
  ];

  for (final brightness in Brightness.values) {
    testWidgets(
      'Material renders with zero BackdropFilter and opens option sheet ($brightness)',
      (tester) async {
        String? selected = 'all';
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              style: MorphUiStyle.material,
              brightness: brightness,
              child: MorphSelectField<String>(
                label: 'Building',
                options: sampleOptions,
                selectedValue: selected,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Building'), findsOneWidget);
        expect(find.text('All Buildings'), findsOneWidget);

        await tester.tap(find.byType(MorphSelectField<String>));
        await tester.pumpAndSettle();

        expect(find.text('Science Hall'), findsOneWidget);
        await tester.tap(find.text('Science Hall'));
        await tester.pumpAndSettle();

        expect(selected, 'sci');
        expect(find.text('Science Hall'), findsOneWidget);
      },
    );

    testWidgets(
      'Cupertino renders ClipRSuperellipse with zero BackdropFilter ($brightness)',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            style: MorphUiStyle.cupertino,
            brightness: brightness,
            child: const MorphSelectField<String>(
              placeholder: 'Choose building',
              options: sampleOptions,
              active: true,
              icon: Icons.apartment_rounded,
            ),
          ),
        );

        expect(find.byType(ClipRSuperellipse), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Choose building'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'supports custom onTap, dense height, disabled state, tooltip semantics, and ellipsis',
    (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        _wrap(
          style: MorphUiStyle.material,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              MorphSelectField<String>(
                displayText:
                    'Extremely Long Selected Campus Building Name Requiring Ellipsis',
                dense: true,
                active: true,
                tooltip: 'Select building filter',
                onTap: () => taps += 1,
              ),
              const SizedBox(height: 12),
              MorphSelectField<String>(
                displayText: 'Disabled choice',
                enabled: false,
                onTap: () => taps += 1,
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Select building filter'), findsOneWidget);
      expect(find.bySemanticsLabel('Select building filter'), findsOneWidget);

      final denseSize = tester.getSize(
        find.byType(MorphSelectField<String>).first,
      );
      expect(denseSize.height, 40.0);

      final text = tester.widget<Text>(
        find.text(
          'Extremely Long Selected Campus Building Name Requiring Ellipsis',
        ),
      );
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.maxLines, 1);

      await tester.tap(find.byType(MorphSelectField<String>).first);
      await tester.tap(find.byType(MorphSelectField<String>).last);
      expect(taps, 1);
    },
  );

  testWidgets('mirrors leading icon and trailing chevron in RTL', (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.rtl,
        child: const MorphSelectField<String>(
          icon: Icons.filter_list_rounded,
          displayText: 'Filter',
        ),
      ),
    );

    final iconRect = tester.getRect(find.byIcon(Icons.filter_list_rounded));
    final chevronRect =
        tester.getRect(find.byIcon(Icons.keyboard_arrow_down_rounded));
    expect(iconRect.center.dx, greaterThan(chevronRect.center.dx));
  });
}
