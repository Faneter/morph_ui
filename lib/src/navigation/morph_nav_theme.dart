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

/// Rendering backend used by [MorphGlassSurface] in [MorphUiStyle.cupertino].
///
/// Designed as an extensible enum so a fragment shader backend can be added
/// later without breaking consumer code.
enum MorphGlassEffect {
  /// Gaussian blur via [BackdropFilter] (automatically grouped when inside
  /// a [BackdropGroup]).
  blur,
}

/// Theme extension configuring the appearance, geometry, physics, and
/// responsive behavior of the `morph_ui` navigation suite.
@immutable
class MorphNavThemeData extends ThemeExtension<MorphNavThemeData> {
  const MorphNavThemeData({
    this.style = MorphUiStyle.material,
    this.glassEffect = MorphGlassEffect.blur,
    this.barHeight = 60.0,
    this.actionButtonSize = 56.0,
    this.horizontalMargin = 12.0,
    this.topPadding = 8.0,
    this.bottomMargin = 10.0,
    this.islandGap = 10.0,
    this.blurSigma = 19.0,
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

  /// Height of the floating pill navigation bar (excluding margins).
  final double barHeight;

  /// Diameter of the optional circular action orb beside the pill bar.
  final double actionButtonSize;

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
    double? barHeight,
    double? actionButtonSize,
    double? horizontalMargin,
    double? topPadding,
    double? bottomMargin,
    double? islandGap,
    double? blurSigma,
    SpringDescription? indicatorSpring,
    bool? enableHaptics,
    double? railBreakpoint,
  }) {
    return MorphNavThemeData(
      style: style ?? this.style,
      glassEffect: glassEffect ?? this.glassEffect,
      barHeight: barHeight ?? this.barHeight,
      actionButtonSize: actionButtonSize ?? this.actionButtonSize,
      horizontalMargin: horizontalMargin ?? this.horizontalMargin,
      topPadding: topPadding ?? this.topPadding,
      bottomMargin: bottomMargin ?? this.bottomMargin,
      islandGap: islandGap ?? this.islandGap,
      blurSigma: blurSigma ?? this.blurSigma,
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
      barHeight: lerpDouble(barHeight, other.barHeight, t) ?? barHeight,
      actionButtonSize:
          lerpDouble(actionButtonSize, other.actionButtonSize, t) ??
              actionButtonSize,
      horizontalMargin:
          lerpDouble(horizontalMargin, other.horizontalMargin, t) ??
              horizontalMargin,
      topPadding: lerpDouble(topPadding, other.topPadding, t) ?? topPadding,
      bottomMargin:
          lerpDouble(bottomMargin, other.bottomMargin, t) ?? bottomMargin,
      islandGap: lerpDouble(islandGap, other.islandGap, t) ?? islandGap,
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t) ?? blurSigma,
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
        other.barHeight == barHeight &&
        other.actionButtonSize == actionButtonSize &&
        other.horizontalMargin == horizontalMargin &&
        other.topPadding == topPadding &&
        other.bottomMargin == bottomMargin &&
        other.islandGap == islandGap &&
        other.blurSigma == blurSigma &&
        other.indicatorSpring.mass == indicatorSpring.mass &&
        other.indicatorSpring.stiffness == indicatorSpring.stiffness &&
        other.indicatorSpring.damping == indicatorSpring.damping &&
        other.enableHaptics == enableHaptics &&
        other.railBreakpoint == railBreakpoint;
  }

  @override
  int get hashCode => Object.hash(
        style,
        glassEffect,
        barHeight,
        actionButtonSize,
        horizontalMargin,
        topPadding,
        bottomMargin,
        islandGap,
        blurSigma,
        indicatorSpring.mass,
        indicatorSpring.stiffness,
        indicatorSpring.damping,
        enableHaptics,
        railBreakpoint,
      );
}

/// Returns whether the resolved UI style is [MorphUiStyle.cupertino].
bool isMorphCupertino(BuildContext context, {MorphUiStyle? override}) {
  final effective = override ?? MorphNavThemeData.of(context).style;
  return effective == MorphUiStyle.cupertino;
}
