import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

Widget _wrap({
  required Widget child,
  MorphUiStyle style = MorphUiStyle.cupertino,
  Brightness brightness = Brightness.light,
  bool useSuperellipse = true,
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
      data: MediaQueryData(textScaler: textScaler),
      child: Scaffold(
        body: Center(
          child: SizedBox(width: 320, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders normal & error states across Material/Cupertino and light/dark',
      (tester) async {
    for (final style in MorphUiStyle.values) {
      for (final brightness in Brightness.values) {
        for (final isError in <bool>[false, true]) {
          var actions = 0;
          await tester.pumpWidget(
            _wrap(
              style: style,
              brightness: brightness,
              child: MorphEmptyState(
                icon: isError ? Icons.error_outline : Icons.inbox_outlined,
                title: isError ? 'Load Failed' : 'No Entries',
                subtitle: 'Details explaining what to do next.',
                actionLabel: isError ? 'Retry' : 'Add Entry',
                actionIcon: isError ? Icons.refresh : Icons.add,
                isError: isError,
                onAction: () => actions++,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(BackdropFilter), findsNothing);
          expect(find.text(isError ? 'Load Failed' : 'No Entries'), findsOneWidget);
          await tester.tap(find.text(isError ? 'Retry' : 'Add Entry'));
          await tester.pumpAndSettle();
          expect(actions, 1);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('respects showCard, compact, and useSuperellipse toggle',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: true,
        child: const MorphEmptyState(
          title: 'Card On',
          compact: true,
          showCard: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        useSuperellipse: false,
        child: const MorphEmptyState(
          title: 'RRect Card',
          showCard: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        child: const MorphEmptyState(
          title: 'No Card',
          showCard: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRSuperellipse), findsNothing);
    expect(find.byType(ClipRRect), findsNothing);
  });

  testWidgets('handles large textScaler without overflow', (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.cupertino,
        textScaler: const TextScaler.linear(1.7),
        child: MorphEmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Connection unavailable right now',
          subtitle: 'Check your network settings and try again in a moment.',
          actionLabel: 'Try Again',
          onAction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders custom content slot between subtitle and action button',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        style: MorphUiStyle.material,
        child: MorphEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Engine Failed',
          subtitle: 'Initialization could not complete.',
          content: const SelectableText('ERR_FFI_LOAD_FAILED'),
          actionLabel: 'Retry',
          onAction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final subtitleDy =
        tester.getCenter(find.text('Initialization could not complete.')).dy;
    final contentDy = tester.getCenter(find.text('ERR_FFI_LOAD_FAILED')).dy;
    final actionDy = tester.getCenter(find.text('Retry')).dy;
    expect(contentDy, greaterThan(subtitleDy));
    expect(actionDy, greaterThan(contentDy));
  });
}
