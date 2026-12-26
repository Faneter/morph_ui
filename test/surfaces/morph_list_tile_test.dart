import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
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
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: Center(
            child: SizedBox(width: 320, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders Material InkWell vs Cupertino highlight across light & dark',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        var taps = 0;
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: MorphListTile(
              icon: Icons.cloud_outlined,
              title: 'Cloud Backup',
              subtitle: 'Last synced 2m ago',
              showChevron: true,
              onTap: () => taps++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
        if (style == MorphUiStyle.material) {
          expect(find.byType(InkWell), findsOneWidget);
        } else {
          expect(find.byType(InkWell), findsNothing);
        }
        await tester.tap(find.text('Cloud Backup'));
        await tester.pumpAndSettle();
        expect(taps, 1);
      }
    }
  });

  testWidgets('supports destructive, selected, and disabled states', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphListTile(
              title: 'Selected Item',
              selected: true,
              onTap: () => taps++,
            ),
            MorphListTile(
              title: 'Delete All',
              destructive: true,
              icon: Icons.delete_outline,
              onTap: () => taps++,
            ),
            MorphListTile(
              title: 'Disabled Item',
              enabled: false,
              onTap: () => taps++,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disabled Item'));
    expect(taps, 0);
    await tester.tap(find.text('Delete All'));
    expect(taps, 1);
  });

  testWidgets('MorphListTile.switchTile toggles on row tap and switch tap with Semantics',
      (tester) async {
    final handle = tester.ensureSemantics();
    var value = false;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _wrap(
          style: MorphUiStyle.cupertino,
          child: MorphListTile.switchTile(
            icon: Icons.notifications_outlined,
            title: 'Reminders',
            subtitle: 'Notify 15 minutes before',
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(value, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(value, isFalse);

    expect(tester.getSemantics(find.byType(MorphListTile)).flagsCollection.isToggled,
        isNotNull);
    handle.dispose();
  });

  testWidgets('handles RTL mirroring and large textScaler without overflow',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.rtl,
        textScaler: const TextScaler.linear(1.6),
        child: MorphListTile(
          icon: Icons.language,
          title: 'Very long localized title that wraps smoothly',
          subtitle: 'Secondary explanation supporting larger accessibility text sizes',
          showChevron: true,
          onTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final iconCenter = tester.getCenter(find.byIcon(Icons.language));
    final chevronCenter = tester.getCenter(find.byIcon(Icons.chevron_right_rounded));
    expect(iconCenter.dx, greaterThan(chevronCenter.dx));
  });

  testWidgets('Material selected tile uses Ink so ripples draw above tint',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphListTile(
          title: 'Active Row',
          selected: true,
          onTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(MorphListTile),
        matching: find.byType(Ink),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'MorphListTile.switchTile supports titleWidget and subtitleWidget with toggled semantics',
      (tester) async {
    final handle = tester.ensureSemantics();
    var value = false;
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: StatefulBuilder(
          builder: (context, setState) => MorphListTile.switchTile(
            titleWidget: const Text('Dynamic Color'),
            subtitleWidget: const Text('Derived from wallpaper'),
            value: value,
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dynamic Color'), findsOneWidget);
    expect(find.text('Derived from wallpaper'), findsOneWidget);

    await tester.tap(find.text('Dynamic Color'));
    await tester.pumpAndSettle();
    expect(value, isTrue);

    expect(
      tester.getSemantics(find.byType(MorphListTile)).flagsCollection.isToggled,
      isNotNull,
    );
    handle.dispose();
  });
}
