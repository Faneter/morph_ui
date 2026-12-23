import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Descriptor for a single chip inside [MorphFilterChipBar].
@immutable
class MorphFilterChipOption<T extends Object> {
  const MorphFilterChipOption({
    required this.value,
    required this.label,
    this.icon,
    this.badge,
    this.enabled = true,
    this.removable = false,
    this.onDeleted,
    this.tooltip,
    this.semanticLabel,
  });

  /// Value associated with this chip.
  final T value;

  /// Visible chip text.
  final String label;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional trailing badge widget displayed next to [label].
  final Widget? badge;

  /// Whether the chip can be selected.
  final bool enabled;

  /// When `true` and [onDeleted] is non-null, displays a compact delete icon
  /// button inside the chip.
  final bool removable;

  /// Callback invoked when the delete icon button is tapped.
  final VoidCallback? onDeleted;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip] and [label].
  final String? semanticLabel;
}

/// Dual-style horizontal filter chip / quick-pill bar supporting single-select,
/// multi-select, removable filter chips, equal-width expanded rows, and RTL.
///
/// Renders zero backdrop blur in both Material 3 and Cupertino styles.
class MorphFilterChipBar<T extends Object> extends StatelessWidget {
  const MorphFilterChipBar({
    super.key,
    required this.options,
    this.selectedValue,
    this.selectedValues,
    this.onSelected,
    this.trailing,
    this.scrollable = true,
    this.expanded = false,
    this.dense = false,
    this.showCheckmark,
    this.spacing = 8.0,
    this.runSpacing = 8.0,
    this.padding,
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Chips displayed inside the bar.
  final List<MorphFilterChipOption<T>> options;

  /// Active value for single-selection mode (ignored when [selectedValues] is
  /// non-null).
  final T? selectedValue;

  /// Active values for multi-selection mode. Takes precedence over
  /// [selectedValue] when non-null.
  final Set<T>? selectedValues;

  /// Invoked when an enabled chip is tapped.
  final ValueChanged<T>? onSelected;

  /// Optional widget appended after the chips (for example an active removable
  /// filter tag or a date-picker trigger).
  final Widget? trailing;

  /// Wraps chips in a horizontal [SingleChildScrollView] when `true`.
  final bool scrollable;

  /// When `true` and [scrollable] is `false`, lays out chips as equal-width
  /// [Expanded] pills inside a [Row] (ideal for quick-date selectors).
  final bool expanded;

  /// Uses a compact `32dp` height instead of `36dp`.
  final bool dense;

  /// Whether to render a leading checkmark on selected chips. Defaults to
  /// `!isCupertino && !expanded`.
  final bool? showCheckmark;

  /// Horizontal gap between chips.
  final double spacing;

  /// Vertical gap between lines when wrapping (`scrollable == false` and
  /// `expanded == false`).
  final double runSpacing;

  /// Optional outer padding around the bar content.
  final EdgeInsetsGeometry? padding;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  bool _isSelected(T value) {
    final multi = selectedValues;
    if (multi != null) return multi.contains(value);
    return selectedValue == value;
  }

  Widget _buildChip(
    BuildContext context,
    MorphFilterChipOption<T> option, {
    required MorphThemeData morphTheme,
    required ColorScheme cs,
    required TextTheme textTheme,
    required bool isDark,
    required bool isCupertino,
    required bool effectiveSuperellipse,
    required bool hapticsEnabled,
    required bool effectiveShowCheckmark,
  }) {
    final selected = _isSelected(option.value);
    final interactive = option.enabled && onSelected != null;
    final showDelete = option.removable && option.onDeleted != null;
    final height = dense ? 32.0 : 36.0;
    final radius = BorderRadius.circular(
      isCupertino ? morphTheme.pillRadius : (dense ? 8.0 : 10.0),
    );

    final Color bg;
    final Color fg;
    final Color borderColor;
    if (!option.enabled) {
      bg = cs.surfaceContainerHigh.withValues(alpha: 0.45);
      fg = cs.onSurface.withValues(alpha: 0.38);
      borderColor = cs.outlineVariant.withValues(alpha: 0.40);
    } else if (selected) {
      bg = isCupertino
          ? cs.primaryContainer.withValues(alpha: isDark ? 0.85 : 0.95)
          : cs.secondaryContainer;
      fg = isCupertino ? cs.onPrimaryContainer : cs.onSecondaryContainer;
      borderColor = isCupertino
          ? cs.primary.withValues(alpha: isDark ? 0.55 : 0.42)
          : Colors.transparent;
    } else {
      bg = isCupertino ? cs.surfaceContainerHigh : cs.surfaceContainer;
      fg = cs.onSurfaceVariant;
      borderColor = cs.outlineVariant.withValues(alpha: isDark ? 0.65 : 0.85);
    }

    final borderSide = BorderSide(
      color: borderColor,
      width: selected
          ? (isCupertino ? 0.9 : 0.0)
          : (isCupertino ? morphTheme.hairlineWidth : 0.8),
    );

    final Widget? leadingIcon;
    if (effectiveShowCheckmark && selected) {
      leadingIcon = Icon(Icons.check_rounded, size: dense ? 14 : 16, color: fg);
    } else if (option.icon != null) {
      leadingIcon = Icon(option.icon, size: dense ? 14 : 16, color: fg);
    } else {
      leadingIcon = null;
    }

    final overrideLabel = option.semanticLabel ?? option.tooltip;
    final labelText = Text(
      option.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: (dense ? textTheme.labelMedium : textTheme.labelLarge)?.copyWith(
        color: fg,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );

    final chipBody = SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          dense ? 10 : 12,
          0,
          showDelete ? 4 : (dense ? 10 : 12),
          0,
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (leadingIcon != null) ...<Widget>[
              leadingIcon,
              const SizedBox(width: 4),
            ],
            Flexible(child: labelText),
            if (option.badge != null) ...<Widget>[
              const SizedBox(width: 5),
              option.badge!,
            ],
            if (showDelete) ...<Widget>[
              const SizedBox(width: 2),
              Semantics(
                button: true,
                label: MaterialLocalizations.of(context).deleteButtonTooltip,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    if (hapticsEnabled) {
                      HapticFeedback.selectionClick();
                    }
                    option.onDeleted?.call();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: dense ? 14 : 16,
                      color: fg.withValues(alpha: 0.82),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final content = overrideLabel != null
        ? ExcludeSemantics(child: chipBody)
        : chipBody;

    void handleTap() {
      if (!interactive) return;
      if (hapticsEnabled) {
        HapticFeedback.selectionClick();
      }
      onSelected?.call(option.value);
    }

    Widget chip;
    if (isCupertino) {
      final decorated = DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.fromBorderSide(borderSide),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: showDelete
              ? InkWell(
                  borderRadius: radius,
                  onTap: interactive ? handleTap : null,
                  child: content,
                )
              : content,
        ),
      );
      final clipped = effectiveSuperellipse
          ? ClipRSuperellipse(borderRadius: radius, child: decorated)
          : ClipRRect(borderRadius: radius, child: decorated);
      chip = MorphPressableScale(
        enabled: interactive && !showDelete,
        enableHaptics: false,
        onPressed: (interactive && !showDelete) ? handleTap : null,
        child: clipped,
      );
    } else {
      chip = Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: borderSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: interactive ? handleTap : null,
          child: content,
        ),
      );
    }

    chip = Semantics(
      button: true,
      selected: selected,
      enabled: interactive,
      label: overrideLabel,
      child: chip,
    );

    if (option.tooltip != null && option.tooltip!.isNotEmpty) {
      chip = Tooltip(message: option.tooltip!, child: chip);
    }

    return chip;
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
    final effectiveShowCheckmark =
        showCheckmark ?? (!isCupertino && !expanded);

    final chips = <Widget>[
      for (final option in options)
        _buildChip(
          context,
          option,
          morphTheme: morphTheme,
          cs: cs,
          textTheme: theme.textTheme,
          isDark: isDark,
          isCupertino: isCupertino,
          effectiveSuperellipse: effectiveSuperellipse,
          hapticsEnabled: hapticsEnabled,
          effectiveShowCheckmark: effectiveShowCheckmark,
        ),
    ];

    Widget layout;
    if (scrollable) {
      layout = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < chips.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: spacing),
              chips[i],
            ],
            if (trailing != null) ...<Widget>[
              if (chips.isNotEmpty) SizedBox(width: spacing),
              trailing!,
            ],
          ],
        ),
      );
    } else if (expanded) {
      final row = Row(
        children: <Widget>[
          for (var i = 0; i < chips.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: spacing),
            Expanded(child: chips[i]),
          ],
          if (trailing != null) ...<Widget>[
            if (chips.isNotEmpty) SizedBox(width: spacing),
            trailing!,
          ],
        ],
      );
      layout = padding != null ? Padding(padding: padding!, child: row) : row;
    } else {
      final wrap = Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ...chips,
          ?trailing,
        ],
      );
      layout = padding != null ? Padding(padding: padding!, child: wrap) : wrap;
    }

    return layout;
  }
}
