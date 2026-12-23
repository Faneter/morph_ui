import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _host({
  required MorphUiStyle style,
  required Future<void> Function(BuildContext context) onOpen,
}) {
  return MaterialApp(
    theme: MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: Brightness.light,
      morphTheme: MorphThemeData(
        style: style,
        enableHaptics: false,
      ),
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => onOpen(context),
            child: const Text('Launch'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('showMorphDatePicker', () {
    testWidgets(
      'Material delegates to DatePickerDialog with zero BackdropFilter',
      (tester) async {
        DateTime? picked;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.material,
            onOpen: (ctx) async {
              picked = await showMorphDatePicker(
                context: ctx,
                initialDate: DateTime(2026, 5, 10),
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
            },
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        expect(find.byType(DatePickerDialog), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, DateTime(2026, 5, 10));
      },
    );

    testWidgets(
      'Cupertino renders wheel picker, clamps Jan 31 -> Feb 28/29, and supports Cancel',
      (tester) async {
        DateTime? picked;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.cupertino,
            onOpen: (ctx) async {
              picked = await showMorphDatePicker(
                context: ctx,
                initialDate: DateTime(2025, 1, 31),
                firstDate: DateTime(2024, 1, 1),
                lastDate: DateTime(2026, 12, 31),
                title: 'Pick Date',
              );
            },
          ),
        );

        // Non-leap year: Jan 31, 2025 -> Feb clamps to Feb 28, 2025.
        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        expect(find.byType(ListWheelScrollView), findsNWidgets(3));
        expect(find.text('Pick Date'), findsOneWidget);

        await tester.drag(
          find.byKey(const ValueKey<String>('morph_date_picker_month_wheel')),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, DateTime(2025, 2, 28));

        // Leap year: Jan 31, 2024 -> Feb clamps to Feb 29, 2024.
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.cupertino,
            onOpen: (ctx) async {
              picked = await showMorphDatePicker(
                context: ctx,
                initialDate: DateTime(2024, 1, 31),
                firstDate: DateTime(2024, 1, 1),
                lastDate: DateTime(2026, 12, 31),
              );
            },
          ),
        );
        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        await tester.drag(
          find.byKey(const ValueKey<String>('morph_date_picker_month_wheel')),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, DateTime(2024, 2, 29));

        // Cancel returns null.
        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(picked, isNull);
      },
    );
  });

  group('showMorphTimePicker', () {
    testWidgets(
      'Material delegates to TimePickerDialog with zero BackdropFilter',
      (tester) async {
        TimeOfDay? picked;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.material,
            onOpen: (ctx) async {
              picked = await showMorphTimePicker(
                context: ctx,
                initialTime: const TimeOfDay(hour: 9, minute: 30),
              );
            },
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        expect(find.byType(TimePickerDialog), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, const TimeOfDay(hour: 9, minute: 30));
      },
    );

    testWidgets(
      'Cupertino 24-hour mode supports minuteInterval wheel scrolling',
      (tester) async {
        TimeOfDay? picked;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.cupertino,
            onOpen: (ctx) async {
              picked = await showMorphTimePicker(
                context: ctx,
                initialTime: const TimeOfDay(hour: 14, minute: 10),
                minuteInterval: 5,
                alwaysUse24HourFormat: true,
              );
            },
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('morph_time_picker_period_wheel')),
          findsNothing,
        );

        await tester.drag(
          find.byKey(const ValueKey<String>('morph_time_picker_hour_wheel')),
          const Offset(0, -40),
        );
        await tester.drag(
          find.byKey(const ValueKey<String>('morph_time_picker_minute_wheel')),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, const TimeOfDay(hour: 15, minute: 15));
      },
    );

    testWidgets(
      'Cupertino 12-hour mode toggles AM/PM cleanly',
      (tester) async {
        TimeOfDay? picked;
        await tester.pumpWidget(
          _host(
            style: MorphUiStyle.cupertino,
            onOpen: (ctx) async {
              picked = await showMorphTimePicker(
                context: ctx,
                initialTime: const TimeOfDay(hour: 8, minute: 0),
                alwaysUse24HourFormat: false,
              );
            },
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('morph_time_picker_period_wheel')),
          findsOneWidget,
        );

        await tester.drag(
          find.byKey(const ValueKey<String>('morph_time_picker_period_wheel')),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(picked, const TimeOfDay(hour: 20, minute: 0));
      },
    );
  });
}
