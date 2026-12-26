import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Lightweight dual-style single card surface matching [MorphGroupedSection]
/// and [MorphCollapsibleCard] tokens with zero backdrop blur.
///
/// - In [MorphUiStyle.material], renders a tonal outlined card using
///   [MorphThemeData.cardRadius] (`16dp` default) and native [InkWell] ripple
///   feedback when interactive.
/// - In [MorphUiStyle.cupertino], renders a continuous superellipse card
///   (`12dp` default) with a `0.5dp` hairline border and [MorphPressableScale]
///   tactile feedback when interactive.
///
/// Always places [Material] inside the clipped card surface so nested
/// `ListTile`, `SwitchListTile`, and `InkWell` widgets paint without assertions.
class MorphCard extends StatelessWidget {
  const MorphCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.highlighted = false,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressedScale = 0.985,
    this.semanticLabel,
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Content displayed inside the card.
  final Widget child;

  /// Inner padding surrounding [child].
  final EdgeInsetsGeometry padding;

  /// Outer margin around the card.
  final EdgeInsetsGeometry margin;

  /// Optional background fill overriding the style default.
  final Color? backgroundColor;

  /// Optional border color overriding the style and [highlighted] defaults.
  final Color? borderColor;

  /// Optional corner radius overriding [MorphThemeData.cardRadius].
  final BorderRadius? borderRadius;

  /// Applies subtle primary border emphasis when `true`.
  final bool highlighted;

  /// Optional tap callback. Enables interactive feedback when non-null.
  final VoidCallback? onTap;

  /// Optional long-press callback. Enables interactive feedback when non-null.
  final VoidCallback? onLongPress;

  /// Whether taps and long presses are enabled.
  final bool enabled;

  /// Scale factor applied while pressed in Cupertino mode.
  final double pressedScale;

  /// Optional accessibility label describing the card.
  final String? semanticLabel;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(morphTheme.cardRadius);
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final interactive = enabled && (onTap != null || onLongPress != null);

    final paddedChild =
        padding == EdgeInsets.zero ? child : Padding(padding: padding, child: child);

    Widget card;
    if (!isCupertino) {
      final bg = backgroundColor ?? cs.surfaceContainerLow;
      final sideColor = borderColor ??
          (highlighted
              ? cs.primary.withValues(alpha: 0.45)
              : cs.outlineVariant.withValues(alpha: 0.65));
      final sideWidth = highlighted ? 1.2 : morphTheme.hairlineWidth;

      card = Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: effectiveRadius,
          side: BorderSide(color: sideColor, width: sideWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: interactive
            ? InkWell(
                onTap: onTap != null
                    ? () {
                        if (hapticsEnabled) {
                          HapticFeedback.selectionClick();
                        }
                        onTap!();
                      }
                    : null,
                onLongPress: onLongPress != null
                    ? () {
                        if (hapticsEnabled) {
                          HapticFeedback.lightImpact();
                        }
                        onLongPress!();
                      }
                    : null,
                child: paddedChild,
              )
            : paddedChild,
      );
    } else {
      final bg = backgroundColor ??
          (isDark ? const Color(0xFF1C1C1E) : Colors.white);
      final sideColor = borderColor ??
          (highlighted
              ? cs.primary.withValues(alpha: isDark ? 0.55 : 0.45)
              : cs.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.35));
      final sideWidth = highlighted ? 1.0 : morphTheme.hairlineWidth;
      final hairlineSide = BorderSide(color: sideColor, width: sideWidth);

      final materialSurface = Material(
        color: bg,
        shape: effectiveSuperellipse
            ? RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
                side: hairlineSide,
              )
            : RoundedRectangleBorder(
                borderRadius: effectiveRadius,
                side: hairlineSide,
              ),
        child: paddedChild,
      );

      final clipped = effectiveSuperellipse
          ? ClipRSuperellipse(
              borderRadius: effectiveRadius,
              child: materialSurface,
            )
          : ClipRRect(
              borderRadius: effectiveRadius,
              child: materialSurface,
            );

      card = interactive
          ? MorphPressableScale(
              pressedScale: pressedScale,
              enabled: true,
              enableHaptics: hapticsEnabled,
              useSelectionHaptic: true,
              onPressed: onTap,
              onLongPress: onLongPress,
              child: clipped,
            )
          : clipped;
    }

    if (interactive || semanticLabel != null) {
      card = Semantics(
        button: interactive,
        enabled: enabled,
        label: semanticLabel,
        child: card,
      );
    }

    if (margin == EdgeInsets.zero) {
      return card;
    }
    return Padding(padding: margin, child: card);
  }
}
