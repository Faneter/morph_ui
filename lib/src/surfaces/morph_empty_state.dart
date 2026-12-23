import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Dual-style empty, offline, or error placeholder card with an optional
/// circular icon badge and retry/action button.
class MorphEmptyState extends StatelessWidget {
  const MorphEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.content,
    this.icon,
    this.iconWidget,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.isError = false,
    this.compact = false,
    this.showCard = true,
    this.padding,
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Centered primary heading.
  final String title;

  /// Optional supporting explanation rendered beneath [title].
  final String? subtitle;

  /// Optional custom widget (such as selectable error details or status pills)
  /// rendered between [subtitle] and the action button.
  final Widget? content;

  /// Optional icon rendered inside a circular badge above [title].
  final IconData? icon;

  /// Optional custom widget replacing [icon].
  final Widget? iconWidget;

  /// Optional label for the recovery/primary action button.
  final String? actionLabel;

  /// Callback invoked when the action button is tapped.
  final VoidCallback? onAction;

  /// Optional leading icon inside the action button.
  final IconData? actionIcon;

  /// Applies error container styling to the icon badge and action button.
  final bool isError;

  /// Uses tighter spacing suited for inline sections or sheets.
  final bool compact;

  /// Wraps content in a dual-style card surface when `true`.
  final bool showCard;

  /// Optional inner padding overriding the density default.
  final EdgeInsetsGeometry? padding;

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
    final tt = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;

    final effectivePadding =
        padding ?? EdgeInsets.all(compact ? 18.0 : 28.0);
    final badgeDiameter = compact ? 44.0 : 56.0;
    final glyphSize = compact ? 22.0 : 26.0;
    final badgeBg = isError ? cs.errorContainer : cs.surfaceContainerHighest;
    final badgeFg = isError ? cs.onErrorContainer : cs.primary;

    final Widget? badge = iconWidget ??
        (icon != null
            ? Container(
                width: badgeDiameter,
                height: badgeDiameter,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: glyphSize, color: badgeFg),
              )
            : null);

    Widget? actionButton;
    if (actionLabel != null && onAction != null) {
      if (!isCupertino) {
        final buttonStyle = isError
            ? FilledButton.styleFrom(
                backgroundColor: cs.errorContainer,
                foregroundColor: cs.onErrorContainer,
              )
            : null;
        actionButton = actionIcon != null
            ? FilledButton.tonalIcon(
                style: buttonStyle,
                onPressed: () {
                  if (hapticsEnabled) HapticFeedback.lightImpact();
                  onAction!();
                },
                icon: Icon(actionIcon, size: 18),
                label: Text(actionLabel!),
              )
            : FilledButton.tonal(
                style: buttonStyle,
                onPressed: () {
                  if (hapticsEnabled) HapticFeedback.lightImpact();
                  onAction!();
                },
                child: Text(actionLabel!),
              );
      } else {
        final pillBg = isError
            ? cs.errorContainer
            : cs.primary.withValues(alpha: isDark ? 0.22 : 0.12);
        final pillFg = isError ? cs.onErrorContainer : cs.primary;
        final pillRadius = BorderRadius.circular(morphTheme.pillRadius);
        final pillBody = Material(
          color: pillBg,
          shape: effectiveSuperellipse
              ? RoundedSuperellipseBorder(borderRadius: pillRadius)
              : RoundedRectangleBorder(borderRadius: pillRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (actionIcon != null) ...<Widget>[
                  Icon(actionIcon, size: 17, color: pillFg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    actionLabel!,
                    textAlign: TextAlign.center,
                    style: tt.labelLarge?.copyWith(
                      color: pillFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        actionButton = Semantics(
          button: true,
          child: MorphPressableScale(
            pressedScale: 0.95,
            enableHaptics: hapticsEnabled,
            onPressed: onAction,
            child: effectiveSuperellipse
                ? ClipRSuperellipse(borderRadius: pillRadius, child: pillBody)
                : ClipRRect(borderRadius: pillRadius, child: pillBody),
          ),
        );
      }
    }

    final body = Padding(
      padding: effectivePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (badge != null) ...<Widget>[
            badge,
            SizedBox(height: compact ? 10 : 14),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: (compact ? tt.titleSmall : tt.titleMedium)?.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          if (content != null) ...<Widget>[
            SizedBox(height: compact ? 10 : 12),
            content!,
          ],
          if (actionButton != null) ...<Widget>[
            SizedBox(height: compact ? 12 : 16),
            actionButton,
          ],
        ],
      ),
    );

    if (!showCard) {
      return Center(child: body);
    }

    final cardRadius = BorderRadius.circular(morphTheme.cardRadius);
    if (!isCupertino) {
      return Material(
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(
            color: (isError ? cs.error : cs.outlineVariant)
                .withValues(alpha: isError ? 0.35 : 0.65),
            width: morphTheme.hairlineWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: body,
      );
    }

    final cupertinoBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final side = BorderSide(
      color: (isError ? cs.error : cs.outlineVariant)
          .withValues(alpha: isError ? 0.35 : (isDark ? 0.30 : 0.35)),
      width: morphTheme.hairlineWidth,
    );
    final materialSurface = Material(
      color: cupertinoBg,
      shape: effectiveSuperellipse
          ? RoundedSuperellipseBorder(borderRadius: cardRadius, side: side)
          : RoundedRectangleBorder(borderRadius: cardRadius, side: side),
      child: body,
    );

    return effectiveSuperellipse
        ? ClipRSuperellipse(borderRadius: cardRadius, child: materialSurface)
        : ClipRRect(borderRadius: cardRadius, child: materialSurface);
  }
}
