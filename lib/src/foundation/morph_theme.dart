import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Visual design language rendered by `morph_ui` components.
enum MorphUiStyle {
  /// Material 3 Expressive style using tonal elevation and ink ripples
  /// with zero offscreen backdrop blur.
  material,

  /// Cupertino-inspired floating glass style using backdrop blur,
  /// hairline highlights, and scale press feedback.
  cupertino,
}

/// Glass rendering effect used when [style] is [MorphUiStyle.cupertino].
///
/// Designed as an extensible enum so a fragment shader backend can be added
/// later without breaking consumer code.
enum MorphGlassEffect {
  /// Gaussian blur via [BackdropFilter] (automatically grouped when inside
  /// a [BackdropGroup]).
  blur,

  /// Lightweight optical refraction and Fresnel rim highlight using
  /// `lib/shaders/liquid_glass.frag` on Impeller, automatically falling back
  /// to [blur] on Skia, Web, or while the shader is loading.
  shader,
}

/// Visual layout variant for `MorphAppBar` when [MorphUiStyle.cupertino] is
/// active.
enum MorphAppBarVariant {
  /// iOS 26-inspired transparent top bar with 44dp floating liquid-glass
  /// islands and an optional scroll-driven top fade scrim.
  floating,

  /// Classic full-width translucent frosted bar with bottom hairline on scroll.
  classic,
}

/// Shared library-wide default values for [MorphThemeData] and component-level
/// theme overrides.
abstract final class MorphThemeDefaults {
  static const MorphUiStyle style = MorphUiStyle.material;
  static const MorphGlassEffect glassEffect = MorphGlassEffect.blur;
  static const MorphAppBarVariant appBarVariant = MorphAppBarVariant.floating;
  static const bool useSuperellipse = true;
  static const double blurSigma = 15.0;
  static const double shaderRefraction = 8.5;
  static const double shaderBevelWidth = 14.0;
  static const double shaderBlurRadius = 3.0;
  static const double shaderDispersion = 0.7;
  static const double shaderRimIntensity = 0.42;
  static const double shaderSaturation = 1.24;
  static const bool enableHaptics = true;
  static const SpringDescription defaultSpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 32.0,
  );
}

/// Optional compatibility hook implemented by legacy component-family theme
/// extensions (such as `MorphNavThemeData`) so applications migrating from
/// `v0.1.x` that have not yet registered [MorphThemeData] keep their exact
/// visual style and optical parameters without coupling `foundation/` to any
/// component family.
abstract interface class MorphStyleFallbackProvider {
  MorphUiStyle? get styleOverride;
  MorphGlassEffect? get glassEffectOverride;
  bool? get useSuperellipseOverride;
  double? get blurSigmaOverride;
  double? get shaderRefractionOverride;
  double? get shaderBevelWidthOverride;
  double? get shaderBlurRadiusOverride;
  double? get shaderDispersionOverride;
  double? get shaderRimIntensityOverride;
  double? get shaderSaturationOverride;
  SpringDescription? get defaultSpringOverride;
  bool? get enableHapticsOverride;
}

/// Root theme extension configuring the global design language, liquid glass
/// optics, interaction physics, and cross-component semantic tokens across
/// `morph_ui`.
@immutable
class MorphThemeData extends ThemeExtension<MorphThemeData> {
  const MorphThemeData({
    this.style = MorphThemeDefaults.style,
    this.glassEffect = MorphThemeDefaults.glassEffect,
    this.appBarVariant = MorphThemeDefaults.appBarVariant,
    this.useSuperellipse = MorphThemeDefaults.useSuperellipse,
    this.blurSigma = MorphThemeDefaults.blurSigma,
    this.shaderRefraction = MorphThemeDefaults.shaderRefraction,
    this.shaderBevelWidth = MorphThemeDefaults.shaderBevelWidth,
    this.shaderBlurRadius = MorphThemeDefaults.shaderBlurRadius,
    this.shaderDispersion = MorphThemeDefaults.shaderDispersion,
    this.shaderRimIntensity = MorphThemeDefaults.shaderRimIntensity,
    this.shaderSaturation = MorphThemeDefaults.shaderSaturation,
    this.enableHaptics = MorphThemeDefaults.enableHaptics,
    this.defaultSpring = MorphThemeDefaults.defaultSpring,
    this._cardRadius,
    this._sheetRadius,
    this._dialogRadius,
    this.pillRadius = 999.0,
    this._hairlineWidth,
  });

  /// Active visual design language.
  final MorphUiStyle style;

  /// Glass rendering effect used when [style] is [MorphUiStyle.cupertino].
  final MorphGlassEffect glassEffect;

  /// Default layout variant for `MorphAppBar` when [style] is
  /// [MorphUiStyle.cupertino].
  final MorphAppBarVariant appBarVariant;

  /// Whether Cupertino pill/rounded surfaces use continuous superellipse
  /// corners ([ClipRSuperellipse] and [RoundedSuperellipseBorder]).
  final bool useSuperellipse;

  /// Gaussian blur radius used for [MorphGlassEffect.blur].
  final double blurSigma;

  /// Maximum inward edge lens displacement (in logical pixels) used by
  /// [MorphGlassEffect.shader]. The flat optical center stays undistorted.
  final double shaderRefraction;

  /// Width (in logical pixels) of the curved optical bevel band along the
  /// perimeter of [MorphGlassEffect.shader].
  final double shaderBevelWidth;

  /// Radius (in logical pixels) of the smooth 17-tap disc frost inside
  /// [MorphGlassEffect.shader].
  final double shaderBlurRadius;

  /// Subtle RGB chromatic dispersion shift (in logical pixels) confined to the
  /// outer bevel of [MorphGlassEffect.shader].
  final double shaderDispersion;

  /// Directional Fresnel rim highlight intensity (`0.0..1.0`) used by
  /// [MorphGlassEffect.shader].
  final double shaderRimIntensity;

  /// Luma-preserving backdrop saturation multiplier (`1.0` neutral) used by
  /// [MorphGlassEffect.shader].
  final double shaderSaturation;

  /// Whether interactive components trigger haptic feedback by default.
  final bool enableHaptics;

  /// Default spring physics shared by animated indicators and controls.
  final SpringDescription defaultSpring;

  final double? _cardRadius;
  final double? _sheetRadius;
  final double? _dialogRadius;
  final double? _hairlineWidth;

  /// Corner radius for cards (defaults to `12.0` Cupertino / `16.0` Material).
  double get cardRadius =>
      _cardRadius ?? (style == MorphUiStyle.cupertino ? 12.0 : 16.0);

  /// Corner radius for bottom sheets (defaults to `20.0` Cupertino / `28.0` Material).
  double get sheetRadius =>
      _sheetRadius ?? (style == MorphUiStyle.cupertino ? 20.0 : 28.0);

  /// Corner radius for dialogs (defaults to `14.0` Cupertino / `28.0` Material).
  double get dialogRadius =>
      _dialogRadius ?? (style == MorphUiStyle.cupertino ? 14.0 : 28.0);

  /// Full pill corner radius (defaults to `999.0`).
  final double pillRadius;

  /// Hairline divider/stroke width (defaults to `0.5` Cupertino / `1.0` Material).
  double get hairlineWidth =>
      _hairlineWidth ?? (style == MorphUiStyle.cupertino ? 0.5 : 1.0);

  /// Reads the nearest [MorphThemeData] from [Theme].
  ///
  /// When [MorphThemeData] is absent, checks registered extensions for a
  /// [MorphStyleFallbackProvider] (preserving `v0.1.x` compatibility for apps
  /// that only register `MorphNavThemeData`), and otherwise falls back to
  /// `const MorphThemeData()`.
  static MorphThemeData of(BuildContext context) {
    final extensions = Theme.of(context).extensions;
    final direct = extensions[MorphThemeData];
    if (direct is MorphThemeData) {
      return direct;
    }
    for (final ext in extensions.values) {
      if (ext case final MorphStyleFallbackProvider provider) {
        return MorphThemeData(
          style: provider.styleOverride ?? MorphThemeDefaults.style,
          glassEffect:
              provider.glassEffectOverride ?? MorphThemeDefaults.glassEffect,
          useSuperellipse: provider.useSuperellipseOverride ??
              MorphThemeDefaults.useSuperellipse,
          blurSigma: provider.blurSigmaOverride ?? MorphThemeDefaults.blurSigma,
          shaderRefraction: provider.shaderRefractionOverride ??
              MorphThemeDefaults.shaderRefraction,
          shaderBevelWidth: provider.shaderBevelWidthOverride ??
              MorphThemeDefaults.shaderBevelWidth,
          shaderBlurRadius: provider.shaderBlurRadiusOverride ??
              MorphThemeDefaults.shaderBlurRadius,
          shaderDispersion: provider.shaderDispersionOverride ??
              MorphThemeDefaults.shaderDispersion,
          shaderRimIntensity: provider.shaderRimIntensityOverride ??
              MorphThemeDefaults.shaderRimIntensity,
          shaderSaturation: provider.shaderSaturationOverride ??
              MorphThemeDefaults.shaderSaturation,
          enableHaptics: provider.enableHapticsOverride ??
              MorphThemeDefaults.enableHaptics,
          defaultSpring: provider.defaultSpringOverride ??
              MorphThemeDefaults.defaultSpring,
        );
      }
    }
    return const MorphThemeData();
  }

  @override
  MorphThemeData copyWith({
    MorphUiStyle? style,
    MorphGlassEffect? glassEffect,
    MorphAppBarVariant? appBarVariant,
    bool? useSuperellipse,
    double? blurSigma,
    double? shaderRefraction,
    double? shaderBevelWidth,
    double? shaderBlurRadius,
    double? shaderDispersion,
    double? shaderRimIntensity,
    double? shaderSaturation,
    bool? enableHaptics,
    SpringDescription? defaultSpring,
    double? cardRadius,
    double? sheetRadius,
    double? dialogRadius,
    double? pillRadius,
    double? hairlineWidth,
  }) {
    return MorphThemeData(
      style: style ?? this.style,
      glassEffect: glassEffect ?? this.glassEffect,
      appBarVariant: appBarVariant ?? this.appBarVariant,
      useSuperellipse: useSuperellipse ?? this.useSuperellipse,
      blurSigma: blurSigma ?? this.blurSigma,
      shaderRefraction: shaderRefraction ?? this.shaderRefraction,
      shaderBevelWidth: shaderBevelWidth ?? this.shaderBevelWidth,
      shaderBlurRadius: shaderBlurRadius ?? this.shaderBlurRadius,
      shaderDispersion: shaderDispersion ?? this.shaderDispersion,
      shaderRimIntensity: shaderRimIntensity ?? this.shaderRimIntensity,
      shaderSaturation: shaderSaturation ?? this.shaderSaturation,
      enableHaptics: enableHaptics ?? this.enableHaptics,
      defaultSpring: defaultSpring ?? this.defaultSpring,
      cardRadius: cardRadius ?? _cardRadius,
      sheetRadius: sheetRadius ?? _sheetRadius,
      dialogRadius: dialogRadius ?? _dialogRadius,
      pillRadius: pillRadius ?? this.pillRadius,
      hairlineWidth: hairlineWidth ?? _hairlineWidth,
    );
  }

  @override
  MorphThemeData lerp(
    covariant ThemeExtension<MorphThemeData>? other,
    double t,
  ) {
    if (other is! MorphThemeData) return this;
    if (t == 0.0) return this;
    if (t == 1.0) return other;
    return MorphThemeData(
      style: t < 0.5 ? style : other.style,
      glassEffect: t < 0.5 ? glassEffect : other.glassEffect,
      appBarVariant: t < 0.5 ? appBarVariant : other.appBarVariant,
      useSuperellipse: t < 0.5 ? useSuperellipse : other.useSuperellipse,
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t) ?? blurSigma,
      shaderRefraction:
          lerpDouble(shaderRefraction, other.shaderRefraction, t) ??
              shaderRefraction,
      shaderBevelWidth:
          lerpDouble(shaderBevelWidth, other.shaderBevelWidth, t) ??
              shaderBevelWidth,
      shaderBlurRadius:
          lerpDouble(shaderBlurRadius, other.shaderBlurRadius, t) ??
              shaderBlurRadius,
      shaderDispersion:
          lerpDouble(shaderDispersion, other.shaderDispersion, t) ??
              shaderDispersion,
      shaderRimIntensity:
          lerpDouble(shaderRimIntensity, other.shaderRimIntensity, t) ??
              shaderRimIntensity,
      shaderSaturation:
          lerpDouble(shaderSaturation, other.shaderSaturation, t) ??
              shaderSaturation,
      enableHaptics: t < 0.5 ? enableHaptics : other.enableHaptics,
      defaultSpring: SpringDescription(
        mass: lerpDouble(defaultSpring.mass, other.defaultSpring.mass, t) ??
            defaultSpring.mass,
        stiffness: lerpDouble(
              defaultSpring.stiffness,
              other.defaultSpring.stiffness,
              t,
            ) ??
            defaultSpring.stiffness,
        damping: lerpDouble(
              defaultSpring.damping,
              other.defaultSpring.damping,
              t,
            ) ??
            defaultSpring.damping,
      ),
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t),
      sheetRadius: lerpDouble(sheetRadius, other.sheetRadius, t),
      dialogRadius: lerpDouble(dialogRadius, other.dialogRadius, t),
      pillRadius: lerpDouble(pillRadius, other.pillRadius, t) ?? pillRadius,
      hairlineWidth: lerpDouble(hairlineWidth, other.hairlineWidth, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorphThemeData &&
        other.style == style &&
        other.glassEffect == glassEffect &&
        other.appBarVariant == appBarVariant &&
        other.useSuperellipse == useSuperellipse &&
        other.blurSigma == blurSigma &&
        other.shaderRefraction == shaderRefraction &&
        other.shaderBevelWidth == shaderBevelWidth &&
        other.shaderBlurRadius == shaderBlurRadius &&
        other.shaderDispersion == shaderDispersion &&
        other.shaderRimIntensity == shaderRimIntensity &&
        other.shaderSaturation == shaderSaturation &&
        other.enableHaptics == enableHaptics &&
        other.defaultSpring.mass == defaultSpring.mass &&
        other.defaultSpring.stiffness == defaultSpring.stiffness &&
        other.defaultSpring.damping == defaultSpring.damping &&
        other._cardRadius == _cardRadius &&
        other._sheetRadius == _sheetRadius &&
        other._dialogRadius == _dialogRadius &&
        other.pillRadius == pillRadius &&
        other._hairlineWidth == _hairlineWidth;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        style,
        glassEffect,
        appBarVariant,
        useSuperellipse,
        blurSigma,
        shaderRefraction,
        shaderBevelWidth,
        shaderBlurRadius,
        shaderDispersion,
        shaderRimIntensity,
        shaderSaturation,
        enableHaptics,
        defaultSpring.mass,
        defaultSpring.stiffness,
        defaultSpring.damping,
        _cardRadius,
        _sheetRadius,
        _dialogRadius,
        pillRadius,
        _hairlineWidth,
      ]);
}

/// Returns whether the resolved UI style is [MorphUiStyle.cupertino].
bool isMorphCupertino(BuildContext context, {MorphUiStyle? override}) {
  final effective = override ?? MorphThemeData.of(context).style;
  return effective == MorphUiStyle.cupertino;
}

/// Convenience presets configuring Material 3 [ThemeData] to match Cupertino
/// grouped surfaces, hairline separators, splash suppression, and page
/// transitions without introducing a dependency on `cupertino_ui`.
abstract final class MorphThemePresets {
  static const Color cupertinoLightBackground = Color(0xFFF2F2F7);
  static const Color cupertinoDarkBackground = Color(0xFF000000);
  static const Color cupertinoLightSurface = Color(0xFFFFFFFF);
  static const Color cupertinoDarkSurface = Color(0xFF1C1C1E);
  static const Color cupertinoLightSeparator = Color(0xFFC6C6C8);
  static const Color cupertinoDarkSeparator = Color(0xFF38383A);

  /// Applies Cupertino-inspired defaults on top of [base] while preserving all
  /// unrelated [ThemeExtension] entries.
  ///
  /// Pass [pageTransitionsTheme] explicitly when your app depends on
  /// `cupertino_ui` (for example `CupertinoPageTransitionsBuilder`), keeping
  /// `morph_ui` free of a `cupertino_ui` dependency.
  static ThemeData applyCupertinoDefaults(
    ThemeData base, {
    MorphThemeData? morphTheme,
    PageTransitionsTheme? pageTransitionsTheme,
  }) {
    final isDark = base.brightness == Brightness.dark;
    final background =
        isDark ? cupertinoDarkBackground : cupertinoLightBackground;
    final surface = isDark ? cupertinoDarkSurface : cupertinoLightSurface;
    final separator = isDark ? cupertinoDarkSeparator : cupertinoLightSeparator;

    final existingMorph = base.extension<MorphThemeData>();
    final effectiveMorph = morphTheme ??
        (existingMorph != null
            ? existingMorph.copyWith(style: MorphUiStyle.cupertino)
            : const MorphThemeData(style: MorphUiStyle.cupertino));

    final Iterable<ThemeExtension<dynamic>> mergedExtensions = base
        .extensions.values
        .where((ThemeExtension<dynamic> ext) => ext is! MorphThemeData)
        .followedBy(<MorphThemeData>[effectiveMorph]);

    final effectiveScheme = base.colorScheme.copyWith(
      surface: background,
      surfaceContainerLow: surface,
      surfaceContainerLowest: surface,
    );

    return base.copyWith(
      colorScheme: effectiveScheme,
      scaffoldBackgroundColor: background,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerTheme: base.dividerTheme.copyWith(
        color: separator,
        thickness: effectiveMorph.hairlineWidth,
        space: effectiveMorph.hairlineWidth,
      ),
      pageTransitionsTheme: pageTransitionsTheme ?? base.pageTransitionsTheme,
      extensions: mergedExtensions,
    );
  }

  /// Builds a Material 3 [ThemeData] configured with [MorphThemeData] and
  /// optional Cupertino defaults when the resolved style is
  /// [MorphUiStyle.cupertino].
  static ThemeData buildTheme({
    required Color seedColor,
    required Brightness brightness,
    MorphUiStyle style = MorphUiStyle.material,
    MorphThemeData? morphTheme,
    PageTransitionsTheme? pageTransitionsTheme,
    List<ThemeExtension<dynamic>> extensions =
        const <ThemeExtension<dynamic>>[],
  }) {
    final effectiveMorphTheme = morphTheme ?? MorphThemeData(style: style);
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final Iterable<ThemeExtension<dynamic>> mergedExtensions = extensions
        .where((ThemeExtension<dynamic> ext) => ext is! MorphThemeData)
        .followedBy(<MorphThemeData>[effectiveMorphTheme]);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      pageTransitionsTheme: pageTransitionsTheme,
      extensions: mergedExtensions,
    );
    if (effectiveMorphTheme.style == MorphUiStyle.cupertino) {
      return applyCupertinoDefaults(
        base,
        morphTheme: effectiveMorphTheme,
        pageTransitionsTheme: pageTransitionsTheme,
      );
    }
    return base;
  }
}
