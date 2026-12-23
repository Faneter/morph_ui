import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_action_orb.dart';
import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Visual emphasis level for [MorphActionButton].
enum MorphActionButtonProminence {
  /// High-emphasis primary action button.
  primary,

  /// Contextual tonal button matching floating chrome.
  tonal,

  /// Low-emphasis subtle button for secondary actions.
  subtle,
}

/// Outer contour shape for [MorphActionButton].
enum MorphActionButtonShape {
  /// Circular icon button (delegates to [MorphActionOrb] for icon-only
  /// `primary` / `tonal` buttons).
  circle,

  /// Capsule/stadium button supporting text labels and optional leading icons.
  capsule,
}

/// Size preset for [MorphActionButton].
enum MorphActionButtonSize {
  /// Compact button suited for headers, sheets, and inline toolbars.
  small,

  /// Standard balanced action button.
  medium,

  /// Prominent action button matching floating navigation orb sizing.
  large,
}

/// Dual-style action button supporting `primary`, `tonal`, and `subtle`
/// prominence levels in `circle` or `capsule` shapes.
class MorphActionButton extends StatelessWidget {
  const MorphActionButton({
    super.key,
    this.icon,
    this.label,
    this.child,
    required this.onPressed,
    this.tooltip,
    this.semanticLabel,
    this.prominence = MorphActionButtonProminence.tonal,
    this.shape,
    this.size = MorphActionButtonSize.medium,
    this.loading = false,
    this.enabled = true,
    this.expand = false,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.blurSigma,
    this.enableHaptics,
  }) : assert(
          icon != null || label != null || child != null,
          'At least one of icon, label, or child must be provided.',
        );

  /// Optional leading icon (or centered icon in circular mode).
  final IconData? icon;

  /// Optional text label (switches default [shape] to
  /// [MorphActionButtonShape.capsule]).
  final String? label;

  /// Optional custom glyph widget replacing [icon] when [loading] is `false`.
  final Widget? child;

  /// Callback invoked on tap. Passing `null` disables interaction.
  final VoidCallback? onPressed;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip] and [label].
  final String? semanticLabel;

  /// Visual weight of the button.
  final MorphActionButtonProminence prominence;

  /// Optional outer shape overriding the default (`capsule` when [label] is
  /// provided, otherwise `circle`).
  final MorphActionButtonShape? shape;

  /// Density preset controlling height/diameter, icon, font, and padding.
  final MorphActionButtonSize size;

  /// When `true`, displays a loading spinner and blocks taps.
  final bool loading;

  /// When `false`, displays the disabled state and blocks taps.
  final bool enabled;

  /// Expands capsule width to fill parent constraints when `true`.
  final bool expand;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface].
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse corner override forwarded to [MorphGlassSurface].
  final bool? useSuperellipse;

  /// Optional blur sigma override forwarded to [MorphGlassSurface].
  final double? blurSigma;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether the button can currently be activated.
  bool get isInteractive => enabled && !loading && onPressed != null;

  MorphActionButtonShape get _effectiveShape =>
      shape ??
      (label != null
          ? MorphActionButtonShape.capsule
          : MorphActionButtonShape.circle);

  ({
    double circleSize,
    double capsuleHeight,
    double iconSize,
    double spinnerSize,
    double fontSize,
    double hPad,
  }) get _metrics => switch (size) {
        MorphActionButtonSize.small => (
            circleSize: 36.0,
            capsuleHeight: 34.0,
            iconSize: 18.0,
            spinnerSize: 16.0,
            fontSize: 13.0,
            hPad: 12.0,
          ),
        MorphActionButtonSize.medium => (
            circleSize: 44.0,
            capsuleHeight: 42.0,
            iconSize: 20.0,
            spinnerSize: 18.0,
            fontSize: 14.0,
            hPad: 16.0,
          ),
        MorphActionButtonSize.large => (
            circleSize: 56.0,
            capsuleHeight: 50.0,
            iconSize: 24.0,
            spinnerSize: 22.0,
            fontSize: 15.0,
            hPad: 20.0,
          ),
      };

  void _handleMaterialTap(bool hapticsEnabled) {
    if (!isInteractive) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveShape = _effectiveShape;
    final metrics = _metrics;

    // Delegate icon-only primary/tonal circles directly to foundation MorphActionOrb.
    if (effectiveShape == MorphActionButtonShape.circle &&
        (prominence == MorphActionButtonProminence.primary ||
            prominence == MorphActionButtonProminence.tonal) &&
        label == null &&
        icon != null) {
      return MorphActionOrb(
        icon: icon!,
        tooltip: tooltip ?? semanticLabel ?? '',
        semanticLabel: semanticLabel ?? tooltip,
        onPressed: onPressed,
        loading: loading,
        enabled: enabled,
        prominence: prominence == MorphActionButtonProminence.primary
            ? MorphActionOrbProminence.primary
            : MorphActionOrbProminence.tonal,
        size: metrics.circleSize,
        iconSize: metrics.iconSize,
        loadingIndicatorSize: metrics.spinnerSize,
        style: style,
        glassEffect: glassEffect,
        useSuperellipse: useSuperellipse,
        blurSigma: blurSigma,
        enableHaptics: enableHaptics,
        child: child,
      );
    }

    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final interactive = isInteractive;
    final isCircle = effectiveShape == MorphActionButtonShape.circle;

    final Color fgColor;
    final List<Color> cupertinoGradient;
    final Color cupertinoBorder;
    final List<BoxShadow> cupertinoShadows;
    final Color materialBg;
    final BorderSide materialSide;
    final double materialElevation;
    final Color materialShadow;

    switch (prominence) {
      case MorphActionButtonProminence.primary:
        fgColor = isCupertino ? cs.onPrimary : cs.onPrimaryContainer;
        cupertinoGradient = <Color>[
          cs.primary.withValues(alpha: enabled ? 0.86 : 0.42),
          cs.primary.withValues(alpha: enabled ? 0.74 : 0.30),
        ];
        cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.34 : 0.46);
        cupertinoShadows = <BoxShadow>[
          BoxShadow(
            color: cs.primary.withValues(alpha: isDark ? 0.38 : 0.22),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ];
        materialBg = enabled ? cs.primaryContainer : cs.surfaceContainerHigh;
        materialSide = BorderSide(
          color: cs.outlineVariant.withValues(alpha: 0.40),
          width: 0.5,
        );
        materialElevation = enabled ? 3.0 : 0.0;
        materialShadow = cs.shadow.withValues(alpha: isDark ? 0.40 : 0.16);
      case MorphActionButtonProminence.tonal:
        fgColor = isCupertino
            ? (isDark ? Colors.white : cs.primary)
            : cs.onSecondaryContainer;
        cupertinoGradient = isDark
            ? <Color>[
                cs.primary.withValues(alpha: enabled ? 0.52 : 0.26),
                cs.primary.withValues(alpha: enabled ? 0.36 : 0.18),
              ]
            : <Color>[
                Colors.white.withValues(alpha: 0.58),
                Colors.white.withValues(alpha: 0.40),
              ];
        cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.26 : 0.78);
        cupertinoShadows = <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ];
        materialBg = enabled ? cs.secondaryContainer : cs.surfaceContainerHigh;
        materialSide = BorderSide(
          color: cs.outlineVariant.withValues(alpha: 0.45),
          width: 0.6,
        );
        materialElevation = enabled ? 2.0 : 0.0;
        materialShadow = cs.shadow.withValues(alpha: isDark ? 0.32 : 0.14);
      case MorphActionButtonProminence.subtle:
        fgColor = cs.onSurface;
        cupertinoGradient = isDark
            ? <Color>[
                Colors.white.withValues(alpha: enabled ? 0.14 : 0.08),
                Colors.white.withValues(alpha: enabled ? 0.08 : 0.04),
              ]
            : <Color>[
                Colors.white.withValues(alpha: enabled ? 0.62 : 0.38),
                Colors.white.withValues(alpha: enabled ? 0.42 : 0.24),
              ];
        cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.18 : 0.65);
        cupertinoShadows = <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ];
        materialBg = enabled ? cs.surfaceContainerHigh : cs.surfaceContainer;
        materialSide = BorderSide(
          color: cs.outlineVariant.withValues(alpha: enabled ? 0.70 : 0.35),
          width: morphTheme.hairlineWidth,
        );
        materialElevation = 0.0;
        materialShadow = Colors.transparent;
    }

    final effectiveFg = enabled ? fgColor : fgColor.withValues(alpha: 0.38);
    final hasGlyph = icon != null || child != null || loading;
    final Widget? glyph = hasGlyph
        ? MorphActionOrb.buildAnimatedGlyph(
            icon: icon ?? Icons.circle,
            iconColor: fgColor,
            enabled: enabled,
            loading: loading,
            disableAnimations: disableAnimations,
            customChild: child,
            iconSize: metrics.iconSize,
            loadingIndicatorSize: metrics.spinnerSize,
            loadingStrokeWidth: 2.0,
          )
        : null;

    final effectiveLabel = semanticLabel ?? tooltip ?? label;
    final hasExplicitLabelOverride =
        label != null && (semanticLabel != null || (tooltip != null && tooltip!.isNotEmpty));

    final Widget innerContent;
    if (isCircle || label == null) {
      innerContent = Center(
        child: glyph ?? const SizedBox.shrink(),
      );
    } else {
      final labelWidget = Text(
        label!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        style: TextStyle(
          fontFamily: theme.textTheme.labelLarge?.fontFamily,
          fontSize: metrics.fontSize,
          fontWeight: FontWeight.w600,
          color: effectiveFg,
        ),
      );
      innerContent = Padding(
        padding: EdgeInsets.symmetric(horizontal: metrics.hPad),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (glyph != null) ...<Widget>[
              glyph,
              const SizedBox(width: 8),
            ],
            Flexible(
              child: hasExplicitLabelOverride
                  ? ExcludeSemantics(child: labelWidget)
                  : labelWidget,
            ),
          ],
        ),
      );
    }

    final ShapeBorder inkBorder = isCircle
        ? const CircleBorder()
        : const StadiumBorder();

    final Widget surfaceChild = isCupertino
        ? innerContent
        : Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: inkBorder,
              onTap:
                  interactive ? () => _handleMaterialTap(hapticsEnabled) : null,
              child: innerContent,
            ),
          );

    final pillBorderRadius =
        isCircle ? null : BorderRadius.circular(morphTheme.pillRadius);

    final Widget sizedSurface = SizedBox(
      width: isCircle
          ? metrics.circleSize
          : (expand ? double.infinity : null),
      height: isCircle ? metrics.circleSize : metrics.capsuleHeight,
      child: MorphGlassSurface(
        style: style,
        glassEffect: glassEffect,
        useSuperellipse: useSuperellipse,
        blurSigma: blurSigma,
        isCircle: isCircle,
        borderRadius: pillBorderRadius,
        suppressShaderRim: prominence == MorphActionButtonProminence.primary,
        materialColor: materialBg,
        materialBorderSide: materialSide,
        materialElevation: materialElevation,
        materialShadowColor: materialShadow,
        cupertinoGradientColors: cupertinoGradient,
        cupertinoBorderColor: cupertinoBorder,
        cupertinoBorderWidth: morphTheme.hairlineWidth,
        cupertinoShadows: cupertinoShadows,
        child: surfaceChild,
      ),
    );

    final Widget wrapped = isCupertino
        ? MorphPressableScale(
            enabled: interactive,
            enableHaptics: hapticsEnabled,
            onPressed: onPressed,
            child: sizedSurface,
          )
        : sizedSurface;

    final semantics = Semantics(
      button: true,
      enabled: interactive,
      label: effectiveLabel,
      child: wrapped,
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: semantics);
    }
    return semantics;
  }
}
