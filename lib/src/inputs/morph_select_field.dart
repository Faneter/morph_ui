import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';
import '../overlays/morph_option_sheet.dart';

/// Dual-style select field that displays the current choice and opens
/// [showMorphOptionSheet] (or a custom [onTap] handler) when tapped.
///
/// Renders zero backdrop blur on the field surface in both Material 3 and
/// Cupertino styles.
class MorphSelectField<T extends Object> extends StatelessWidget {
  const MorphSelectField({
    super.key,
    this.label,
    this.displayText,
    this.placeholder = 'Select',
    this.options = const [],
    this.selectedValue,
    this.onChanged,
    this.onTap,
    this.active = false,
    this.icon,
    this.trailingIcon = Icons.keyboard_arrow_down_rounded,
    this.dense = false,
    this.enabled = true,
    this.sheetTitle,
    this.sheetSubtitle,
    this.emptyMessage,
    this.showCloseButton,
    this.tooltip,
    this.semanticLabel,
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Optional caption rendered above the field and used as fallback
  /// [sheetTitle].
  final String? label;

  /// Explicit display text overriding the label resolved from [options].
  final String? displayText;

  /// Placeholder text displayed when no value is selected and [displayText] is
  /// `null`.
  final String placeholder;

  /// Selectable options passed to [showMorphOptionSheet] when [onTap] is `null`.
  final List<MorphOptionItem<T>> options;

  /// Currently selected option value.
  final T? selectedValue;

  /// Callback invoked with the newly chosen value from the option sheet.
  final ValueChanged<T>? onChanged;

  /// Optional custom tap callback overriding the built-in option sheet.
  final VoidCallback? onTap;

  /// Highlights the field border and tint with primary accent colors (for
  /// example when an active filter is applied).
  final bool active;

  /// Optional leading icon displayed before the text label.
  final IconData? icon;

  /// Trailing indicator icon (defaults to `Icons.keyboard_arrow_down_rounded`).
  final IconData trailingIcon;

  /// Uses a compact `40dp` height instead of the default `48dp` height.
  final bool dense;

  /// Whether the field responds to taps.
  final bool enabled;

  /// Optional sheet title overriding [label] and [placeholder].
  final String? sheetTitle;

  /// Optional supporting note passed as `headerNote` to [showMorphOptionSheet].
  final String? sheetSubtitle;

  /// Optional text shown inside the option sheet when [options] is empty.
  final String? emptyMessage;

  /// Whether the built-in option sheet shows a close orb in Cupertino mode.
  final bool? showCloseButton;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip] and displayed text.
  final String? semanticLabel;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  String? _resolveSelectedLabel() {
    if (displayText != null) return displayText;
    final current = selectedValue;
    if (current == null) return null;
    for (final option in options) {
      if (option.value == current) {
        return option.label;
      }
    }
    return null;
  }

  Future<void> _handleTap(
    BuildContext context, {
    required bool hapticsEnabled,
  }) async {
    if (!enabled) return;
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    final customTap = onTap;
    if (customTap != null) {
      customTap();
      return;
    }
    if (onChanged == null || options.isEmpty) return;
    final picked = await showMorphOptionSheet<T>(
      context: context,
      title: sheetTitle ?? label ?? placeholder,
      headerNote: sheetSubtitle,
      options: options,
      selectedValue: selectedValue,
      emptyState: emptyMessage != null
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(emptyMessage!)),
            )
          : null,
      showCloseButton: showCloseButton,
      style: style,
      useSuperellipse: useSuperellipse,
      enableHaptics: enableHaptics,
    );
    if (picked != null) {
      onChanged?.call(picked);
    }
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

    final resolvedLabel = _resolveSelectedLabel();
    final hasValue = resolvedLabel != null;
    final interactive =
        enabled && (onTap != null || (onChanged != null && options.isNotEmpty));

    final fieldHeight = dense ? 40.0 : 48.0;
    final radiusValue = isCupertino ? 10.0 : 12.0;
    final borderRadius = BorderRadius.circular(radiusValue);

    final Color bg;
    final Color borderColor;
    final Color fg;
    final Color iconFg;
    if (!enabled) {
      bg = cs.surfaceContainerHigh.withValues(alpha: 0.45);
      borderColor = cs.outlineVariant.withValues(alpha: 0.45);
      fg = cs.onSurface.withValues(alpha: 0.38);
      iconFg = cs.onSurfaceVariant.withValues(alpha: 0.38);
    } else if (active) {
      bg = cs.primaryContainer.withValues(alpha: isDark ? 0.55 : 0.70);
      borderColor = cs.primary;
      fg = cs.primary;
      iconFg = cs.primary;
    } else {
      bg = isCupertino ? cs.surfaceContainerHigh : cs.surfaceContainer;
      borderColor = cs.outlineVariant;
      fg = hasValue ? cs.onSurface : cs.onSurfaceVariant;
      iconFg = cs.onSurfaceVariant;
    }

    final borderSide = BorderSide(
      color: borderColor,
      width: active ? 1.2 : (isCupertino ? morphTheme.hairlineWidth : 0.8),
    );

    final overrideLabel = semanticLabel ?? tooltip;
    final rowContent = SizedBox(
      height: fieldHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 12),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: dense ? 16 : 18, color: iconFg),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                resolvedLabel ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: (dense ? theme.textTheme.labelLarge : theme.textTheme.bodyMedium)
                    ?.copyWith(
                  color: fg,
                  fontWeight: active
                      ? FontWeight.w600
                      : (hasValue ? FontWeight.w500 : FontWeight.w400),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              trailingIcon,
              size: dense ? 18 : 20,
              color: iconFg,
            ),
          ],
        ),
      ),
    );

    final innerContent = overrideLabel != null
        ? ExcludeSemantics(child: rowContent)
        : rowContent;

    Widget field;
    if (isCupertino) {
      final decorated = DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: borderRadius,
          border: Border.fromBorderSide(borderSide),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: innerContent,
        ),
      );
      final clipped = effectiveSuperellipse
          ? ClipRSuperellipse(borderRadius: borderRadius, child: decorated)
          : ClipRRect(borderRadius: borderRadius, child: decorated);
      field = MorphPressableScale(
        enabled: interactive,
        enableHaptics: false,
        onPressed: interactive
            ? () => _handleTap(context, hapticsEnabled: hapticsEnabled)
            : null,
        child: clipped,
      );
    } else {
      field = Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: borderSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: interactive
              ? () => _handleTap(context, hapticsEnabled: hapticsEnabled)
              : null,
          child: innerContent,
        ),
      );
    }

    field = Semantics(
      button: true,
      enabled: interactive,
      label: overrideLabel,
      child: field,
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      field = Tooltip(message: tooltip!, child: field);
    }

    if (label == null || label!.isEmpty) {
      return field;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2, bottom: 6),
          child: Text(
            label!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        field,
      ],
    );
  }
}
