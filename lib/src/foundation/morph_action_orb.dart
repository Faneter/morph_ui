import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'morph_glass_surface.dart';
import 'morph_liquid_glass_shader.dart';
import 'morph_pressable_scale.dart';
import 'morph_theme.dart';

/// Visual emphasis level for [MorphActionOrb].
enum MorphActionOrbProminence {
  /// High-emphasis primary CTA orb:
  /// - Cupertino: saturated `colorScheme.primary` gradient orb with
  ///   `colorScheme.onPrimary` icon and soft colored glow.
  /// - Material: `colorScheme.primaryContainer` surface with
  ///   `colorScheme.onPrimaryContainer` icon and elevation 3.
  primary,

  /// Contextual tonal orb matching floating glass chrome:
  /// - Cupertino: frosted white glass in light mode and tinted primary glass
  ///   in dark mode.
  /// - Material: `colorScheme.secondaryContainer` surface with subtle outline
  ///   and lower elevation.
  tonal,
}

/// Dual-style circular action island primitive combining [MorphGlassSurface],
/// [MorphPressableScale], animated icon/spinner transitions, tooltip, and
/// accessibility semantics.
class MorphActionOrb extends StatelessWidget {
  const MorphActionOrb({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.semanticLabel,
    this.loading = false,
    this.enabled = true,
    this.prominence = MorphActionOrbProminence.tonal,
    this.child,
    this.size = 56.0,
    this.iconSize = 25.0,
    this.loadingIndicatorSize = 22.0,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.blurSigma,
    this.shaderRefraction,
    this.shaderBevelWidth,
    this.shaderBlurRadius,
    this.shaderDispersion,
    this.shaderRimIntensity,
    this.shaderSaturation,
    this.enableHaptics,
  });

  /// Icon displayed when [loading] is false and [child] is null.
  final IconData icon;

  /// Tooltip displayed on hover or long-press (also default semantic label).
  final String tooltip;

  /// Callback invoked on tap. Passing `null` disables interaction.
  final VoidCallback? onPressed;

  /// Optional accessibility label overriding [tooltip].
  final String? semanticLabel;

  /// When true, renders a progress indicator and blocks taps.
  final bool loading;

  /// When false, renders the disabled appearance and blocks taps.
  final bool enabled;

  /// Visual weight of the orb.
  final MorphActionOrbProminence prominence;

  /// Optional custom widget replacing [icon] when [loading] is false.
  final Widget? child;

  /// Outer diameter of the circular orb.
  final double size;

  /// Size of [icon].
  final double iconSize;

  /// Diameter of the loading progress spinner.
  final double loadingIndicatorSize;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override taking precedence over
  /// [MorphThemeData.glassEffect].
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse toggle forwarded to [MorphGlassSurface].
  final bool? useSuperellipse;

  /// Optional blur sigma forwarded to [MorphGlassSurface].
  final double? blurSigma;

  /// Optional shader refraction override forwarded to [MorphGlassSurface].
  final double? shaderRefraction;

  /// Optional shader bevel width override forwarded to [MorphGlassSurface].
  final double? shaderBevelWidth;

  /// Optional shader blur radius override forwarded to [MorphGlassSurface].
  final double? shaderBlurRadius;

  /// Optional shader dispersion override forwarded to [MorphGlassSurface].
  final double? shaderDispersion;

  /// Optional shader rim intensity override forwarded to [MorphGlassSurface].
  final double? shaderRimIntensity;

  /// Optional shader saturation override forwarded to [MorphGlassSurface].
  final double? shaderSaturation;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether the orb can currently be activated.
  bool get isInteractive => enabled && !loading && onPressed != null;

  /// Builds the shared animated icon/spinner/custom glyph switcher used by both
  /// [MorphActionOrb] and navigation rail leading actions.
  static Widget buildAnimatedGlyph({
    required IconData icon,
    required Color iconColor,
    required bool enabled,
    required bool loading,
    required bool disableAnimations,
    Widget? customChild,
    double iconSize = 25.0,
    double loadingIndicatorSize = 22.0,
    double loadingStrokeWidth = 2.2,
    String loadingKey = 'morph_action_loading',
    String customKey = 'morph_action_custom',
  }) {
    final Widget glyph;
    if (loading) {
      glyph = SizedBox(
        key: ValueKey<String>(loadingKey),
        width: loadingIndicatorSize,
        height: loadingIndicatorSize,
        child: CircularProgressIndicator(
          strokeWidth: loadingStrokeWidth,
          color: iconColor,
        ),
      );
    } else if (customChild != null) {
      glyph = KeyedSubtree(
        key: ValueKey<String>(customKey),
        child: customChild,
      );
    } else {
      glyph = Icon(
        icon,
        key: ValueKey<Object>(icon),
        size: iconSize,
        color: enabled ? iconColor : iconColor.withValues(alpha: 0.38),
      );
    }

    return AnimatedSwitcher(
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.80, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: glyph,
    );
  }

  void _handleMaterialTap(bool hapticsEnabled) {
    if (!isInteractive) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveEffect = glassEffect ?? morphTheme.glassEffect;
    final usingLiquidShader = isCupertino &&
        effectiveEffect == MorphGlassEffect.shader &&
        MorphLiquidGlassShader.isSupported &&
        MorphLiquidGlassShader.isLoaded;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final interactive = isInteractive;
    final isPrimary = prominence == MorphActionOrbProminence.primary;

    final Color iconColor;
    final List<Color> cupertinoGradient;
    final Color cupertinoBorder;
    final List<BoxShadow> cupertinoShadows;
    final Color materialBg;
    final BorderSide materialSide;
    final double materialElevation;
    final Color materialShadow;

    if (isPrimary) {
      iconColor = isCupertino ? cs.onPrimary : cs.onPrimaryContainer;
      cupertinoGradient = <Color>[
        cs.primary.withValues(alpha: enabled ? 0.84 : 0.42),
        cs.primary.withValues(alpha: enabled ? 0.72 : 0.30),
      ];
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.34 : 0.46);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: cs.primary.withValues(alpha: isDark ? 0.40 : 0.24),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ];
      materialBg = enabled ? cs.primaryContainer : cs.surfaceContainerHigh;
      materialSide = BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.40),
        width: 0.5,
      );
      materialElevation = enabled ? 3.0 : 0.0;
      materialShadow = cs.shadow.withValues(alpha: isDark ? 0.42 : 0.18);
    } else {
      iconColor = isCupertino
          ? (isDark ? Colors.white : cs.primary)
          : cs.onSecondaryContainer;
      cupertinoGradient = usingLiquidShader
          ? (isDark
              ? <Color>[
                  cs.primary.withValues(alpha: enabled ? 0.44 : 0.22),
                  cs.primary.withValues(alpha: enabled ? 0.26 : 0.14),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.16),
                ])
          : (isDark
              ? <Color>[
                  cs.primary.withValues(alpha: enabled ? 0.56 : 0.30),
                  cs.primary.withValues(alpha: enabled ? 0.40 : 0.22),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.52),
                  Colors.white.withValues(alpha: 0.38),
                ]);
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.26 : 0.78);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ];
      materialBg = enabled ? cs.secondaryContainer : cs.surfaceContainerHigh;
      materialSide = BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.45),
        width: 0.6,
      );
      materialElevation = enabled ? 2.0 : 0.0;
      materialShadow = cs.shadow.withValues(alpha: isDark ? 0.35 : 0.15);
    }

    final animatedGlyph = buildAnimatedGlyph(
      icon: icon,
      iconColor: iconColor,
      enabled: enabled,
      loading: loading,
      disableAnimations: disableAnimations,
      customChild: child,
      iconSize: iconSize,
      loadingIndicatorSize: loadingIndicatorSize,
    );

    final Widget orbChild = isCupertino
        ? Center(child: animatedGlyph)
        : Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap:
                  interactive ? () => _handleMaterialTap(hapticsEnabled) : null,
              child: Center(child: animatedGlyph),
            ),
          );

    final Widget surface = SizedBox(
      width: size,
      height: size,
      child: MorphGlassSurface(
        style: style,
        glassEffect: glassEffect,
        useSuperellipse: useSuperellipse,
        blurSigma: blurSigma,
        shaderRefraction: shaderRefraction,
        shaderBevelWidth: shaderBevelWidth,
        shaderBlurRadius: shaderBlurRadius,
        shaderDispersion: shaderDispersion,
        shaderRimIntensity: shaderRimIntensity,
        shaderSaturation: shaderSaturation,
        isCircle: true,
        suppressShaderRim: isPrimary,
        materialColor: materialBg,
        materialBorderSide: materialSide,
        materialElevation: materialElevation,
        materialShadowColor: materialShadow,
        cupertinoGradientColors: cupertinoGradient,
        cupertinoBorderColor: cupertinoBorder,
        cupertinoShadows: cupertinoShadows,
        child: orbChild,
      ),
    );

    final Widget wrapped = isCupertino
        ? MorphPressableScale(
            enabled: interactive,
            enableHaptics: hapticsEnabled,
            onPressed: onPressed,
            child: surface,
          )
        : surface;

    return Semantics(
      button: true,
      enabled: interactive,
      label: semanticLabel ?? tooltip,
      child: Tooltip(
        message: tooltip,
        child: wrapped,
      ),
    );
  }
}
