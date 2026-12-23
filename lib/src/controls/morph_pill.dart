import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Semantic color tone for [MorphPill] and [MorphStatusPill].
enum MorphPillTone {
  /// Low-emphasis neutral badge.
  neutral,

  /// Accent/primary badge tied to [ColorScheme.primaryContainer].
  primary,

  /// Informational tone.
  info,

  /// Positive / synced / active tone.
  success,

  /// Pending / cautionary tone.
  warning,

  /// Error / conflict / destructive tone.
  error,
}

/// Density preset for [MorphPill] and [MorphStatusPill].
enum MorphPillSize {
  /// Tight inline badge suited for cards and dense rows.
  compact,

  /// Standard capsule badge suited for headers and status indicators.
  regular,
}

typedef _PillPalette = ({Color bg, Color fg, Color border, Color dot});

_PillPalette _resolveTonePalette(
  ColorScheme cs,
  bool isDark,
  MorphPillTone tone,
) {
  switch (tone) {
    case MorphPillTone.neutral:
      return (
        bg: cs.surfaceContainerHigh,
        fg: cs.onSurfaceVariant,
        border: cs.outlineVariant,
        dot: cs.outline,
      );
    case MorphPillTone.primary:
      return (
        bg: cs.primaryContainer,
        fg: cs.onPrimaryContainer,
        border: cs.primary.withValues(alpha: isDark ? 0.40 : 0.25),
        dot: cs.primary,
      );
    case MorphPillTone.info:
      final fg = isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
      final bg = isDark ? const Color(0x332563EB) : const Color(0x1F2563EB);
      return (
        bg: bg,
        fg: fg,
        border: fg.withValues(alpha: isDark ? 0.35 : 0.24),
        dot: fg,
      );
    case MorphPillTone.success:
      final fg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
      final bg = isDark ? const Color(0x3316A34A) : const Color(0x1F16A34A);
      return (
        bg: bg,
        fg: fg,
        border: fg.withValues(alpha: isDark ? 0.35 : 0.24),
        dot: fg,
      );
    case MorphPillTone.warning:
      final fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
      final bg = isDark ? const Color(0x33D97706) : const Color(0x22D97706);
      return (
        bg: bg,
        fg: fg,
        border: fg.withValues(alpha: isDark ? 0.35 : 0.24),
        dot: fg,
      );
    case MorphPillTone.error:
      return (
        bg: cs.errorContainer,
        fg: cs.onErrorContainer,
        border: cs.error.withValues(alpha: isDark ? 0.40 : 0.25),
        dot: cs.error,
      );
  }
}

/// Dual-style capsule badge/tag with optional leading dot, icon, custom
/// leading/trailing widgets, glass mode in Cupertino, and tap feedback.
class MorphPill extends StatelessWidget {
  const MorphPill({
    super.key,
    required this.label,
    this.leading,
    this.icon,
    this.trailing,
    this.showDot = false,
    this.dotColor,
    this.tone = MorphPillTone.neutral,
    this.size = MorphPillSize.regular,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.showBorder,
    this.useGlass = false,
    this.maxWidth,
    this.padding,
    this.textStyle,
    this.tabularFigures = false,
    this.onTap,
    this.tooltip,
    this.semanticLabel,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Primary concise text displayed inside the pill.
  final String label;

  /// Custom leading widget taking precedence over [showDot] and [icon].
  final Widget? leading;

  /// Optional leading icon rendered when [leading] is `null` and [showDot] is `false`.
  final IconData? icon;

  /// Optional trailing widget rendered after [label].
  final Widget? trailing;

  /// Displays a compact circular indicator dot when [leading] is `null`.
  final bool showDot;

  /// Optional override color for the leading status dot.
  final Color? dotColor;

  /// Semantic palette controlling default fill, text, border, and dot colors.
  final MorphPillTone tone;

  /// Density preset controlling padding, font size, icon size, and dot size.
  final MorphPillSize size;

  /// Optional fill color overriding the [tone] background.
  final Color? backgroundColor;

  /// Optional foreground color overriding the [tone] text/icon color.
  final Color? foregroundColor;

  /// Optional hairline border color overriding the [tone] border.
  final Color? borderColor;

  /// Whether a hairline border is drawn. Defaults to `true` for
  /// [MorphPillTone.neutral] or when [borderColor] is explicitly provided.
  final bool? showBorder;

  /// Uses [MorphGlassSurface] in [MorphUiStyle.cupertino]. Ignored in Material mode.
  final bool useGlass;

  /// Optional maximum width constraint triggering ellipsis overflow on [label].
  final double? maxWidth;

  /// Optional padding overriding the [size] default.
  final EdgeInsetsGeometry? padding;

  /// Optional text style merged with the resolved foreground color and features.
  final TextStyle? textStyle;

  /// Enables tabular numerals (`FontFeature.tabularFigures`) when `true`.
  final bool tabularFigures;

  /// Optional tap callback making the pill interactive.
  final VoidCallback? onTap;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface] when
  /// [useGlass] is `true`.
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  void _handleMaterialTap(bool hapticsEnabled) {
    final callback = onTap;
    if (callback == null) return;
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;

    final palette = _resolveTonePalette(cs, isDark, tone);
    final resolvedBg = backgroundColor ?? palette.bg;
    final resolvedFg = foregroundColor ?? palette.fg;
    final resolvedBorder = borderColor ?? palette.border;
    final resolvedDot = dotColor ?? palette.dot;
    final drawBorder =
        showBorder ?? (borderColor != null || tone == MorphPillTone.neutral);

    final isCompact = size == MorphPillSize.compact;
    final effectivePadding = padding ??
        (isCompact
            ? const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5)
            : const EdgeInsets.symmetric(horizontal: 10, vertical: 5));
    final fontSize = isCompact ? 10.5 : 11.5;
    final iconSize = isCompact ? 12.0 : 14.0;
    final dotSize = isCompact ? 5.5 : 6.5;
    final gap = isCompact ? 4.0 : 5.0;

    final Widget? effectiveLeading;
    if (leading != null) {
      effectiveLeading = leading;
    } else if (showDot) {
      effectiveLeading = Container(
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: resolvedDot,
          shape: BoxShape.circle,
        ),
      );
    } else if (icon != null) {
      effectiveLeading = Icon(icon, size: iconSize, color: resolvedFg);
    } else {
      effectiveLeading = null;
    }

    final baseStyle = TextStyle(
      fontFamily: theme.textTheme.labelSmall?.fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.15,
      color: resolvedFg,
      fontFeatures: tabularFigures
          ? const <FontFeature>[FontFeature.tabularFigures()]
          : null,
    );
    final effectiveTextStyle =
        textStyle != null ? baseStyle.merge(textStyle) : baseStyle;

    final Widget rowContent = Padding(
      padding: effectivePadding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (effectiveLeading != null) ...<Widget>[
            effectiveLeading,
            SizedBox(width: gap),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: effectiveTextStyle,
            ),
          ),
          if (trailing != null) ...<Widget>[
            SizedBox(width: gap),
            trailing!,
          ],
        ],
      ),
    );

    final pillBorderRadius = BorderRadius.circular(morphTheme.pillRadius);
    final interactive = onTap != null;

    Widget surface;
    if (!isCupertino) {
      final side = drawBorder
          ? BorderSide(color: resolvedBorder, width: morphTheme.hairlineWidth)
          : BorderSide.none;
      surface = Material(
        color: resolvedBg,
        shape: StadiumBorder(side: side),
        clipBehavior: Clip.antiAlias,
        child: interactive
            ? InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _handleMaterialTap(hapticsEnabled),
                child: rowContent,
              )
            : rowContent,
      );
    } else if (useGlass) {
      final glassSurface = MorphGlassSurface(
        style: MorphUiStyle.cupertino,
        glassEffect: glassEffect,
        useSuperellipse: effectiveSuperellipse,
        borderRadius: pillBorderRadius,
        cupertinoGradientColors: <Color>[
          resolvedBg.withValues(alpha: isDark ? 0.56 : 0.70),
          resolvedBg.withValues(alpha: isDark ? 0.40 : 0.52),
        ],
        cupertinoBorderColor: drawBorder
            ? resolvedBorder
            : Colors.white.withValues(alpha: isDark ? 0.20 : 0.55),
        cupertinoBorderWidth: morphTheme.hairlineWidth,
        cupertinoShadows: const <BoxShadow>[],
        child: rowContent,
      );
      surface = interactive
          ? MorphPressableScale(
              pressedScale: 0.94,
              enableHaptics: hapticsEnabled,
              useSelectionHaptic: true,
              onPressed: onTap,
              child: glassSurface,
            )
          : glassSurface;
    } else {
      final decorated = DecoratedBox(
        decoration: BoxDecoration(
          color: resolvedBg,
          borderRadius: effectiveSuperellipse ? null : pillBorderRadius,
          border: drawBorder
              ? Border.all(
                  color: resolvedBorder,
                  width: morphTheme.hairlineWidth,
                )
              : null,
        ),
        child: rowContent,
      );
      final clipped = effectiveSuperellipse
          ? ClipRSuperellipse(borderRadius: pillBorderRadius, child: decorated)
          : ClipRRect(borderRadius: pillBorderRadius, child: decorated);
      surface = interactive
          ? MorphPressableScale(
              pressedScale: 0.94,
              enableHaptics: hapticsEnabled,
              useSelectionHaptic: true,
              onPressed: onTap,
              child: clipped,
            )
          : clipped;
    }

    if (maxWidth != null) {
      surface = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: surface,
      );
    }

    Widget result = Semantics(
      button: interactive,
      label: semanticLabel ?? label,
      child: surface,
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      result = Tooltip(message: tooltip!, child: result);
    }
    return result;
  }
}

/// Convenience wrapper over [MorphPill] tailored for live/sync status badges.
///
/// Defaults to displaying a subtle semantic status dot when neither [icon] nor
/// [loading] is active.
class MorphStatusPill extends StatelessWidget {
  const MorphStatusPill({
    super.key,
    required this.label,
    this.tone = MorphPillTone.neutral,
    this.icon,
    this.dotColor,
    this.trailing,
    this.loading = false,
    this.showDot,
    this.size = MorphPillSize.regular,
    this.useGlass = false,
    this.maxWidth,
    this.tabularFigures = false,
    this.onTap,
    this.tooltip,
    this.semanticLabel,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Concise status label.
  final String label;

  /// Semantic status tone.
  final MorphPillTone tone;

  /// Optional status icon overriding the default status dot.
  final IconData? icon;

  /// Optional override color for the status dot.
  final Color? dotColor;

  /// Optional trailing widget rendered after [label].
  final Widget? trailing;

  /// When `true`, displays a compact progress indicator matching the resolved
  /// tone foreground color.
  final bool loading;

  /// Overrides whether the default status dot is displayed. Defaults to
  /// `icon == null && !loading`.
  final bool? showDot;

  /// Density preset.
  final MorphPillSize size;

  /// Uses [MorphGlassSurface] in [MorphUiStyle.cupertino].
  final bool useGlass;

  /// Optional maximum width triggering ellipsis overflow.
  final double? maxWidth;

  /// Enables tabular numerals when `true`.
  final bool tabularFigures;

  /// Optional tap callback making the status pill interactive.
  final VoidCallback? onTap;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface].
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = _resolveTonePalette(
      theme.colorScheme,
      theme.brightness == Brightness.dark,
      tone,
    );
    final spinnerSize = size == MorphPillSize.compact ? 10.0 : 11.0;

    return MorphPill(
      label: label,
      tone: tone,
      icon: loading ? null : icon,
      dotColor: dotColor,
      trailing: trailing,
      showDot: showDot ?? (icon == null && !loading),
      leading: loading
          ? SizedBox(
              width: spinnerSize,
              height: spinnerSize,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: palette.fg,
              ),
            )
          : null,
      size: size,
      useGlass: useGlass,
      maxWidth: maxWidth,
      tabularFigures: tabularFigures,
      onTap: onTap,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      style: style,
      glassEffect: glassEffect,
      useSuperellipse: useSuperellipse,
      enableHaptics: enableHaptics,
    );
  }
}
