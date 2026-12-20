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
@immutable
class MorphNavThemeData extends ThemeExtension<MorphNavThemeData> {
  const MorphNavThemeData({
    this.style = MorphUiStyle.material,
    this.glassEffect = MorphGlassEffect.blur,
    this.useSuperellipse = true,
    this.scrollBehavior = MorphNavScrollBehavior.none,
    this.barHeight = 60.0,
    this.compactBarHeight = 48.0,
    this.actionButtonSize = 56.0,
    this.compactActionButtonSize = 48.0,
    this.horizontalMargin = 12.0,
    this.topPadding = 8.0,
    this.bottomMargin = 10.0,
    this.islandGap = 10.0,
    this.blurSigma = 15.0,
    this.shaderRefraction = 8.5,
    this.shaderBevelWidth = 14.0,
    this.shaderBlurRadius = 3.0,
    this.shaderDispersion = 0.7,
    this.shaderRimIntensity = 0.42,
    this.shaderSaturation = 1.24,
    this.enableDropletLens = true,
    this.indicatorSpring = const SpringDescription(
      mass: 1.0,
      stiffness: 420.0,
      damping: 32.0,
    ),
    this.enableHaptics = true,
    this.railBreakpoint = 600.0,
  });

  /// Active visual design language.
  final MorphUiStyle style;

  /// Glass rendering effect used when [style] is [MorphUiStyle.cupertino].
  final MorphGlassEffect glassEffect;

  /// Whether Cupertino pill/rounded surfaces use continuous superellipse
  /// corners ([ClipRSuperellipse] and [RoundedSuperellipseBorder]).
  final bool useSuperellipse;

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

  /// Whether pressing or dragging the active indicator in Cupertino shader mode
  /// mounts the on-demand sibling-layer overflowing refractive droplet
  /// (Route B). Falls back to pure-widget overflow (Route A) when disabled,
  /// in blur mode, or on backends without shader filters.
  final bool enableDropletLens;

  /// Spring physics controlling the active indicator pill transition and
  /// release snap animation.
  final SpringDescription indicatorSpring;

  /// Whether selection and action interactions trigger haptic feedback.
  final bool enableHaptics;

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

  /// Reads the nearest [MorphNavThemeData] from [Theme], falling back to the
  /// default [MorphNavThemeData].
  static MorphNavThemeData of(BuildContext context) {
    return Theme.of(context).extension<MorphNavThemeData>() ??
        const MorphNavThemeData();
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
      style: style ?? this.style,
      glassEffect: glassEffect ?? this.glassEffect,
      useSuperellipse: useSuperellipse ?? this.useSuperellipse,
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
      blurSigma: blurSigma ?? this.blurSigma,
      shaderRefraction: shaderRefraction ?? this.shaderRefraction,
      shaderBevelWidth: shaderBevelWidth ?? this.shaderBevelWidth,
      shaderBlurRadius: shaderBlurRadius ?? this.shaderBlurRadius,
      shaderDispersion: shaderDispersion ?? this.shaderDispersion,
      shaderRimIntensity: shaderRimIntensity ?? this.shaderRimIntensity,
      shaderSaturation: shaderSaturation ?? this.shaderSaturation,
      enableDropletLens: enableDropletLens ?? this.enableDropletLens,
      indicatorSpring: indicatorSpring ?? this.indicatorSpring,
      enableHaptics: enableHaptics ?? this.enableHaptics,
      railBreakpoint: railBreakpoint ?? this.railBreakpoint,
    );
  }

  @override
  MorphNavThemeData lerp(
    covariant ThemeExtension<MorphNavThemeData>? other,
    double t,
  ) {
    if (other is! MorphNavThemeData) return this;
    return MorphNavThemeData(
      style: t < 0.5 ? style : other.style,
      glassEffect: t < 0.5 ? glassEffect : other.glassEffect,
      useSuperellipse: t < 0.5 ? useSuperellipse : other.useSuperellipse,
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
      enableDropletLens: t < 0.5 ? enableDropletLens : other.enableDropletLens,
      indicatorSpring: SpringDescription(
        mass: lerpDouble(indicatorSpring.mass, other.indicatorSpring.mass, t) ??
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
      ),
      enableHaptics: t < 0.5 ? enableHaptics : other.enableHaptics,
      railBreakpoint:
          lerpDouble(railBreakpoint, other.railBreakpoint, t) ?? railBreakpoint,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorphNavThemeData &&
        other.style == style &&
        other.glassEffect == glassEffect &&
        other.useSuperellipse == useSuperellipse &&
        other.scrollBehavior == scrollBehavior &&
        other.barHeight == barHeight &&
        other.compactBarHeight == compactBarHeight &&
        other.actionButtonSize == actionButtonSize &&
        other.compactActionButtonSize == compactActionButtonSize &&
        other.horizontalMargin == horizontalMargin &&
        other.topPadding == topPadding &&
        other.bottomMargin == bottomMargin &&
        other.islandGap == islandGap &&
        other.blurSigma == blurSigma &&
        other.shaderRefraction == shaderRefraction &&
        other.shaderBevelWidth == shaderBevelWidth &&
        other.shaderBlurRadius == shaderBlurRadius &&
        other.shaderDispersion == shaderDispersion &&
        other.shaderRimIntensity == shaderRimIntensity &&
        other.shaderSaturation == shaderSaturation &&
        other.enableDropletLens == enableDropletLens &&
        other.indicatorSpring.mass == indicatorSpring.mass &&
        other.indicatorSpring.stiffness == indicatorSpring.stiffness &&
        other.indicatorSpring.damping == indicatorSpring.damping &&
        other.enableHaptics == enableHaptics &&
        other.railBreakpoint == railBreakpoint;
  }

  @override
  int get hashCode => Object.hashAll(<Object>[
        style,
        glassEffect,
        useSuperellipse,
        scrollBehavior,
        barHeight,
        compactBarHeight,
        actionButtonSize,
        compactActionButtonSize,
        horizontalMargin,
        topPadding,
        bottomMargin,
        islandGap,
        blurSigma,
        shaderRefraction,
        shaderBevelWidth,
        shaderBlurRadius,
        shaderDispersion,
        shaderRimIntensity,
        shaderSaturation,
        enableDropletLens,
        indicatorSpring.mass,
        indicatorSpring.stiffness,
        indicatorSpring.damping,
        enableHaptics,
        railBreakpoint,
      ]);
}

/// Returns whether the resolved UI style is [MorphUiStyle.cupertino].
bool isMorphCupertino(BuildContext context, {MorphUiStyle? override}) {
  final effective = override ?? MorphNavThemeData.of(context).style;
  return effective == MorphUiStyle.cupertino;
}
