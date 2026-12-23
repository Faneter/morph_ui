import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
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
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

enum _ViewMode { day, week, month }

const _options = <MorphSegmentOption<_ViewMode>>[
  MorphSegmentOption<_ViewMode>(
    value: _ViewMode.day,
    label: 'Day',
    icon: Icons.view_day_outlined,
    tooltip: 'Daily view',
  ),
  MorphSegmentOption<_ViewMode>(
    value: _ViewMode.week,
    label: 'Week',
    icon: Icons.view_week_outlined,
    tooltip: 'Weekly view',
  ),
  MorphSegmentOption<_ViewMode>(
    value: _ViewMode.month,
    label: 'Month',
    icon: Icons.calendar_month_outlined,
    tooltip: 'Monthly view',
  ),
];

void main() {
  testWidgets('renders Material and Cupertino in light & dark with zero blur in Material',
      (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        _wrap(
          style: MorphUiStyle.material,
          brightness: brightness,
          child: MorphSegmentedControl<_ViewMode>(
            options: _options,
            selectedValue: _ViewMode.day,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(InkWell), findsNWidgets(3));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          style: MorphUiStyle.cupertino,
          brightness: brightness,
          child: MorphSegmentedControl<_ViewMode>(
            options: _options,
            selectedValue: _ViewMode.day,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.byType(ClipRSuperellipse), findsWidgets);
    }
  });

  testWidgets('switches between ClipRSuperellipse and ClipRRect in Cupertino',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: true,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.week,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsWidgets);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.week,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsWidgets);
  });

  testWidgets('useGlassTrack renders MorphGlassSurface + BackdropFilter only in Cupertino',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.day,
          useGlassTrack: true,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphGlassSurface), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.day,
          useGlassTrack: true,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphGlassSurface), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('showSelectedIcon controls Material checkmark only', (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.week,
          showSelectedIcon: false,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.byIcon(Icons.view_week_outlined), findsOneWidget);
  });

  testWidgets('tap switches selection and respects disabled segment & control',
      (tester) async {
    final changes = <_ViewMode>[];
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphSegmentedControl<_ViewMode>(
          options: const <MorphSegmentOption<_ViewMode>>[
            MorphSegmentOption<_ViewMode>(value: _ViewMode.day, label: 'Day'),
            MorphSegmentOption<_ViewMode>(
              value: _ViewMode.week,
              label: 'Week',
              enabled: false,
            ),
            MorphSegmentOption<_ViewMode>(
              value: _ViewMode.month,
              label: 'Month',
            ),
          ],
          selectedValue: _ViewMode.day,
          onChanged: changes.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tapping already selected does nothing.
    await tester.tap(find.text('Day'));
    expect(changes, isEmpty);

    // Tapping disabled segment does nothing.
    await tester.tap(find.text('Week'));
    expect(changes, isEmpty);

    // Tapping enabled different segment invokes onChanged.
    await tester.tap(find.text('Month'));
    expect(changes, <_ViewMode>[_ViewMode.month]);

    // Passing onChanged: null disables all taps and drag layer.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.day,
          onChanged: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphSlidingGestureLayer), findsNothing);
    await tester.tap(find.text('Month'));
    expect(changes, <_ViewMode>[_ViewMode.month]);
  });

  testWidgets('horizontal drag commits target and edge overscroll snaps back',
      (tester) async {
    var selected = _ViewMode.day;
    final changes = <_ViewMode>[];

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            child: SizedBox(
              width: 300,
              child: MorphSegmentedControl<_ViewMode>(
                options: _options,
                selectedValue: selected,
                onChanged: (value) {
                  changes.add(value);
                  setState(() => selected = value);
                },
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byType(MorphSegmentedControl<_ViewMode>));
    final start = Offset(rect.left + rect.width * 0.16, rect.center.dy);
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 24));
    await gesture.moveBy(Offset(rect.width * 0.68, 0));
    await tester.pump(const Duration(milliseconds: 24));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(selected, _ViewMode.month);
    expect(changes, <_ViewMode>[_ViewMode.month]);

    // Overscroll past end snaps back to last segment cleanly.
    final endStart = Offset(rect.left + rect.width * 0.84, rect.center.dy);
    final overGesture = await tester.startGesture(endStart);
    await overGesture.moveBy(const Offset(180, 0));
    await tester.pump(const Duration(milliseconds: 24));
    await overGesture.up();
    await tester.pumpAndSettle();
    expect(selected, _ViewMode.month);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PointerCancelEvent mid-drag does not commit selection',
      (tester) async {
    final changes = <_ViewMode>[];

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: SizedBox(
          width: 300,
          child: MorphSegmentedControl<_ViewMode>(
            options: _options,
            selectedValue: _ViewMode.day,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byType(MorphSegmentedControl<_ViewMode>));
    final gesture = await tester.startGesture(
      Offset(rect.left + rect.width * 0.16, rect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.moveBy(Offset(rect.width * 0.70, 0));
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.cancel();
    await tester.pumpAndSettle();

    expect(changes, isEmpty);
  });

  testWidgets('enableDrag: false removes gesture layer while tap works',
      (tester) async {
    final changes = <_ViewMode>[];
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.day,
          enableDrag: false,
          onChanged: changes.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphSlidingGestureLayer), findsNothing);
    await tester.tap(find.text('Week'));
    expect(changes, <_ViewMode>[_ViewMode.week]);
  });

  testWidgets('RTL mirrors horizontal drag direction', (tester) async {
    var selected = _ViewMode.day;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: 300,
              child: MorphSegmentedControl<_ViewMode>(
                options: _options,
                selectedValue: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byType(MorphSegmentedControl<_ViewMode>));
    // In RTL, logical index 0 ("Day") sits on the right side.
    final start = Offset(rect.right - rect.width * 0.16, rect.center.dy);
    final gesture = await tester.startGesture(start, kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.moveBy(Offset(-rect.width * 0.68, 0));
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(selected, _ViewMode.month);
  });

  testWidgets('disableAnimations immediately snaps on selection change',
      (tester) async {
    var selected = _ViewMode.day;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return _wrap(
            style: MorphUiStyle.cupertino,
            disableAnimations: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MorphSegmentedControl<_ViewMode>(
                  options: _options,
                  selectedValue: selected,
                  onChanged: (v) => setState(() => selected = v),
                ),
                TextButton(
                  onPressed: () => setState(() => selected = _ViewMode.month),
                  child: const Text('Jump'),
                ),
              ],
            ),
          );
        },
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Jump'));
    await tester.pump();
    expect(selected, _ViewMode.month);

    final thumbBox = tester.widget<PositionedDirectional>(
      find.byType(PositionedDirectional).first,
    );
    expect(thumbBox.start, greaterThan(150));
  });

  testWidgets('handles narrow long-label truncation and unbounded expand: false',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: SizedBox(
          width: 220,
          child: MorphSegmentedControl<int>(
            options: const <MorphSegmentOption<int>>[
              MorphSegmentOption<int>(value: 0, label: 'Very Long Segment One'),
              MorphSegmentOption<int>(value: 1, label: 'Very Long Segment Two'),
              MorphSegmentOption<int>(value: 2, label: 'Very Long Three'),
            ],
            selectedValue: 0,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              MorphSegmentedControl<_ViewMode>(
                options: _options,
                selectedValue: _ViewMode.day,
                expand: false,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes selected Semantics and Tooltip', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphSegmentedControl<_ViewMode>(
          options: _options,
          selectedValue: _ViewMode.week,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Daily view'), findsOneWidget);
    final weekNode = tester.getSemantics(find.text('Week'));
    expect(weekNode.flagsCollection.isSelected, Tristate.isTrue);
    final dayNode = tester.getSemantics(find.text('Day'));
    expect(dayNode.flagsCollection.isSelected, Tristate.isFalse);
    handle.dispose();
  });
}
