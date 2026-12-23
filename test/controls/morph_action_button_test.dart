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
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders all prominences across Material/Cupertino and light/dark',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MorphActionButton(
                  icon: Icons.add,
                  tooltip: 'Primary Orb',
                  prominence: MorphActionButtonProminence.primary,
                  onPressed: () {},
                ),
                MorphActionButton(
                  icon: Icons.sync,
                  tooltip: 'Tonal Orb',
                  prominence: MorphActionButtonProminence.tonal,
                  onPressed: () {},
                ),
                MorphActionButton(
                  icon: Icons.more_horiz,
                  tooltip: 'Subtle Orb',
                  prominence: MorphActionButtonProminence.subtle,
                  onPressed: () {},
                ),
                MorphActionButton(
                  icon: Icons.check,
                  label: 'Save',
                  prominence: MorphActionButtonProminence.primary,
                  onPressed: () {},
                ),
                MorphActionButton(
                  label: 'Cancel',
                  prominence: MorphActionButtonProminence.subtle,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (style == MorphUiStyle.material) {
          expect(find.byType(BackdropFilter), findsNothing);
        } else {
          expect(find.byType(BackdropFilter), findsWidgets);
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('delegates icon-only primary/tonal circle to MorphActionOrb',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.add,
              tooltip: 'Add',
              prominence: MorphActionButtonProminence.primary,
              onPressed: () {},
            ),
            MorphActionButton(
              icon: Icons.tune,
              tooltip: 'Filter',
              prominence: MorphActionButtonProminence.tonal,
              onPressed: () {},
            ),
            MorphActionButton(
              icon: Icons.close,
              tooltip: 'Close',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphActionOrb), findsNWidgets(2));
  });

  testWidgets('respects small, medium, large size presets and capsule expand',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.add,
              size: MorphActionButtonSize.small,
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () {},
            ),
            MorphActionButton(
              icon: Icons.add,
              size: MorphActionButtonSize.medium,
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () {},
            ),
            MorphActionButton(
              icon: Icons.add,
              size: MorphActionButtonSize.large,
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () {},
            ),
            SizedBox(
              width: 240,
              child: MorphActionButton(
                label: 'Confirm',
                expand: true,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final buttons = find.byType(MorphActionButton);
    expect(tester.getSize(buttons.at(0)), const Size(36, 36));
    expect(tester.getSize(buttons.at(1)), const Size(44, 44));
    expect(tester.getSize(buttons.at(2)), const Size(56, 56));
    expect(tester.getSize(buttons.at(3)).width, 240);
    expect(tester.getSize(buttons.at(3)).height, 42);
  });

  testWidgets('tap invokes callback while loading/disabled/null block taps',
      (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphActionButton(
          icon: Icons.send,
          label: 'Send',
          tooltip: 'Send message',
          prominence: MorphActionButtonProminence.primary,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text('Send')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.92,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);

    // Loading state shows spinner and blocks taps.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphActionButton(
          icon: Icons.send,
          label: 'Send',
          loading: true,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(taps, 1);

    // Disabled state blocks taps.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphActionButton(
          icon: Icons.send,
          label: 'Send',
          enabled: false,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    expect(taps, 1);

    // Null onPressed blocks taps.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const MorphActionButton(
          icon: Icons.send,
          label: 'Send',
          onPressed: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    expect(taps, 1);
  });

  testWidgets('exposes Semantics label and Tooltip', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphActionButton(
          icon: Icons.save,
          label: 'Save',
          tooltip: 'Save changes',
          onPressed: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Save changes'), findsOneWidget);
    expect(find.bySemanticsLabel('Save changes'), findsOneWidget);
    handle.dispose();
  });
}
