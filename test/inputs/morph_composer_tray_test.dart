import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

void main() {
  Widget wrap({
    required Widget child,
    MorphUiStyle style = MorphUiStyle.material,
    Brightness brightness = Brightness.light,
    bool disableAnimations = false,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return MaterialApp(
      theme: MorphThemePresets.buildTheme(
        seedColor: const Color(0xFF007AFF),
        brightness: brightness,
        morphTheme: MorphThemeData(
          style: style,
          enableHaptics: false,
        ),
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 800),
          disableAnimations: disableAnimations,
        ),
        child: Directionality(
          textDirection: textDirection,
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders Material 3 tonal tray with zero BackdropFilter',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.material,
        child: const MorphComposerTray(
          footer: Text('Toolbar'),
          child: Text('Preview content'),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Preview content'), findsOneWidget);
    expect(find.text('Toolbar'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('defaults to opaque card in Cupertino and supports opt-in glass',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphComposerTray(
          child: Text('Default solid tray'),
        ),
      ),
    );

    expect(
      tester.widget<MorphComposerTray>(find.byType(MorphComposerTray)).useGlass,
      isFalse,
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Default solid tray'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            glassEffect: MorphGlassEffect.shader,
            enableHaptics: false,
          ),
        ),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MorphComposerTray(
              useGlass: true,
              child: Text('Opt-in blur tray'),
            ),
          ),
        ),
      ),
    );

    final blurSurface =
        tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface));
    expect(blurSurface.glassEffect, MorphGlassEffect.blur);
    expect(blurSurface.blurSigma, 14.0);
    expect(blurSurface.cupertinoGradientColors?.first.a, lessThanOrEqualTo(0.65));
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(
            style: MorphUiStyle.cupertino,
            glassEffect: MorphGlassEffect.shader,
            enableHaptics: false,
          ),
        ),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MorphComposerTray(
              useGlass: true,
              glassEffect: MorphGlassEffect.shader,
              child: Text('Explicit shader tray'),
            ),
          ),
        ),
      ),
    );

    final shaderSurface =
        tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface));
    expect(shaderSurface.glassEffect, MorphGlassEffect.shader);
  });

  testWidgets('supports child-only, footer-only, and pinned footer with divider',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        child: const MorphComposerTray(
          footer: Text('Only footer'),
        ),
      ),
    );
    expect(find.text('Only footer'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    await tester.pumpWidget(
      wrap(
        child: const MorphComposerTray(
          child: Text('Only child'),
        ),
      ),
    );
    expect(find.text('Only child'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    await tester.pumpWidget(
      wrap(
        child: const MorphComposerTray(
          showFooterDivider: false,
          footer: Text('Footer'),
          child: Text('Body'),
        ),
      ),
    );
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    await tester.pumpWidget(wrap(child: const MorphComposerTray()));
    expect(find.byType(Divider), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
  });

  testWidgets(
      'bounds tall content with maxHeight and active viewInsets without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(style: MorphUiStyle.material),
        ),
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MorphComposerTray(
              maxHeightFactor: 0.45,
              footer: const SizedBox(height: 44, child: Center(child: Text('Ops'))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var i = 0; i < 20; i++)
                    SizedBox(height: 40, child: Text('Preview $i')),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final traySize = tester.getSize(find.byType(MorphComposerTray));
    // Available height = 800 - 300 = 500; 45% = 225.
    expect(traySize.height, lessThanOrEqualTo(226.0));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets(
      'tapRegionGroupId and preventFocusSteal preserve focus on sibling composer',
      (tester) async {
    const groupId = 'shared_composer';
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var outsideTaps = 0;
    var chipTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              MorphComposerTray(
                tapRegionGroupId: groupId,
                preventFocusSteal: true,
                footer: TextButton(
                  key: const ValueKey<String>('op_plus'),
                  onPressed: () => chipTaps += 1,
                  child: const Text('+'),
                ),
              ),
              const SizedBox(height: 8),
              MorphFloatingComposer(
                focusNode: focusNode,
                tapRegionGroupId: groupId,
                onTapOutside: (_) => outsideTaps += 1,
                hintText: 'Formula',
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.tap(find.byKey(const ValueKey<String>('op_plus')));
    await tester.pump();
    expect(chipTaps, 1);
    expect(outsideTaps, 0);
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('toggles visibility cleanly with disableAnimations and RTL',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        disableAnimations: true,
        textDirection: TextDirection.rtl,
        child: const MorphComposerTray(
          visible: false,
          semanticLabel: 'Composer tray',
          child: Text('Hidden tray'),
        ),
      ),
    );
    await tester.pump();

    final opacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(opacity.opacity, 0.0);
    expect(opacity.duration, Duration.zero);
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byType(AnimatedSlide),
                  matching: find.byType(IgnorePointer),
                )
                .first,
          )
          .ignoring,
      isTrue,
    );

    await tester.pumpWidget(
      wrap(
        disableAnimations: true,
        textDirection: TextDirection.rtl,
        child: const MorphComposerTray(
          visible: true,
          semanticLabel: 'Composer tray',
          child: Text('Visible tray'),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1.0,
    );
  });
}
