import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';

/// How [AdaptiveMorphNavScaffold] reacts to vertical scrolling inside the body
/// when displaying the bottom [MorphFloatingNavBar].
enum MorphNavScrollBehavior {
  /// Keep the floating navigation dock permanently expanded.
  none,

  /// Shrink the floating dock into a compact icon-only pill while scrolling
  /// down and expand it back when scrolling up or returning to the top.
  compact,

  /// Slide and fade the floating dock out while scrolling down and bring it
  /// back when scrolling up, returning to the top, or changing tabs.
  hide,
}

/// Theme extension configuring the appearance, geometry, physics, and
/// responsive behavior of the `morph_ui` navigation suite.
///
/// Global style and optical properties are optional overrides that inherit from
/// [MorphThemeData] when omitted, while also providing backwards compatibility
/// for applications that only register [MorphNavThemeData].
@immutable
class MorphNavThemeData extends ThemeExtension<MorphNavThemeData>
    implements MorphStyleFallbackProvider {
  const MorphNavThemeData({
    this._style,
    this._glassEffect,
    this._useSuperellipse,
    this.scrollBehavior = MorphNavScrollBehavior.none,
    this.barHeight = 60.0,
    this.compactBarHeight = 48.0,
    this.actionButtonSize = 56.0,
    this.compactActionButtonSize = 48.0,
    this.horizontalMargin = 12.0,
    this.topPadding = 8.0,
    this.bottomMargin = 10.0,
    this.islandGap = 10.0,
    this._blurSigma,
    this._shaderRefraction,
    this._shaderBevelWidth,
    this._shaderBlurRadius,
    this._shaderDispersion,
    this._shaderRimIntensity,
    this._shaderSaturation,
    this.enableDropletLens = true,
    this._indicatorSpring,
    this._enableHaptics,
    this.railBreakpoint = 600.0,
  });

  final MorphUiStyle? _style;
  final MorphGlassEffect? _glassEffect;
  final bool? _useSuperellipse;
  final double? _blurSigma;
  final double? _shaderRefraction;
  final double? _shaderBevelWidth;
  final double? _shaderBlurRadius;
  final double? _shaderDispersion;
  final double? _shaderRimIntensity;
  final double? _shaderSaturation;
  final SpringDescription? _indicatorSpring;
  final bool? _enableHaptics;

  @override
  MorphUiStyle? get styleOverride => _style;

  @override
  MorphGlassEffect? get glassEffectOverride => _glassEffect;

  @override
  bool? get useSuperellipseOverride => _useSuperellipse;

  @override
  double? get blurSigmaOverride => _blurSigma;

  @override
  double? get shaderRefractionOverride => _shaderRefraction;

  @override
  double? get shaderBevelWidthOverride => _shaderBevelWidth;

  @override
  double? get shaderBlurRadiusOverride => _shaderBlurRadius;

  @override
  double? get shaderDispersionOverride => _shaderDispersion;

  @override
  double? get shaderRimIntensityOverride => _shaderRimIntensity;

  @override
  double? get shaderSaturationOverride => _shaderSaturation;

  @override
  SpringDescription? get defaultSpringOverride => _indicatorSpring;

  @override
  bool? get enableHapticsOverride => _enableHaptics;

  /// Active visual design language (inherits [MorphThemeData.style] when
  /// omitted in a registered theme).
  MorphUiStyle get style => _style ?? MorphThemeDefaults.style;

  /// Glass rendering effect used when [style] is [MorphUiStyle.cupertino].
  MorphGlassEffect get glassEffect =>
      _glassEffect ?? MorphThemeDefaults.glassEffect;

  /// Whether Cupertino pill/rounded surfaces use continuous superellipse
  /// corners ([ClipRSuperellipse] and [RoundedSuperellipseBorder]).
  bool get useSuperellipse =>
      _useSuperellipse ?? MorphThemeDefaults.useSuperellipse;

  /// Default scroll-linked behavior for [AdaptiveMorphNavScaffold] in narrow
  /// floating-dock mode.
  final MorphNavScrollBehavior scrollBehavior;

  /// Height of the floating pill navigation bar (excluding margins).
  final double barHeight;

  /// Height of the floating pill navigation bar when minimized via
  /// [MorphFloatingNavBar.compact].
  final double compactBarHeight;

  /// Diameter of the optional circular action orb beside the pill bar.
  final double actionButtonSize;

  /// Diameter of the circular action orb when minimized via
  /// [MorphFloatingNavBar.compact].
  final double compactActionButtonSize;

  /// Left/right outer margin around the floating dock row.
  final double horizontalMargin;

  /// Top padding above the floating islands inside the bottom bar slot.
  final double topPadding;

  /// Bottom margin below the floating islands above the safe-area inset.
  final double bottomMargin;

  /// Horizontal gap between the pill dock and the circular action orb.
  final double islandGap;

  /// Gaussian blur radius used for [MorphGlassEffect.blur].
  double get blurSigma => _blurSigma ?? MorphThemeDefaults.blurSigma;

  /// Maximum inward edge lens displacement (in logical pixels) used by
  /// [MorphGlassEffect.shader]. The flat optical center stays undistorted.
  double get shaderRefraction =>
      _shaderRefraction ?? MorphThemeDefaults.shaderRefraction;

  /// Width (in logical pixels) of the curved optical bevel band along the
  /// perimeter of [MorphGlassEffect.shader].
  double get shaderBevelWidth =>
      _shaderBevelWidth ?? MorphThemeDefaults.shaderBevelWidth;

  /// Radius (in logical pixels) of the smooth 17-tap disc frost inside
  /// [MorphGlassEffect.shader].
  double get shaderBlurRadius =>
      _shaderBlurRadius ?? MorphThemeDefaults.shaderBlurRadius;

  /// Subtle RGB chromatic dispersion shift (in logical pixels) confined to the
  /// outer bevel of [MorphGlassEffect.shader].
  double get shaderDispersion =>
      _shaderDispersion ?? MorphThemeDefaults.shaderDispersion;

  /// Directional Fresnel rim highlight intensity (`0.0..1.0`) used by
  /// [MorphGlassEffect.shader].
  double get shaderRimIntensity =>
      _shaderRimIntensity ?? MorphThemeDefaults.shaderRimIntensity;

  /// Luma-preserving backdrop saturation multiplier (`1.0` neutral) used by
  /// [MorphGlassEffect.shader].
  double get shaderSaturation =>
      _shaderSaturation ?? MorphThemeDefaults.shaderSaturation;

  /// Whether pressing or dragging the active indicator in Cupertino shader mode
  /// mounts the on-demand sibling-layer overflowing refractive droplet
  /// (Route B). Falls back to pure-widget overflow (Route A) when disabled,
  /// in blur mode, or on backends without shader filters.
  final bool enableDropletLens;

  /// Spring physics controlling the active indicator pill transition and
  /// release snap animation.
  SpringDescription get indicatorSpring =>
      _indicatorSpring ?? MorphThemeDefaults.defaultSpring;

  /// Whether selection and action interactions trigger haptic feedback.
  bool get enableHaptics => _enableHaptics ?? MorphThemeDefaults.enableHaptics;

  /// Viewport width threshold (in logical pixels) at which
  /// [AdaptiveMorphNavScaffold] switches from the bottom floating dock to a
  /// side [NavigationRail].
  final double railBreakpoint;

  /// Combined height occupied by the floating dock including vertical margins
  /// (excluding the system bottom safe-area inset).
  double get totalDockHeight =>
      (barHeight >= actionButtonSize ? barHeight : actionButtonSize) +
      topPadding +
      bottomMargin;

  /// Returns a resolved [MorphNavThemeData] whose omitted global fields inherit
  /// from [base] while explicit overrides on `this` take precedence.
  MorphNavThemeData resolveWith(MorphThemeData base) {
    return MorphNavThemeData(
      style: _style ?? base.style,
      glassEffect: _glassEffect ?? base.glassEffect,
      useSuperellipse: _useSuperellipse ?? base.useSuperellipse,
      scrollBehavior: scrollBehavior,
      barHeight: barHeight,
      compactBarHeight: compactBarHeight,
      actionButtonSize: actionButtonSize,
      compactActionButtonSize: compactActionButtonSize,
      horizontalMargin: horizontalMargin,
      topPadding: topPadding,
      bottomMargin: bottomMargin,
      islandGap: islandGap,
      blurSigma: _blurSigma ?? base.blurSigma,
      shaderRefraction: _shaderRefraction ?? base.shaderRefraction,
      shaderBevelWidth: _shaderBevelWidth ?? base.shaderBevelWidth,
      shaderBlurRadius: _shaderBlurRadius ?? base.shaderBlurRadius,
      shaderDispersion: _shaderDispersion ?? base.shaderDispersion,
      shaderRimIntensity: _shaderRimIntensity ?? base.shaderRimIntensity,
      shaderSaturation: _shaderSaturation ?? base.shaderSaturation,
      enableDropletLens: enableDropletLens,
      indicatorSpring: _indicatorSpring ?? base.defaultSpring,
      enableHaptics: _enableHaptics ?? base.enableHaptics,
      railBreakpoint: railBreakpoint,
    );
  }

  /// Reads the nearest [MorphNavThemeData] resolved against [MorphThemeData].
  ///
  /// Precedence for global fields:
  /// `MorphNavThemeData` explicit override > `MorphThemeData` > library defaults.
  static MorphNavThemeData of(BuildContext context) {
    final theme = Theme.of(context);
    final root = theme.extension<MorphThemeData>() ?? const MorphThemeData();
    final nav = theme.extension<MorphNavThemeData>();
    if (nav == null) {
      return const MorphNavThemeData().resolveWith(root);
    }
    return nav.resolveWith(root);
  }

  @override
  MorphNavThemeData copyWith({
    MorphUiStyle? style,
    MorphGlassEffect? glassEffect,
    bool? useSuperellipse,
    MorphNavScrollBehavior? scrollBehavior,
    double? barHeight,
    double? compactBarHeight,
    double? actionButtonSize,
    double? compactActionButtonSize,
    double? horizontalMargin,
    double? topPadding,
    double? bottomMargin,
    double? islandGap,
    double? blurSigma,
    double? shaderRefraction,
    double? shaderBevelWidth,
    double? shaderBlurRadius,
    double? shaderDispersion,
    double? shaderRimIntensity,
    double? shaderSaturation,
    bool? enableDropletLens,
    SpringDescription? indicatorSpring,
    bool? enableHaptics,
    double? railBreakpoint,
  }) {
    return MorphNavThemeData(
      style: style ?? _style,
      glassEffect: glassEffect ?? _glassEffect,
      useSuperellipse: useSuperellipse ?? _useSuperellipse,
      scrollBehavior: scrollBehavior ?? this.scrollBehavior,
      barHeight: barHeight ?? this.barHeight,
      compactBarHeight: compactBarHeight ?? this.compactBarHeight,
      actionButtonSize: actionButtonSize ?? this.actionButtonSize,
      compactActionButtonSize:
          compactActionButtonSize ?? this.compactActionButtonSize,
      horizontalMargin: horizontalMargin ?? this.horizontalMargin,
      topPadding: topPadding ?? this.topPadding,
      bottomMargin: bottomMargin ?? this.bottomMargin,
      islandGap: islandGap ?? this.islandGap,
      blurSigma: blurSigma ?? _blurSigma,
      shaderRefraction: shaderRefraction ?? _shaderRefraction,
      shaderBevelWidth: shaderBevelWidth ?? _shaderBevelWidth,
      shaderBlurRadius: shaderBlurRadius ?? _shaderBlurRadius,
      shaderDispersion: shaderDispersion ?? _shaderDispersion,
      shaderRimIntensity: shaderRimIntensity ?? _shaderRimIntensity,
      shaderSaturation: shaderSaturation ?? _shaderSaturation,
      enableDropletLens: enableDropletLens ?? this.enableDropletLens,
      indicatorSpring: indicatorSpring ?? _indicatorSpring,
      enableHaptics: enableHaptics ?? _enableHaptics,
      railBreakpoint: railBreakpoint ?? this.railBreakpoint,
    );
  }

  static double? _lerpNullableDouble(
    double? a,
    double? b,
    double fallback,
    double t,
  ) {
    if (a == null && b == null) return null;
    return lerpDouble(a ?? fallback, b ?? fallback, t);
  }

  @override
  MorphNavThemeData lerp(
    covariant ThemeExtension<MorphNavThemeData>? other,
    double t,
  ) {
    if (other is! MorphNavThemeData) return this;
    if (t == 0.0) return this;
    if (t == 1.0) return other;
    final spring = (_indicatorSpring == null && other._indicatorSpring == null)
        ? null
        : SpringDescription(
            mass: lerpDouble(
                  indicatorSpring.mass,
                  other.indicatorSpring.mass,
                  t,
                ) ??
                indicatorSpring.mass,
            stiffness: lerpDouble(
                  indicatorSpring.stiffness,
                  other.indicatorSpring.stiffness,
                  t,
                ) ??
                indicatorSpring.stiffness,
            damping: lerpDouble(
                  indicatorSpring.damping,
                  other.indicatorSpring.damping,
                  t,
                ) ??
                indicatorSpring.damping,
          );
    return MorphNavThemeData(
      style: (_style == null && other._style == null)
          ? null
          : (t < 0.5 ? style : other.style),
      glassEffect: (_glassEffect == null && other._glassEffect == null)
          ? null
          : (t < 0.5 ? glassEffect : other.glassEffect),
      useSuperellipse:
          (_useSuperellipse == null && other._useSuperellipse == null)
              ? null
              : (t < 0.5 ? useSuperellipse : other.useSuperellipse),
      scrollBehavior: t < 0.5 ? scrollBehavior : other.scrollBehavior,
      barHeight: lerpDouble(barHeight, other.barHeight, t) ?? barHeight,
      compactBarHeight:
          lerpDouble(compactBarHeight, other.compactBarHeight, t) ??
              compactBarHeight,
      actionButtonSize:
          lerpDouble(actionButtonSize, other.actionButtonSize, t) ??
              actionButtonSize,
      compactActionButtonSize: lerpDouble(
            compactActionButtonSize,
            other.compactActionButtonSize,
            t,
          ) ??
          compactActionButtonSize,
      horizontalMargin:
          lerpDouble(horizontalMargin, other.horizontalMargin, t) ??
              horizontalMargin,
      topPadding: lerpDouble(topPadding, other.topPadding, t) ?? topPadding,
      bottomMargin:
          lerpDouble(bottomMargin, other.bottomMargin, t) ?? bottomMargin,
      islandGap: lerpDouble(islandGap, other.islandGap, t) ?? islandGap,
      blurSigma: _lerpNullableDouble(
        _blurSigma,
        other._blurSigma,
        MorphThemeDefaults.blurSigma,
        t,
      ),
      shaderRefraction: _lerpNullableDouble(
        _shaderRefraction,
        other._shaderRefraction,
        MorphThemeDefaults.shaderRefraction,
        t,
      ),
      shaderBevelWidth: _lerpNullableDouble(
        _shaderBevelWidth,
        other._shaderBevelWidth,
        MorphThemeDefaults.shaderBevelWidth,
        t,
      ),
      shaderBlurRadius: _lerpNullableDouble(
        _shaderBlurRadius,
        other._shaderBlurRadius,
        MorphThemeDefaults.shaderBlurRadius,
        t,
      ),
      shaderDispersion: _lerpNullableDouble(
        _shaderDispersion,
        other._shaderDispersion,
        MorphThemeDefaults.shaderDispersion,
        t,
      ),
      shaderRimIntensity: _lerpNullableDouble(
        _shaderRimIntensity,
        other._shaderRimIntensity,
        MorphThemeDefaults.shaderRimIntensity,
        t,
      ),
      shaderSaturation: _lerpNullableDouble(
        _shaderSaturation,
        other._shaderSaturation,
        MorphThemeDefaults.shaderSaturation,
        t,
      ),
      enableDropletLens: t < 0.5 ? enableDropletLens : other.enableDropletLens,
      indicatorSpring: spring,
      enableHaptics: (_enableHaptics == null && other._enableHaptics == null)
          ? null
          : (t < 0.5 ? enableHaptics : other.enableHaptics),
      railBreakpoint:
          lerpDouble(railBreakpoint, other.railBreakpoint, t) ?? railBreakpoint,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorphNavThemeData &&
        other._style == _style &&
        other._glassEffect == _glassEffect &&
        other._useSuperellipse == _useSuperellipse &&
        other.scrollBehavior == scrollBehavior &&
        other.barHeight == barHeight &&
        other.compactBarHeight == compactBarHeight &&
        other.actionButtonSize == actionButtonSize &&
        other.compactActionButtonSize == compactActionButtonSize &&
        other.horizontalMargin == horizontalMargin &&
        other.topPadding == topPadding &&
        other.bottomMargin == bottomMargin &&
        other.islandGap == islandGap &&
        other._blurSigma == _blurSigma &&
        other._shaderRefraction == _shaderRefraction &&
        other._shaderBevelWidth == _shaderBevelWidth &&
        other._shaderBlurRadius == _shaderBlurRadius &&
        other._shaderDispersion == _shaderDispersion &&
        other._shaderRimIntensity == _shaderRimIntensity &&
        other._shaderSaturation == _shaderSaturation &&
        other.enableDropletLens == enableDropletLens &&
        other._indicatorSpring?.mass == _indicatorSpring?.mass &&
        other._indicatorSpring?.stiffness == _indicatorSpring?.stiffness &&
        other._indicatorSpring?.damping == _indicatorSpring?.damping &&
        other._enableHaptics == _enableHaptics &&
        other.railBreakpoint == railBreakpoint;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        _style,
        _glassEffect,
        _useSuperellipse,
        scrollBehavior,
        barHeight,
        compactBarHeight,
        actionButtonSize,
        compactActionButtonSize,
        horizontalMargin,
        topPadding,
        bottomMargin,
        islandGap,
        _blurSigma,
        _shaderRefraction,
        _shaderBevelWidth,
        _shaderBlurRadius,
        _shaderDispersion,
        _shaderRimIntensity,
        _shaderSaturation,
        enableDropletLens,
        _indicatorSpring?.mass,
        _indicatorSpring?.stiffness,
        _indicatorSpring?.damping,
        _enableHaptics,
        railBreakpoint,
      ]);
}
