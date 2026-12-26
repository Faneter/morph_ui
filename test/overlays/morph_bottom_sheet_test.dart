import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
  TextDirection textDirection = TextDirection.ltr,
  double viewInsetsBottom = 0,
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
        size: const Size(420, 840),
        viewInsets: EdgeInsets.only(bottom: viewInsetsBottom),
        padding: const EdgeInsets.only(bottom: 34),
      ),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  testWidgets('renders Material and Cupertino sheets across light & dark modes',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    showMorphBottomSheet<void>(
                      context: context,
                      builder: (_) => const MorphSheetScaffold(
                        title: 'Sheet Title',
                        subtitle: 'Helpful subtitle',
                        body: Text('Body content'),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.text('Sheet Title'), findsOneWidget);
        expect(find.text('Body content'), findsOneWidget);
        if (style == MorphUiStyle.cupertino) {
          expect(find.byType(ClipRSuperellipse), findsWidgets);
          expect(find.byType(MorphActionOrb), findsOneWidget);
          expect(find.byType(BackdropFilter), findsOneWidget);
        } else {
          expect(find.byType(MorphActionOrb), findsNothing);
          expect(find.byType(BackdropFilter), findsNothing);
        }
        expect(tester.takeException(), isNull);

        Navigator.of(tester.element(find.text('Sheet Title'))).pop();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Cupertino respects useSuperellipse: false', (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphBottomSheet<void>(
                context: context,
                builder: (_) => const MorphSheetScaffold(
                  title: 'RRect Sheet',
                  body: Text('Content'),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsWidgets);
  });

  testWidgets('deduplicates drag handle inside showMorphBottomSheet and keeps standalone handle',
      (tester) async {
    // Standalone MorphSheetScaffold renders its own handle (1 DecoratedBox pill).
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphSheetScaffold(
          title: 'Standalone',
          body: Text('Inside'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final standaloneHandles = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == 36.0 && w.height == 4.5,
    );
    expect(standaloneHandles, findsOneWidget);

    // Inside showMorphBottomSheet(showDragHandle: true), only 1 handle renders.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (_) => const MorphSheetScaffold(
                  title: 'Hosted',
                  body: Text('Inside'),
                ),
              );
            },
            child: const Text('Open Hosted'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Hosted'));
    await tester.pumpAndSettle();
    expect(standaloneHandles, findsOneWidget);
  });

  testWidgets('Cupertino close button dismisses sheet while Material hides it by default',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphBottomSheet<void>(
                context: context,
                builder: (_) => const MorphSheetScaffold(
                  title: 'Dismissible',
                  body: Text('Body'),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Dismissible'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphBottomSheet<void>(
                context: context,
                builder: (_) => const MorphSheetScaffold(
                  title: 'Material Sheet',
                  body: Text('Body'),
                ),
              );
            },
            child: const Text('Open Material'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Material'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('avoids keyboard viewInsets.bottom without double padding and scrolls tall content',
      (tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      tester.view.resetPadding();
    });

    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            enableHaptics: false,
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showMorphBottomSheet<void>(
                  context: context,
                  maxHeightFactor: 0.75,
                  builder: (_) => MorphSheetScaffold(
                    title: 'Tall Form',
                    footer: MorphSheetActionBar(
                      primaryLabel: 'Save',
                      secondaryLabel: 'Cancel',
                      onPrimary: () {},
                      onSecondary: () {},
                    ),
                    body: Column(
                      children: <Widget>[
                        for (var i = 0; i < 30; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text('Row $i'),
                          ),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('Open Form'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final saveRect = tester.getRect(find.text('Save'));
    expect(saveRect.bottom, lessThanOrEqualTo(840 - 280));
  });

  testWidgets('MorphSheetActionBar handles loading/destructive/disabled states and RTL order',
      (tester) async {
    var primaryTaps = 0;
    var secondaryTaps = 0;

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textDirection: TextDirection.rtl,
        child: MorphSheetActionBar(
          primaryLabel: 'Delete',
          secondaryLabel: 'Cancel',
          primaryDestructive: true,
          onPrimary: () => primaryTaps++,
          onSecondary: () => secondaryTaps++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // In RTL, secondary ("Cancel") is on the right (start), primary ("Delete") on the left (end).
    final cancelCenter = tester.getCenter(find.text('Cancel'));
    final deleteCenter = tester.getCenter(find.text('Delete'));
    expect(cancelCenter.dx, greaterThan(deleteCenter.dx));

    await tester.tap(find.text('Delete'));
    await tester.tap(find.text('Cancel'));
    expect(primaryTaps, 1);
    expect(secondaryTaps, 1);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphSheetActionBar(
          primaryLabel: 'Saving',
          secondaryLabel: 'Cancel',
          primaryLoading: true,
          secondaryEnabled: false,
          onPrimary: () => primaryTaps++,
          onSecondary: () => secondaryTaps++,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Saving'));
    await tester.tap(find.text('Cancel'));
    expect(primaryTaps, 1);
    expect(secondaryTaps, 1);
  });

  testWidgets(
      'preserves hosted sheet subtree State across viewInsets.bottom 0 -> 300 -> 0 -> 260 -> 0',
      (tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding.zero;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      tester.view.resetPadding();
    });

    var initStateCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            enableHaptics: false,
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showMorphBottomSheet<void>(
                  context: context,
                  builder: (_) => MorphSheetScaffold(
                    title: 'Quick Record',
                    body: _StatefulModeProbe(
                      onInit: () => initStateCount += 1,
                    ),
                  ),
                );
              },
              child: const Text('Open Probe'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Probe'));
    await tester.pumpAndSettle();
    expect(initStateCount, 1);
    expect(find.text('mode: dsl'), findsOneWidget);

    await tester.tap(find.text('Switch Mode'));
    await tester.pump();
    expect(find.text('mode: visual'), findsOneWidget);

    for (final inset in <double>[300, 0, 260, 0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump();
      expect(initStateCount, 1);
      expect(find.text('mode: visual'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'preserves standalone MorphSheetScaffold subtree State across viewInsets.bottom 0 -> 300 -> 0 -> 260 -> 0',
      (tester) async {
    var initStateCount = 0;
    final insetNotifier = ValueNotifier<double>(0);
    addTearDown(insetNotifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            enableHaptics: false,
          ),
        ),
        home: ValueListenableBuilder<double>(
          valueListenable: insetNotifier,
          builder: (context, bottomInset, _) => MediaQuery(
            data: MediaQueryData(
              size: const Size(420, 840),
              viewInsets: EdgeInsets.only(bottom: bottomInset),
              padding: const EdgeInsets.only(bottom: 34),
            ),
            child: Scaffold(
              body: MorphSheetScaffold(
                title: 'Standalone Probe',
                body: _StatefulModeProbe(
                  onInit: () => initStateCount += 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(initStateCount, 1);
    expect(find.text('mode: dsl'), findsOneWidget);

    await tester.tap(find.text('Switch Mode'));
    await tester.pump();
    expect(find.text('mode: visual'), findsOneWidget);

    for (final inset in <double>[300, 0, 260, 0]) {
      insetNotifier.value = inset;
      await tester.pump();
      expect(initStateCount, 1);
      expect(find.text('mode: visual'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Cupertino showMorphBottomSheet supports direct ListTile and SwitchListTile without assertions',
      (tester) async {
    var enabled = false;
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphBottomSheet<void>(
                context: context,
                builder: (_) => StatefulBuilder(
                  builder: (sheetCtx, setSheetState) => MorphSheetScaffold(
                    title: 'Tile Sheet',
                    body: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const ListTile(
                          title: Text('Direct Row'),
                          tileColor: Color(0x11007AFF),
                        ),
                        SwitchListTile(
                          title: const Text('Enable alerts'),
                          value: enabled,
                          onChanged: (v) => setSheetState(() => enabled = v),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            child: const Text('Open Tiles'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Tiles'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Enable alerts'));
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'extends opaque sheet surface to viewport bottom behind keyboard insets for both styles',
      (tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      tester.view.resetPadding();
    });

    for (final style in MorphUiStyle.values) {
      await tester.pumpWidget(
        MaterialApp(
          themeAnimationDuration: Duration.zero,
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
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showMorphBottomSheet<void>(
                    context: context,
                    builder: (_) => MorphSheetScaffold(
                      title: 'Keyboard Sheet',
                      footer: MorphSheetActionBar(
                        primaryLabel: 'Save',
                        onPrimary: () {},
                      ),
                      body: const TextField(
                        decoration: InputDecoration(labelText: 'Amount'),
                      ),
                    ),
                  );
                },
                child: const Text('Open Keyboard Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Keyboard Sheet'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final saveRect = tester.getRect(find.text('Save'));
      expect(saveRect.bottom, lessThanOrEqualTo(840 - 280));

      final surfaceFinder = style == MorphUiStyle.cupertino
          ? find.byType(ClipRSuperellipse).first
          : find.ancestor(
              of: find.byType(MorphSheetScaffold),
              matching: find.byType(Material),
            ).first;
      final surfaceRect = tester.getRect(surfaceFinder);
      expect(surfaceRect.bottom, 840.0);

      Navigator.of(tester.element(find.text('Keyboard Sheet'))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
      'showMorphBottomSheet caps width at 560 on wide viewports unless overridden',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: Builder(
          builder: (context) => Column(
            children: <Widget>[
              ElevatedButton(
                onPressed: () {
                  showMorphBottomSheet<void>(
                    context: context,
                    builder: (_) => const SizedBox(
                      key: ValueKey<String>('default_wide_sheet'),
                      width: double.infinity,
                      height: 120,
                    ),
                  );
                },
                child: const Text('Default Wide'),
              ),
              ElevatedButton(
                onPressed: () {
                  showMorphBottomSheet<void>(
                    context: context,
                    maxWidth: double.infinity,
                    builder: (_) => const SizedBox(
                      key: ValueKey<String>('full_wide_sheet'),
                      width: double.infinity,
                      height: 120,
                    ),
                  );
                },
                child: const Text('Full Wide'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Default Wide'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('default_wide_sheet')))
          .width,
      560.0,
    );
    Navigator.of(
      tester.element(find.byKey(const ValueKey<String>('default_wide_sheet'))),
    ).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Full Wide'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('full_wide_sheet')))
          .width,
      900.0,
    );
  });

  testWidgets(
      'MorphSheetActionBar secondaryDestructive applies error styling in both styles',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      await tester.pumpWidget(
        _wrap(
          style: style,
          child: MorphSheetActionBar(
            secondaryLabel: 'Delete',
            secondaryDestructive: true,
            onSecondary: () {},
            primaryLabel: 'Edit',
            onPrimary: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final theme = Theme.of(tester.element(find.byType(MorphSheetActionBar)));
      final errorColor = theme.colorScheme.error;
      if (style == MorphUiStyle.material) {
        final btn = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
        expect(btn.style?.foregroundColor?.resolve(<WidgetState>{}), errorColor);
      } else {
        final text = tester.widget<Text>(find.text('Delete'));
        expect(text.style?.color, errorColor);
      }
      expect(tester.takeException(), isNull);
    }
  });
}

class _StatefulModeProbe extends StatefulWidget {
  const _StatefulModeProbe({required this.onInit});

  final VoidCallback onInit;

  @override
  State<_StatefulModeProbe> createState() => _StatefulModeProbeState();
}

class _StatefulModeProbeState extends State<_StatefulModeProbe> {
  String _mode = 'dsl';

  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('mode: $_mode'),
        TextButton(
          onPressed: () => setState(() => _mode = 'visual'),
          child: const Text('Switch Mode'),
        ),
      ],
    );
  }
}
