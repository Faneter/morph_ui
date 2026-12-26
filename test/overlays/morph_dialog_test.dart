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
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('showMorphDialog renders Material (zero blur) and Cupertino (superellipse / glass)',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _wrap(
            style: style,
            brightness: brightness,
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showMorphDialog<void>(
                    context: context,
                    builder: (ctx) => MorphAlertDialog(
                      icon: const Icon(Icons.info_outline),
                      title: 'Confirm Action',
                      message: 'Are you sure you want to proceed?',
                      useGlass: true,
                      actions: <MorphDialogAction>[
                        MorphDialogAction(
                          label: 'Cancel',
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        MorphDialogAction(
                          label: 'Proceed',
                          isDefault: true,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pumpAndSettle();

        expect(find.text('Confirm Action'), findsOneWidget);
        if (style == MorphUiStyle.material) {
          expect(find.byType(BackdropFilter), findsNothing);
        } else {
          expect(find.byType(BackdropFilter), findsOneWidget);
          expect(find.byType(ClipRSuperellipse), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Cupertino respects useSuperellipse: false and 2-action RTL layout',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        textDirection: TextDirection.rtl,
        child: MorphAlertDialog(
          title: 'Delete?',
          actions: <MorphDialogAction>[
            MorphDialogAction(label: 'Cancel', onPressed: () {}),
            MorphDialogAction(
              label: 'Delete',
              isDestructive: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);
    expect(
      tester.getCenter(find.text('Cancel')).dx,
      greaterThan(tester.getCenter(find.text('Delete')).dx),
    );
  });

  testWidgets('supports 1-action and 3-action stacked Cupertino layouts',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphAlertDialog(
          title: 'One Action',
          actions: <MorphDialogAction>[
            MorphDialogAction(label: 'OK', isDefault: true, onPressed: () {}),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VerticalDivider), findsNothing);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: MorphAlertDialog(
          title: 'Three Actions',
          actions: <MorphDialogAction>[
            MorphDialogAction(label: 'Option 1', onPressed: () {}),
            MorphDialogAction(label: 'Option 2', onPressed: () {}),
            MorphDialogAction(
              label: 'Delete',
              isDestructive: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VerticalDivider), findsNothing);
    expect(find.byType(Divider), findsNWidgets(3));
  });

  testWidgets('MorphDialogErrorBanner hides null/blank and displays non-empty message',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MorphDialogErrorBanner(message: null),
            MorphDialogErrorBanner(message: '   '),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.error_outline_rounded), findsNothing);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: const MorphDialogErrorBanner(message: 'Password is required'),
      ),
    );
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });

  testWidgets('loading/disabled actions block taps and barrierDismissible works',
      (tester) async {
    var confirmTaps = 0;

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        disableAnimations: true,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => MorphAlertDialog(
                  title: 'Saving',
                  actions: <MorphDialogAction>[
                    MorphDialogAction(
                      label: 'Cancel',
                      enabled: false,
                      onPressed: () => confirmTaps++,
                    ),
                    MorphDialogAction(
                      label: 'Save',
                      loading: true,
                      onPressed: () => confirmTaps++,
                    ),
                  ],
                ),
              );
            },
            child: const Text('Open NonDismissible'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open NonDismissible'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    expect(confirmTaps, 0);

    // Tapping outside barrier must NOT dismiss when barrierDismissible is false.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.text('Saving'), findsOneWidget);

    Navigator.of(tester.element(find.text('Saving'))).pop();
    await tester.pump();

    // Now test barrierDismissible: true.
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        disableAnimations: true,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showMorphDialog<void>(
                context: context,
                barrierDismissible: true,
                builder: (_) => const MorphAlertDialog(title: 'Dismiss Me'),
              );
            },
            child: const Text('Open Dismissible'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Dismissible'));
    await tester.pump();
    expect(find.text('Dismiss Me'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.text('Dismiss Me'), findsNothing);
  });

  testWidgets(
      'Cupertino MorphAlertDialog supports direct ListTile and CheckboxListTile without assertions',
      (tester) async {
    for (final useGlass in <bool>[false, true]) {
      var checked = false;
      await tester.pumpWidget(
        _wrap(
          style: MorphUiStyle.cupertino,
          child: StatefulBuilder(
            builder: (context, setState) => MorphAlertDialog(
              title: 'Relogin',
              useGlass: useGlass,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const ListTile(
                    title: Text('Account Info'),
                    tileColor: Color(0x11007AFF),
                  ),
                  CheckboxListTile(
                    title: const Text('Remember password'),
                    value: checked,
                    onChanged: (v) => setState(() => checked = v ?? false),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Remember password'));
      await tester.pumpAndSettle();
      expect(checked, isTrue);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Cupertino showMorphDialog lifts above soft keyboard viewInsets and clears child insets',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding.zero;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    for (final disableAnimations in <bool>[false, true]) {
      EdgeInsets? innerInsets;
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
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 800),
              disableAnimations: disableAnimations,
              viewInsets: const EdgeInsets.only(bottom: 300),
            ),
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showMorphDialog<void>(
                      context: context,
                      builder: (ctx) {
                        innerInsets = MediaQuery.viewInsetsOf(ctx);
                        return MorphAlertDialog(
                          title: 'Keyboard Dialog',
                          content: const SizedBox(
                            height: 120,
                            child: TextField(
                              decoration: InputDecoration(labelText: 'Name'),
                            ),
                          ),
                          actions: <MorphDialogAction>[
                            MorphDialogAction(
                              label: 'Close',
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      // Pump real viewInsets matching MediaQuery when using showGeneralDialog.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final dialogRect = tester.getRect(find.byType(MorphAlertDialog));
      expect(dialogRect.bottom, lessThanOrEqualTo(500.0));
      expect(innerInsets, EdgeInsets.zero);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding.zero;
    }
  });
}
