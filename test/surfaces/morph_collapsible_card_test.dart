import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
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
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders dual styles across light & dark and toggles expansion & chevron rotation',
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
              child: MorphCollapsibleCard(
                title: 'Building A',
                summary: '4 rooms available',
                badge: const MorphPill(
                  label: '4',
                  size: MorphPillSize.compact,
                ),
                highlighted: true,
                expanded: expanded,
                onToggle: () => setState(() => expanded = !expanded),
                child: const Text('Room A101'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Room A101'), findsNothing);
        expect(
          tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
          0.0,
        );
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsWidgets);
        }

        await tester.tap(find.text('Building A'));
        await tester.pumpAndSettle();

        expect(find.text('Room A101'), findsOneWidget);
        expect(
          tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
          0.5,
        );
        final headerSemantics = tester.getSemantics(find.text('Building A'));
        expect(headerSemantics.flagsCollection.isExpanded, isNotNull);
      }
    }
    handle.dispose();
  });

  testWidgets('supports custom header, useSuperellipse: false, disableAnimations, and direct ListTile',
      (tester) async {
    var expanded = false;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _wrap(
          style: MorphUiStyle.cupertino,
          useSuperellipse: false,
          disableAnimations: true,
          textScaler: const TextScaler.linear(1.5),
          child: MorphCollapsibleCard(
            header: const Text('Custom Header'),
            expanded: expanded,
            onToggle: () => setState(() => expanded = !expanded),
            child: const ListTile(
              title: Text('Direct Room Row'),
              tileColor: Color(0x11007AFF),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);

    await tester.tap(find.text('Custom Header'));
    await tester.pump();
    expect(find.text('Direct Room Row'), findsOneWidget);
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0.5,
    );
    expect(tester.takeException(), isNull);
  });
}
