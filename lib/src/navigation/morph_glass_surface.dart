import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'morph_nav_theme.dart';

/// Pluggable surface chrome used by [MorphFloatingNavBar] islands.
///
/// - In [MorphUiStyle.cupertino], applies frosted translucency using
///   [BackdropFilter.grouped] when inside a [BackdropGroup] (sharing a single
///   backdrop texture sample across islands), falling back to a standalone
///   [BackdropFilter] otherwise.
/// - In [MorphUiStyle.material], renders an anti-aliased tonal [Material]
///   surface with zero offscreen blur and native ink ripple support.
class MorphGlassSurface extends StatelessWidget {
  const MorphGlassSurface({
    super.key,
    required this.child,
    this.style,
    this.glassEffect,
    this.isCircle = false,
    this.blurSigma,
    this.materialColor,
    this.materialBorderSide,
    this.materialElevation = 3.0,
    this.materialShadowColor,
    this.cupertinoGradientColors,
    this.cupertinoBorderColor,
    this.cupertinoBorderWidth = 0.85,
    this.cupertinoShadows,
    this.borderRadius,
    this.useSuperellipse,
  });

  /// Content rendered inside the surface.
  final Widget child;

  /// Optional design style overriding [MorphNavThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect overriding [MorphNavThemeData.glassEffect].
  final MorphGlassEffect? glassEffect;

  /// Whether the surface is a circle (`CircleBorder` / `ClipOval`) or a
  /// pill/rounded rectangle (`StadiumBorder` / `ClipRRect`).
  final bool isCircle;

  /// Blur sigma override for [MorphGlassEffect.blur].
  final double? blurSigma;

  /// Background color for [MorphUiStyle.material].
  final Color? materialColor;

  /// Border side for [MorphUiStyle.material].
  final BorderSide? materialBorderSide;

  /// Elevation for [MorphUiStyle.material].
  final double materialElevation;

  /// Shadow color for [MorphUiStyle.material].
  final Color? materialShadowColor;

  /// Two-or-more color gradient fill for [MorphUiStyle.cupertino].
  final List<Color>? cupertinoGradientColors;

  /// Hairline highlight border color for [MorphUiStyle.cupertino].
  final Color? cupertinoBorderColor;

  /// Hairline highlight border width for [MorphUiStyle.cupertino].
  final double cupertinoBorderWidth;

  /// Drop shadows applied outside the clipped glass layer.
  final List<BoxShadow>? cupertinoShadows;

  /// Optional corner radius override for pill/rounded shapes.
  final BorderRadius? borderRadius;

  /// Whether Cupertino pill/rounded surfaces use continuous superellipse
  /// corners ([ClipRSuperellipse] and [RoundedSuperellipseBorder]).
  /// Defaults to [MorphNavThemeData.useSuperellipse].
  final bool? useSuperellipse;

  @override
  Widget build(BuildContext context) {
    final navTheme = MorphNavThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);

    if (!isCupertino) {
      final side = materialBorderSide ??
          BorderSide(
            color: cs.outlineVariant.withValues(alpha: 0.45),
            width: 0.8,
          );
      final ShapeBorder shape = isCircle
          ? CircleBorder(side: side)
          : (borderRadius != null
              ? RoundedRectangleBorder(
                  borderRadius: borderRadius!,
                  side: side,
                )
              : StadiumBorder(side: side));
      return Material(
        shape: shape,
        color: materialColor ?? cs.surfaceContainerHigh,
        elevation: materialElevation,
        shadowColor:
            materialShadowColor ?? cs.shadow.withValues(alpha: isDark ? 0.40 : 0.16),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }

    final effectiveSigma = blurSigma ?? navTheme.blurSigma;
    final effectiveRadius = borderRadius ?? BorderRadius.circular(999);
    final gradientColors = cupertinoGradientColors ??
        (isDark
            ? <Color>[
                const Color(0xFF2C2C2E).withValues(alpha: 0.70),
                const Color(0xFF1C1C1E).withValues(alpha: 0.56),
              ]
            : <Color>[
                Colors.white.withValues(alpha: 0.76),
                Colors.white.withValues(alpha: 0.56),
              ]);
    final borderColor = cupertinoBorderColor ??
        Colors.white.withValues(alpha: isDark ? 0.18 : 0.84);
    final shadows = cupertinoShadows ??
        <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.11),
            blurRadius: isCircle ? 18 : 22,
            offset: Offset(0, isCircle ? 6 : 8),
          ),
        ];

    final effectiveEffect = glassEffect ?? navTheme.glassEffect;
    final effectiveUseSuperellipse =
        !isCircle && (useSuperellipse ?? navTheme.useSuperellipse);
    final gradient = LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: gradientColors,
    );

    final Widget decorated = effectiveUseSuperellipse
        ? DecoratedBox(
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
                side: BorderSide(
                  color: borderColor,
                  width: cupertinoBorderWidth,
                ),
              ),
              gradient: gradient,
            ),
            child: child,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: isCircle ? null : effectiveRadius,
              gradient: gradient,
              border: Border.all(
                color: borderColor,
                width: cupertinoBorderWidth,
              ),
            ),
            child: child,
          );

    final Widget filtered;
    switch (effectiveEffect) {
      case MorphGlassEffect.blur:
        final filter = ui.ImageFilter.blur(
          sigmaX: effectiveSigma,
          sigmaY: effectiveSigma,
        );
        final hasGroup = BackdropGroup.of(context) != null;
        filtered = hasGroup
            ? BackdropFilter.grouped(filter: filter, child: decorated)
            : BackdropFilter(filter: filter, child: decorated);
    }

    final Widget clipped = isCircle
        ? ClipOval(child: filtered)
        : (effectiveUseSuperellipse
            ? ClipRSuperellipse(borderRadius: effectiveRadius, child: filtered)
            : ClipRRect(borderRadius: effectiveRadius, child: filtered));

    return DecoratedBox(
      decoration: effectiveUseSuperellipse
          ? ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
              ),
              shadows: shadows,
            )
          : BoxDecoration(
              shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: isCircle ? null : effectiveRadius,
              boxShadow: shadows,
            ),
      child: clipped,
    );
  }
}
