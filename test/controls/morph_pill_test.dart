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
  testWidgets('renders all MorphPillTone values across styles and brightnesses',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final tone in MorphPillTone.values)
                  MorphPill(
                    label: tone.name,
                    tone: tone,
                    showDot: true,
                  ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('switches ClipRSuperellipse/ClipRRect and glass mode in Cupertino',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: true,
        child: const MorphPill(label: 'Super'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: const MorphPill(label: 'RRect'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphPill(label: 'Glass', useGlass: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphGlassSurface), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const MorphPill(label: 'Solid', useGlass: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphGlassSurface), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('supports leading/icon/trailing, tabularFigures, and maxWidth ellipsis',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphPill(
              label: 'Custom Leading',
              leading: Icon(Icons.star, size: 12),
              trailing: Icon(Icons.chevron_right, size: 12),
            ),
            MorphPill(
              label: '12:30',
              icon: Icons.schedule,
              tabularFigures: true,
              size: MorphPillSize.compact,
            ),
            MorphPill(
              label: 'A very long status message that must truncate cleanly',
              maxWidth: 120,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    final timeText = tester.widget<Text>(find.text('12:30'));
    expect(timeText.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('interactive MorphPill uses InkWell/MorphPressableScale and Semantics',
      (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphPill(
          label: 'Filter',
          tooltip: 'Open filters',
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InkWell), findsOneWidget);
    expect(find.byTooltip('Open filters'), findsOneWidget);
    await tester.tap(find.text('Filter'));
    expect(taps, 1);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphPill(
          label: 'Synced',
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MorphPressableScale), findsOneWidget);
    await tester.tap(find.text('Synced'));
    await tester.pumpAndSettle();
    expect(taps, 2);

    final node = tester.getSemantics(find.text('Synced'));
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });

  testWidgets('MorphStatusPill renders dot, icon override, loading spinner, and tap',
      (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphStatusPill(
              label: 'Live',
              tone: MorphPillTone.success,
              onTap: () => taps++,
            ),
            const MorphStatusPill(
              label: 'Synced',
              tone: MorphPillTone.primary,
              icon: Icons.cloud_done_outlined,
            ),
            const MorphStatusPill(
              label: 'Syncing',
              tone: MorphPillTone.warning,
              loading: true,
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Live'));
    await tester.pump();
    expect(taps, 1);
  });
}
