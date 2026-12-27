import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

void main() {
  Widget wrap({
    required Widget child,
    MorphUiStyle style = MorphUiStyle.material,
    MorphGlassEffect glassEffect = MorphGlassEffect.blur,
    bool useSuperellipse = true,
    Brightness brightness = Brightness.light,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return MaterialApp(
      theme: MorphThemePresets.buildTheme(
        seedColor: const Color(0xFF007AFF),
        brightness: brightness,
        morphTheme: MorphThemeData(
          style: style,
          glassEffect: glassEffect,
          useSuperellipse: useSuperellipse,
          enableHaptics: false,
        ),
      ),
      home: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders Material 3 tonal capsule with zero BackdropFilter',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.material,
        child: const MorphFloatingComposer(
          hintText: 'Quick entry',
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Quick entry'), findsOneWidget);
    expect(
      tester.getSize(find.byType(MorphFloatingComposer)).height,
      closeTo(kMorphFloatingComposerHeight, 0.5),
    );
  });

  testWidgets(
      'renders Cupertino blur in light and dark with superellipse or rounded rect',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.cupertino,
        brightness: Brightness.light,
        useSuperellipse: true,
        child: const MorphFloatingComposer(
          hintText: 'Light glass',
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ClipRSuperellipse), findsOneWidget);
    expect(find.byType(ClipRRect), findsNothing);

    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.cupertino,
        brightness: Brightness.dark,
        useSuperellipse: false,
        child: const MorphFloatingComposer(
          key: ValueKey<String>('dark_rounded'),
          hintText: 'Dark rounded',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ClipRRect), findsOneWidget);
    expect(find.byType(ClipRSuperellipse), findsNothing);
  });

  testWidgets('falls back to BackdropFilter blur in shader mode when unsupported',
      (tester) async {
    MorphLiquidGlassShader.debugIsSupportedOverride = false;
    addTearDown(() => MorphLiquidGlassShader.debugIsSupportedOverride = null);

    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.cupertino,
        glassEffect: MorphGlassEffect.shader,
        child: const MorphFloatingComposer(
          hintText: 'Shader fallback',
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Shader fallback'), findsOneWidget);
  });

  testWidgets(
      'defaults keyboardType to text and textInputAction to send when multiline',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        child: const MorphFloatingComposer(
          hintText: 'Formula',
          minLines: 1,
          maxLines: 3,
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.text);
    expect(field.textInputAction, TextInputAction.send);
    expect(field.minLines, 1);
    expect(field.maxLines, 3);
  });

  testWidgets('expands height on multi-line input up to maxLines',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        child: MorphFloatingComposer(
          controller: controller,
          hintText: 'Type here',
        ),
      ),
    );

    final singleHeight =
        tester.getSize(find.byType(MorphFloatingComposer)).height;
    expect(singleHeight, closeTo(kMorphFloatingComposerHeight, 0.5));

    controller.text = 'Line 1\nLine 2\nLine 3';
    await tester.pump();

    final multiHeight =
        tester.getSize(find.byType(MorphFloatingComposer)).height;
    expect(multiHeight, greaterThan(singleHeight));
  });

  testWidgets('handles leading, trailing, changed, submitted, tap, and disabled',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final changes = <String>[];
    final submissions = <String>[];
    var taps = 0;

    await tester.pumpWidget(
      wrap(
        child: MorphFloatingComposer(
          controller: controller,
          semanticLabel: 'Formula input',
          leading: const Icon(Icons.terminal, key: ValueKey<String>('lead')),
          trailing: IconButton(
            key: const ValueKey<String>('send'),
            icon: const Icon(Icons.send_rounded),
            onPressed: () => submissions.add(controller.text),
          ),
          onChanged: changes.add,
          onSubmitted: submissions.add,
          onTap: () => taps += 1,
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('lead')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('send')), findsOneWidget);
    expect(find.bySemanticsLabel('Formula input'), findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Coffee 15');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();

    expect(taps, 1);
    expect(changes, <String>['Coffee 15']);
    expect(submissions, <String>['Coffee 15']);

    await tester.pumpWidget(
      wrap(
        child: const MorphFloatingComposer(
          enabled: false,
          hintText: 'Disabled',
        ),
      ),
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('mirrors leading and trailing layout in RTL directionality',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        textDirection: TextDirection.rtl,
        child: const MorphFloatingComposer(
          leading: SizedBox(width: 24, height: 24, key: ValueKey<String>('lead')),
          trailing: SizedBox(width: 24, height: 24, key: ValueKey<String>('trail')),
          hintText: 'RTL',
        ),
      ),
    );

    final leadDx = tester.getCenter(find.byKey(const ValueKey<String>('lead'))).dx;
    final trailDx = tester.getCenter(find.byKey(const ValueKey<String>('trail'))).dx;
    expect(leadDx, greaterThan(trailDx));
  });

  testWidgets('external focusNode update toggles focus styling cleanly',
      (tester) async {
    final nodeA = FocusNode();
    final nodeB = FocusNode();
    addTearDown(nodeA.dispose);
    addTearDown(nodeB.dispose);

    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.material,
        child: MorphFloatingComposer(
          focusNode: nodeA,
          hintText: 'Focus test',
        ),
      ),
    );

    final unfocusedElevation =
        tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface)).materialElevation;

    nodeA.requestFocus();
    await tester.pump();

    final focusedElevation =
        tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface)).materialElevation;
    expect(focusedElevation, greaterThan(unfocusedElevation));

    await tester.pumpWidget(
      wrap(
        style: MorphUiStyle.material,
        child: MorphFloatingComposer(
          focusNode: nodeB,
          hintText: 'Focus test',
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<MorphGlassSurface>(find.byType(MorphGlassSurface)).materialElevation,
      unfocusedElevation,
    );
  });

  testWidgets('tapRegionGroupId prevents onTapOutside when tapping sibling',
      (tester) async {
    const groupId = 'composer_group';
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var outsideTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TapRegion(
                groupId: groupId,
                child: ElevatedButton(
                  key: const ValueKey<String>('group_btn'),
                  onPressed: () {},
                  child: const Text('Inside group'),
                ),
              ),
              const SizedBox(
                height: 60,
                child: Text('Outside', key: ValueKey<String>('outside')),
              ),
              MorphFloatingComposer(
                focusNode: focusNode,
                tapRegionGroupId: groupId,
                onTapOutside: (_) => outsideTaps += 1,
                hintText: 'Grouped',
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.tap(find.byKey(const ValueKey<String>('group_btn')));
    await tester.pump();
    expect(outsideTaps, 0);

    await tester.tap(find.byKey(const ValueKey<String>('outside')));
    await tester.pump();
    expect(outsideTaps, 1);
  });

  testWidgets('isolates TextField from host filled InputDecorationTheme',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MorphThemePresets.buildTheme(
          seedColor: const Color(0xFF007AFF),
          brightness: Brightness.light,
          morphTheme: const MorphThemeData(style: MorphUiStyle.cupertino),
        ).copyWith(
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Colors.red,
            contentPadding: EdgeInsets.all(24),
            constraints: BoxConstraints(minHeight: 72),
          ),
        ),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: MorphFloatingComposer(
                hintText: 'Isolated',
              ),
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(MorphFloatingComposer));
    expect(size.height, closeTo(kMorphFloatingComposerHeight, 0.5));

    final fieldFinder = find.byType(TextField);
    final field = tester.widget<TextField>(fieldFinder);
    expect(field.textAlignVertical, TextAlignVertical.center);
    expect(field.decoration?.filled, isFalse);
    expect(field.decoration?.fillColor, Colors.transparent);
    expect(field.decoration?.contentPadding, EdgeInsets.zero);

    final fieldContext = tester.element(fieldFinder);
    expect(Theme.of(fieldContext).inputDecorationTheme.filled, isFalse);
  });
}
