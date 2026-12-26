import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/app_bar.dart' as app_bar;
import 'package:morph_ui/foundation.dart' as foundation;
import 'package:morph_ui/morph_ui.dart';
import 'package:morph_ui/navigation.dart' as navigation;

@immutable
class _DummyExtension extends ThemeExtension<_DummyExtension> {
  const _DummyExtension(this.value);

  final int value;

  @override
  _DummyExtension copyWith({int? value}) =>
      _DummyExtension(value ?? this.value);

  @override
  _DummyExtension lerp(covariant ThemeExtension<_DummyExtension>? other, double t) {
    if (other is! _DummyExtension) return this;
    return _DummyExtension(t < 0.5 ? value : other.value);
  }
}

void main() {
  test('MorphThemeData defaults and style-derived semantic tokens are accurate',
      () {
    const material = MorphThemeData();
    expect(material.style, MorphUiStyle.material);
    expect(material.glassEffect, MorphGlassEffect.blur);
    expect(material.appBarVariant, MorphAppBarVariant.floating);
    expect(material.useSuperellipse, isTrue);
    expect(material.blurSigma, 15.0);
    expect(material.shaderRefraction, 8.5);
    expect(material.shaderBevelWidth, 14.0);
    expect(material.shaderBlurRadius, 3.0);
    expect(material.shaderDispersion, 0.7);
    expect(material.shaderRimIntensity, 0.42);
    expect(material.shaderSaturation, 1.24);
    expect(material.enableHaptics, isTrue);
    expect(material.cardRadius, 16.0);
    expect(material.sheetRadius, 28.0);
    expect(material.dialogRadius, 28.0);
    expect(material.pillRadius, 999.0);
    expect(material.hairlineWidth, 1.0);

    const cupertino = MorphThemeData(style: MorphUiStyle.cupertino);
    expect(cupertino.cardRadius, 12.0);
    expect(cupertino.sheetRadius, 20.0);
    expect(cupertino.dialogRadius, 14.0);
    expect(cupertino.pillRadius, 999.0);
    expect(cupertino.hairlineWidth, 0.5);

    final overridden = cupertino.copyWith(
      appBarVariant: MorphAppBarVariant.classic,
      cardRadius: 18.0,
      sheetRadius: 24.0,
      dialogRadius: 16.0,
      hairlineWidth: 0.75,
    );
    expect(overridden.appBarVariant, MorphAppBarVariant.classic);
    expect(overridden.cardRadius, 18.0);
    expect(overridden.sheetRadius, 24.0);
    expect(overridden.dialogRadius, 16.0);
    expect(overridden.hairlineWidth, 0.75);
    expect(overridden.copyWith(), equals(overridden));
    expect(overridden.copyWith().hashCode, equals(overridden.hashCode));
  });

  test('MorphThemeData.lerp interpolates fields and preserves endpoints', () {
    const a = MorphThemeData(
      style: MorphUiStyle.material,
      glassEffect: MorphGlassEffect.blur,
      useSuperellipse: true,
      blurSigma: 10.0,
      shaderRefraction: 4.0,
      enableHaptics: false,
    );
    const b = MorphThemeData(
      style: MorphUiStyle.cupertino,
      glassEffect: MorphGlassEffect.shader,
      appBarVariant: MorphAppBarVariant.classic,
      useSuperellipse: false,
      blurSigma: 22.0,
      shaderRefraction: 10.0,
      enableHaptics: true,
    );

    expect(a.lerp(b, 0.0), equals(a));
    expect(a.lerp(b, 1.0), equals(b));

    final mid = a.lerp(b, 0.25);
    expect(mid.style, MorphUiStyle.material);
    expect(mid.glassEffect, MorphGlassEffect.blur);
    expect(mid.appBarVariant, MorphAppBarVariant.floating);
    expect(mid.blurSigma, 13.0);
    expect(mid.shaderRefraction, 5.5);
    expect(mid.cardRadius, 15.0);
    expect(mid.sheetRadius, 26.0);
    expect(mid.dialogRadius, 24.5);
    expect(mid.hairlineWidth, 0.875);

    final late = a.lerp(b, 0.75);
    expect(late.style, MorphUiStyle.cupertino);
    expect(late.glassEffect, MorphGlassEffect.shader);
    expect(late.appBarVariant, MorphAppBarVariant.classic);
    expect(late.useSuperellipse, isFalse);
    expect(late.enableHaptics, isTrue);
  });

  test('MorphThemePresets configures Cupertino defaults and keeps extensions',
      () {
    final light = MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: Brightness.light,
      style: MorphUiStyle.cupertino,
      extensions: const <ThemeExtension<dynamic>>[_DummyExtension(42)],
    );
    expect(
      light.scaffoldBackgroundColor,
      MorphThemePresets.cupertinoLightBackground,
    );
    expect(
      light.colorScheme.surfaceContainerLow,
      MorphThemePresets.cupertinoLightSurface,
    );
    expect(light.splashFactory, NoSplash.splashFactory);
    expect(light.splashColor, Colors.transparent);
    expect(light.highlightColor, Colors.transparent);
    expect(light.hoverColor, Colors.transparent);
    expect(light.dividerTheme.thickness, 0.5);
    expect(
      light.dividerTheme.color,
      MorphThemePresets.cupertinoLightSeparator,
    );
    expect(light.extension<MorphThemeData>()?.style, MorphUiStyle.cupertino);
    expect(light.extension<_DummyExtension>()?.value, 42);

    final dark = MorphThemePresets.buildTheme(
      seedColor: const Color(0xFF007AFF),
      brightness: Brightness.dark,
      style: MorphUiStyle.cupertino,
    );
    expect(
      dark.scaffoldBackgroundColor,
      MorphThemePresets.cupertinoDarkBackground,
    );
    expect(
      dark.colorScheme.surfaceContainerLow,
      MorphThemePresets.cupertinoDarkSurface,
    );
    expect(
      dark.dividerTheme.color,
      MorphThemePresets.cupertinoDarkSeparator,
    );

    const customTransitions = PageTransitionsTheme();
    final withTransitions = MorphThemePresets.applyCupertinoDefaults(
      ThemeData.light(),
      pageTransitionsTheme: customTransitions,
    );
    expect(withTransitions.pageTransitionsTheme, same(customTransitions));
    expect(
      withTransitions.extension<MorphThemeData>()?.style,
      MorphUiStyle.cupertino,
    );
  });

  testWidgets('3-state theme precedence matrix matches compatibility contract',
      (tester) async {
    Future<void> pumpTheme(List<ThemeExtension<dynamic>> extensions) async {
      await tester.pumpWidget(
        MaterialApp(
          themeAnimationDuration: Duration.zero,
          theme: ThemeData(useMaterial3: true, extensions: extensions),
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
    }

    // (a) Legacy: only MorphNavThemeData registered.
    await pumpTheme(const <ThemeExtension<dynamic>>[
      MorphNavThemeData(
        style: MorphUiStyle.cupertino,
        glassEffect: MorphGlassEffect.shader,
        blurSigma: 21.0,
      ),
    ]);
    var ctx = tester.element(find.byType(Scaffold));
    expect(MorphThemeData.of(ctx).style, MorphUiStyle.cupertino);
    expect(MorphThemeData.of(ctx).glassEffect, MorphGlassEffect.shader);
    expect(MorphThemeData.of(ctx).blurSigma, 21.0);
    expect(isMorphCupertino(ctx), isTrue);
    expect(MorphNavThemeData.of(ctx).style, MorphUiStyle.cupertino);
    expect(MorphNavThemeData.of(ctx).blurSigma, 21.0);

    // (b) New: only MorphThemeData registered.
    await pumpTheme(const <ThemeExtension<dynamic>>[
      MorphThemeData(
        style: MorphUiStyle.cupertino,
        glassEffect: MorphGlassEffect.shader,
        blurSigma: 19.0,
        shaderRefraction: 11.0,
      ),
    ]);
    ctx = tester.element(find.byType(Scaffold));
    expect(MorphThemeData.of(ctx).style, MorphUiStyle.cupertino);
    expect(MorphNavThemeData.of(ctx).style, MorphUiStyle.cupertino);
    expect(MorphNavThemeData.of(ctx).glassEffect, MorphGlassEffect.shader);
    expect(MorphNavThemeData.of(ctx).blurSigma, 19.0);
    expect(MorphNavThemeData.of(ctx).shaderRefraction, 11.0);

    // (c) Both registered: MorphNavThemeData overrides only specified fields.
    await pumpTheme(const <ThemeExtension<dynamic>>[
      MorphThemeData(
        style: MorphUiStyle.cupertino,
        glassEffect: MorphGlassEffect.shader,
        blurSigma: 19.0,
        shaderRefraction: 11.0,
      ),
      MorphNavThemeData(
        blurSigma: 27.0,
        enableDropletLens: false,
      ),
    ]);
    ctx = tester.element(find.byType(Scaffold));
    expect(MorphNavThemeData.of(ctx).style, MorphUiStyle.cupertino);
    expect(MorphNavThemeData.of(ctx).glassEffect, MorphGlassEffect.shader);
    expect(MorphNavThemeData.of(ctx).blurSigma, 27.0);
    expect(MorphNavThemeData.of(ctx).shaderRefraction, 11.0);
    expect(MorphNavThemeData.of(ctx).enableDropletLens, isFalse);

    // (d) Component explicit override beats both theme extensions.
    expect(isMorphCupertino(ctx, override: MorphUiStyle.material), isFalse);
  });

  test('foundation.dart and navigation.dart re-exports match', () {
    expect(
      identical(
        foundation.MorphUiStyle.cupertino,
        navigation.MorphUiStyle.cupertino,
      ),
      isTrue,
    );
    expect(
      identical(
        foundation.MorphGlassEffect.shader,
        navigation.MorphGlassEffect.shader,
      ),
      isTrue,
    );
    expect(
      identical(
        foundation.MorphLiquidGlassShader.assetKey,
        navigation.MorphLiquidGlassShader.assetKey,
      ),
      isTrue,
    );
    expect(
      identical(foundation.isMorphCupertino, navigation.isMorphCupertino),
      isTrue,
    );
    expect(
      identical(
        foundation.MorphAppBarVariant.floating,
        app_bar.MorphAppBarVariant.floating,
      ),
      isTrue,
    );
  });
}
