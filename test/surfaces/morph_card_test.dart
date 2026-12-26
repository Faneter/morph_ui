import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
  TextDirection textDirection = TextDirection.ltr,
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
  testWidgets(
      'MorphCard renders zero BackdropFilter in both styles and light/dark themes',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: const MorphCard(
              highlighted: true,
              child: Text('Summary Card'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Summary Card'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsOneWidget);
        } else {
          expect(find.byType(ClipRSuperellipse), findsNothing);
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Cupertino MorphCard respects useSuperellipse false',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: const MorphCard(child: Text('Rounded Card')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);
  });

  testWidgets('MorphCard handles onTap, onLongPress, enabled false, and Semantics',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      var taps = 0;
      var longPresses = 0;
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          style: style,
          child: MorphCard(
            semanticLabel: 'Budget Summary',
            onTap: () => taps += 1,
            onLongPress: () => longPresses += 1,
            child: const Text('Tap Me'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Me'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Tap Me'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longPresses, 1);

      final semantics = tester.getSemantics(find.byType(MorphCard));
      expect(semantics.label, contains('Budget Summary'));
      expect(semantics.flagsCollection.isButton, isTrue);

      await tester.pumpWidget(
        _wrap(
          style: style,
          child: MorphCard(
            enabled: false,
            onTap: () => taps += 1,
            onLongPress: () => longPresses += 1,
            child: const Text('Disabled Card'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Disabled Card'));
      await tester.longPress(find.text('Disabled Card'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longPresses, 1);
      handle.dispose();
    }
  });

  testWidgets(
      'Cupertino MorphCard hosts nested ListTile without Material assertions',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.rtl,
        child: MorphCard(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ListTile(
            title: const Text('Nested Tile'),
            onTap: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Nested Tile'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
