import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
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
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('MorphSectionHeader renders dual styles, subtitle, trailing, and header Semantics',
      (tester) async {
    final handle = tester.ensureSemantics();
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: const MorphSectionHeader(
              title: 'Appearance',
              subtitle: 'Theme and colors',
              icon: Icons.palette_outlined,
              trailing: Text('Edit'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Theme and colors'), findsOneWidget);
        expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        final node = tester.getSemantics(find.text('Appearance'));
        expect(node.flagsCollection.isHeader, isTrue);
      }
    }
    handle.dispose();
  });

  testWidgets('MorphGroupedSection renders N-1 dividers strictly between items and supports showDividers: false',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: const MorphGroupedSection(
              headerTitle: 'General',
              headerIcon: Icons.settings_outlined,
              footerText: 'Changes apply immediately.',
              children: <Widget>[
                Text('Row 1'),
                Text('Row 2'),
                Text('Row 3'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('General'), findsOneWidget);
        expect(find.text('Changes apply immediately.'), findsOneWidget);
        expect(find.byType(Divider), findsNWidgets(2));
        expect(find.byType(BackdropFilter), findsNothing);
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsOneWidget);
        }
      }
    }

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: const MorphGroupedSection(
          showDividers: false,
          children: <Widget>[
            Text('A'),
            Text('B'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Divider), findsNothing);
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);
  });

  testWidgets('Cupertino MorphGroupedSection hosts direct ListTile and SwitchListTile without assertions',
      (tester) async {
    var enabled = false;
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: StatefulBuilder(
          builder: (context, setState) => MorphGroupedSection(
            children: <Widget>[
              const ListTile(
                title: Text('Account'),
                tileColor: Color(0x11007AFF),
              ),
              SwitchListTile(
                title: const Text('Cloud Sync'),
                value: enabled,
                onChanged: (v) => setState(() => enabled = v),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cloud Sync'));
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dividerIndentPreset supports leadingIcon, none, and explicit override',
      (tester) async {
    // Cupertino leadingIcon -> 50.0
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphGroupedSection(
          dividerIndentPreset: MorphGroupedDividerIndent.leadingIcon,
          children: <Widget>[Text('A'), Text('B')],
        ),
      ),
    );
    expect(tester.widget<Divider>(find.byType(Divider)).indent, 50.0);

    // Material leadingIcon -> 0.0
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const MorphGroupedSection(
          dividerIndentPreset: MorphGroupedDividerIndent.leadingIcon,
          children: <Widget>[Text('A'), Text('B')],
        ),
      ),
    );
    expect(tester.widget<Divider>(find.byType(Divider)).indent, 0.0);

    // Cupertino none -> 0.0
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphGroupedSection(
          dividerIndentPreset: MorphGroupedDividerIndent.none,
          children: <Widget>[Text('A'), Text('B')],
        ),
      ),
    );
    expect(tester.widget<Divider>(find.byType(Divider)).indent, 0.0);

    // Explicit dividerIndent overrides preset
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphGroupedSection(
          dividerIndentPreset: MorphGroupedDividerIndent.leadingIcon,
          dividerIndent: 28.0,
          children: <Widget>[Text('A'), Text('B')],
        ),
      ),
    );
    expect(tester.widget<Divider>(find.byType(Divider)).indent, 28.0);
  });
}
