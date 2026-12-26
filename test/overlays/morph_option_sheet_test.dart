import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    themeAnimationDuration: Duration.zero,
    theme: MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: brightness,
      morphTheme: MorphThemeData(
        style: style,
        enableHaptics: false,
      ),
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders grouped sections across Material/Cupertino and light/dark and returns selection',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        String? picked;
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  picked = await showMorphOptionSheet<String>(
                    context: context,
                    title: 'Select Pool',
                    headerNote: 'Choose a target category',
                    header: const Text('Custom Header'),
                    selectedValue: 'a',
                    options: const <MorphOptionItem<String>>[
                      MorphOptionItem<String>(
                        value: 'a',
                        label: 'Daily Budget',
                        subtitle: 'Groceries & dining',
                        icon: Icons.savings_outlined,
                        section: 'Monthly',
                      ),
                      MorphOptionItem<String>(
                        value: 'b',
                        label: 'Travel Fund',
                        icon: Icons.flight_outlined,
                        section: 'Projects',
                      ),
                    ],
                  );
                },
                child: const Text('Pick'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Pick'));
        await tester.pumpAndSettle();

        expect(find.text('Select Pool'), findsOneWidget);
        expect(find.text('Choose a target category'), findsOneWidget);
        expect(find.text('Custom Header'), findsOneWidget);
        expect(find.text('Monthly'), findsOneWidget);
        expect(find.text('Projects'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsWidgets);
          expect(find.byType(BackdropFilter), findsOneWidget);
        } else {
          expect(find.byType(BackdropFilter), findsNothing);
        }

        await tester.tap(find.text('Travel Fund'));
        await tester.pumpAndSettle();
        expect(picked, 'b');
      }
    }
  });

  testWidgets('ignores disabled options, renders destructive tone, and exposes selected Semantics',
      (tester) async {
    final handle = tester.ensureSemantics();
    String? picked = 'initial';

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              picked = await showMorphOptionSheet<String>(
                context: context,
                title: 'Actions',
                selectedValue: 'edit',
                options: const <MorphOptionItem<String>>[
                  MorphOptionItem<String>(value: 'edit', label: 'Edit'),
                  MorphOptionItem<String>(
                    value: 'locked',
                    label: 'Locked',
                    enabled: false,
                  ),
                  MorphOptionItem<String>(
                    value: 'delete',
                    label: 'Delete',
                    destructive: true,
                  ),
                ],
              );
            },
            child: const Text('Open Actions'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Actions'));
    await tester.pumpAndSettle();

    final editNode = tester.getSemantics(find.text('Edit'));
    expect(editNode.flagsCollection.isSelected, Tristate.isTrue);

    await tester.tap(find.text('Locked'));
    await tester.pumpAndSettle();
    expect(find.text('Actions'), findsOneWidget);
    expect(picked, 'initial');

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(picked, 'delete');
    handle.dispose();
  });

  testWidgets('renders empty state fallback and scrolls 30+ items cleanly',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: Builder(
          builder: (context) => Column(
            children: <Widget>[
              ElevatedButton(
                onPressed: () {
                  showMorphOptionSheet<String>(
                    context: context,
                    title: 'Empty Sheet',
                    options: const <MorphOptionItem<String>>[],
                    emptyState: const Text('Nothing here'),
                  );
                },
                child: const Text('Open Empty'),
              ),
              ElevatedButton(
                onPressed: () {
                  showMorphOptionSheet<int>(
                    context: context,
                    title: 'Many Items',
                    options: <MorphOptionItem<int>>[
                      for (var i = 0; i < 35; i++)
                        MorphOptionItem<int>(value: i, label: 'Option $i'),
                    ],
                  );
                },
                child: const Text('Open Many'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Empty'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here'), findsOneWidget);
    Navigator.of(tester.element(find.text('Nothing here'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Many'));
    await tester.pumpAndSettle();
    expect(find.text('Option 0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Option 34'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Option 34'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('showHeaderWhenEmpty preserves or hides header when options are empty',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => Column(
            children: <Widget>[
              ElevatedButton(
                onPressed: () {
                  showMorphOptionSheet<String>(
                    context: context,
                    title: 'Empty With Header',
                    header: const Text('Week 1 Info'),
                    options: const <MorphOptionItem<String>>[],
                    emptyState: const Text('No terms yet'),
                  );
                },
                child: const Text('Keep Header'),
              ),
              ElevatedButton(
                onPressed: () {
                  showMorphOptionSheet<String>(
                    context: context,
                    title: 'Empty Without Header',
                    header: const Text('Hidden Header'),
                    showHeaderWhenEmpty: false,
                    options: const <MorphOptionItem<String>>[],
                    emptyState: const Text('No terms here'),
                  );
                },
                child: const Text('Hide Header'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Keep Header'));
    await tester.pumpAndSettle();
    expect(find.text('Week 1 Info'), findsOneWidget);
    expect(find.text('No terms yet'), findsOneWidget);
    Navigator.of(tester.element(find.text('No terms yet'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hide Header'));
    await tester.pumpAndSettle();
    expect(find.text('Hidden Header'), findsNothing);
    expect(find.text('No terms here'), findsOneWidget);
  });
}
