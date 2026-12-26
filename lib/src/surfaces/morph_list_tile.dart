import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';

/// Dual-style list row designed for [MorphGroupedSection] and standalone lists.
///
/// - In [MorphUiStyle.material], uses [InkWell] water ripples and subtle tonal
///   selection tint with zero backdrop blur.
/// - In [MorphUiStyle.cupertino], uses a soft press-highlight transition with
///   no ink splash, crisp spacing, and optional trailing disclosure chevron.
class MorphListTile extends StatefulWidget {
  const MorphListTile({
    super.key,
    this.leading,
    this.icon,
    this.iconColor,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.showChevron = false,
    this.destructive = false,
    this.selected = false,
    this.enabled = true,
    this.dense = false,
    this.onTap,
    this.onLongPress,
    this.contentPadding,
    this.style,
    this.enableHaptics,
    this.semanticLabel,
  })  : _toggled = null,
        assert(
          title != null || titleWidget != null,
          'Either title or titleWidget must be provided.',
        );

  const MorphListTile._internal({
    super.key,
    this.leading,
    this.icon,
    this.iconColor,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.enabled = true,
    this.dense = false,
    this.onTap,
    this.contentPadding,
    this.style,
    this.enableHaptics,
    this.semanticLabel,
    required this._toggled,
  })  : showChevron = false,
        destructive = false,
        selected = false,
        onLongPress = null,
        assert(
          title != null || titleWidget != null,
          'Either title or titleWidget must be provided.',
        );

  /// Convenience constructor pairing a full-row tap toggle with an adaptive
  /// [Switch.adaptive] trailing control and `Semantics(toggled: value)`.
  factory MorphListTile.switchTile({
    Key? key,
    Widget? leading,
    IconData? icon,
    Color? iconColor,
    String? title,
    Widget? titleWidget,
    String? subtitle,
    Widget? subtitleWidget,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool enabled = true,
    bool dense = false,
    EdgeInsetsGeometry? contentPadding,
    MorphUiStyle? style,
    bool? enableHaptics,
    String? semanticLabel,
  }) {
    assert(
      title != null || titleWidget != null,
      'Either title or titleWidget must be provided.',
    );
    final interactive = enabled && onChanged != null;
    return MorphListTile._internal(
      key: key,
      leading: leading,
      icon: icon,
      iconColor: iconColor,
      title: title,
      titleWidget: titleWidget,
      subtitle: subtitle,
      subtitleWidget: subtitleWidget,
      enabled: enabled,
      dense: dense,
      contentPadding: contentPadding,
      style: style,
      enableHaptics: enableHaptics,
      semanticLabel: semanticLabel,
      toggled: value,
      trailing: Switch.adaptive(
        value: value,
        onChanged: interactive ? onChanged : null,
      ),
      onTap: interactive ? () => onChanged(!value) : null,
    );
  }

  /// Optional custom leading widget taking precedence over [icon].
  final Widget? leading;

  /// Optional leading icon rendered when [leading] is `null`.
  final IconData? icon;

  /// Optional override color for [icon].
  final Color? iconColor;

  /// Primary row text (ignored when [titleWidget] is provided).
  final String? title;

  /// Optional custom title widget taking precedence over [title].
  final Widget? titleWidget;

  /// Optional supporting subtitle text (ignored when [subtitleWidget] is provided).
  final String? subtitle;

  /// Optional custom subtitle widget taking precedence over [subtitle].
  final Widget? subtitleWidget;

  /// Optional trailing widget rendered before the disclosure chevron.
  final Widget? trailing;

  /// Renders a direction-aware trailing chevron (`Icons.chevron_right_rounded`).
  final bool showChevron;

  /// Renders title and icon with error/destructive colors when `true`.
  final bool destructive;

  /// Highlights the row as currently selected.
  final bool selected;

  /// Whether taps and controls inside the row are active.
  final bool enabled;

  /// Uses tighter vertical padding for dense lists.
  final bool dense;

  /// Callback invoked when the row is tapped.
  final VoidCallback? onTap;

  /// Callback invoked when the row is long-pressed.
  final VoidCallback? onLongPress;

  /// Optional inner padding overriding the density/style default.
  final EdgeInsetsGeometry? contentPadding;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Optional accessibility label overriding [title].
  final String? semanticLabel;

  final bool? _toggled;

  @override
  State<MorphListTile> createState() => _MorphListTileState();
}

class _MorphListTileState extends State<MorphListTile> {
  bool _pressed = false;

  bool get _interactive =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  void _handleTap(bool hapticsEnabled) {
    final callback = widget.onTap;
    if (!widget.enabled || callback == null) return;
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
    final tt = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final baseTitleColor = widget.destructive
        ? cs.error
        : (widget.selected ? cs.primary : cs.onSurface);
    final effectiveTitleColor = widget.enabled
        ? baseTitleColor
        : baseTitleColor.withValues(alpha: 0.38);
    final effectiveSubtitleColor = widget.enabled
        ? cs.onSurfaceVariant
        : cs.onSurfaceVariant.withValues(alpha: 0.38);
    final baseIconColor = widget.iconColor ??
        (widget.destructive
            ? cs.error
            : (widget.selected ? cs.primary : cs.onSurfaceVariant));
    final effectiveIconColor =
        widget.enabled ? baseIconColor : baseIconColor.withValues(alpha: 0.38);

    final hasSubtitle = widget.subtitleWidget != null || widget.subtitle != null;
    final effectivePadding = widget.contentPadding ??
        EdgeInsets.symmetric(
          horizontal: 16,
          vertical: widget.dense ? 8 : (hasSubtitle ? 11 : 13),
        );

    final Widget? effectiveLeading = widget.leading ??
        (widget.icon != null
            ? Icon(
                widget.icon,
                size: widget.dense ? 20 : 22,
                color: effectiveIconColor,
              )
            : null);

    final Widget rowContent = Padding(
      padding: effectivePadding,
      child: Row(
        children: <Widget>[
          if (effectiveLeading != null) ...<Widget>[
            effectiveLeading,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DefaultTextStyle.merge(
                  style: (tt.bodyLarge ?? const TextStyle(fontSize: 15.5))
                      .copyWith(
                    fontSize: widget.dense ? 14.5 : 15.5,
                    fontWeight: widget.selected || widget.destructive
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: effectiveTitleColor,
                  ),
                  child: widget.titleWidget ?? Text(widget.title!),
                ),
                if (hasSubtitle) ...<Widget>[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    style: (tt.bodySmall ?? const TextStyle(fontSize: 12.5))
                        .copyWith(
                      color: effectiveSubtitleColor,
                    ),
                    child: widget.subtitleWidget ?? Text(widget.subtitle!),
                  ),
                ],
              ],
            ),
          ),
          if (widget.trailing != null) ...<Widget>[
            const SizedBox(width: 10),
            widget.trailing!,
          ],
          if (widget.showChevron) ...<Widget>[
            SizedBox(width: widget.trailing != null ? 4 : 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: widget.enabled
                  ? cs.onSurfaceVariant.withValues(alpha: 0.65)
                  : cs.onSurfaceVariant.withValues(alpha: 0.28),
            ),
          ],
        ],
      ),
    );

    final Widget interactiveTile;
    if (!isCupertino) {
      final selectedBg = widget.selected
          ? cs.primaryContainer.withValues(alpha: 0.35)
          : Colors.transparent;
      interactiveTile = Ink(
        color: selectedBg,
        child: InkWell(
          onTap: (widget.enabled && widget.onTap != null)
              ? () => _handleTap(hapticsEnabled)
              : null,
          onLongPress: widget.enabled ? widget.onLongPress : null,
          child: rowContent,
        ),
      );
    } else {
      final Color bg;
      if (_pressed && _interactive) {
        bg = isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.05);
      } else if (widget.selected) {
        bg = cs.primary.withValues(alpha: isDark ? 0.16 : 0.09);
      } else {
        bg = Colors.transparent;
      }

      interactiveTile = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel:
            _interactive ? () => setState(() => _pressed = false) : null,
        onTap: (widget.enabled && widget.onTap != null)
            ? () => _handleTap(hapticsEnabled)
            : null,
        onLongPress: widget.enabled ? widget.onLongPress : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 80),
          color: bg,
          child: rowContent,
        ),
      );
    }

    return Semantics(
      button: widget._toggled == null && _interactive,
      enabled: widget.enabled,
      selected: widget.selected,
      toggled: widget._toggled,
      label: widget.semanticLabel,
      child: interactiveTile,
    );
  }
}
