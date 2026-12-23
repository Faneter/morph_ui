import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';

/// Placement of the animated disclosure chevron inside [MorphCollapsibleHeader].
enum MorphCollapsibleChevronPosition {
  /// Places a right-pointing chevron (`Icons.chevron_right_rounded`) at the
  /// logical start, rotating downward when expanded.
  leading,

  /// Places a downward-pointing chevron (`Icons.expand_more_rounded`) at the
  /// logical end, rotating upward when expanded.
  trailing,
}

/// Lightweight dual-style collapsible header bar intended for virtualized
/// lists (such as flattened `SliverList.builder` groups) where wrapping
/// children inside [MorphCollapsibleCard] would defeat lazy rendering.
///
/// - In [MorphUiStyle.material], uses [InkWell] water ripples with zero blur.
/// - In [MorphUiStyle.cupertino], uses continuous superellipse corners and a
///   soft press-highlight transition with no ink splash.
class MorphCollapsibleHeader extends StatefulWidget {
  const MorphCollapsibleHeader({
    super.key,
    this.title,
    this.header,
    this.summary,
    this.leading,
    this.badge,
    this.trailing,
    required this.expanded,
    required this.onToggle,
    this.highlighted = false,
    this.showSurface = true,
    this.dense = false,
    this.chevronPosition = MorphCollapsibleChevronPosition.leading,
    this.padding,
    this.margin = EdgeInsets.zero,
    this.backgroundColor,
    this.borderRadius,
    this.duration = const Duration(milliseconds: 200),
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
    this.semanticLabel,
  }) : assert(
          title != null || header != null,
          'Either title or header must be provided.',
        );

  /// Primary title text (ignored when [header] is provided).
  final String? title;

  /// Optional custom header content replacing [title] and [summary].
  final Widget? header;

  /// Optional supporting summary line rendered beneath [title].
  final String? summary;

  /// Optional widget rendered after a leading chevron and before [title] /
  /// [header].
  final Widget? leading;

  /// Optional badge rendered after [title] / [header] and before [trailing].
  final Widget? badge;

  /// Optional trailing widget rendered before a trailing chevron.
  final Widget? trailing;

  /// Whether the associated group is currently expanded.
  final bool expanded;

  /// Callback invoked when tapped. Passing `null` disables interaction.
  final VoidCallback? onToggle;

  /// Applies subtle primary emphasis to the border, background, and chevron.
  final bool highlighted;

  /// Renders a rounded card surface when `true`, or a flat transparent
  /// sub-header suited for nested date/group dividers when `false`.
  final bool showSurface;

  /// Uses tighter padding, icon size, and typography when `true`.
  final bool dense;

  /// Controls whether the disclosure chevron sits at the logical start or end.
  final MorphCollapsibleChevronPosition chevronPosition;

  /// Optional inner padding overriding the density/surface default.
  final EdgeInsetsGeometry? padding;

  /// Outer margin around the header bar.
  final EdgeInsetsGeometry margin;

  /// Optional background color overriding the style default (only applied when
  /// [showSurface] is `true`).
  final Color? backgroundColor;

  /// Optional corner radius overriding the style default.
  final BorderRadius? borderRadius;

  /// Rotation duration for the chevron. Automatically forced to
  /// [Duration.zero] when `MediaQuery.disableAnimationsOf(context)` is `true`.
  final Duration duration;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Optional accessibility label overriding derived text semantics.
  final String? semanticLabel;

  @override
  State<MorphCollapsibleHeader> createState() => _MorphCollapsibleHeaderState();
}

class _MorphCollapsibleHeaderState extends State<MorphCollapsibleHeader> {
  bool _pressed = false;

  bool get _interactive => widget.onToggle != null;

  void _handleToggle(bool hapticsEnabled) {
    final callback = widget.onToggle;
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
    final tt = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final effectiveSuperellipse =
        widget.useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveDuration =
        disableAnimations ? Duration.zero : widget.duration;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final effectiveRadius = widget.borderRadius ??
        BorderRadius.circular(
          widget.showSurface ? morphTheme.cardRadius : (widget.dense ? 8 : 10),
        );
    final effectivePadding = widget.padding ??
        (widget.showSurface
            ? EdgeInsets.symmetric(
                horizontal: widget.dense ? 10 : 12,
                vertical: widget.dense ? 7 : 10,
              )
            : EdgeInsets.symmetric(
                horizontal: widget.dense ? 4 : 6,
                vertical: widget.dense ? 4 : 6,
              ));

    final chevronSize = widget.dense ? 18.0 : 20.0;
    final chevronColor = _interactive
        ? (widget.highlighted ? cs.primary : cs.onSurfaceVariant)
        : cs.onSurfaceVariant.withValues(alpha: 0.38);
    final isLeadingChevron =
        widget.chevronPosition == MorphCollapsibleChevronPosition.leading;

    final chevron = AnimatedRotation(
      turns: isLeadingChevron
          ? (widget.expanded ? (isRtl ? -0.25 : 0.25) : 0.0)
          : (widget.expanded ? 0.5 : 0.0),
      duration: effectiveDuration,
      curve: Curves.easeOutCubic,
      child: Icon(
        isLeadingChevron
            ? Icons.chevron_right_rounded
            : Icons.expand_more_rounded,
        size: chevronSize,
        color: chevronColor,
      ),
    );

    final titleStyle = (widget.dense ? tt.labelLarge : tt.titleSmall)?.copyWith(
      fontSize: widget.dense ? 12.5 : (isCupertino ? 14.0 : 13.5),
      fontWeight: FontWeight.w700,
      color: _interactive ? cs.onSurface : cs.onSurface.withValues(alpha: 0.38),
    );

    final rowContent = Padding(
      padding: effectivePadding,
      child: Row(
        children: <Widget>[
          if (isLeadingChevron) ...<Widget>[
            chevron,
            SizedBox(width: widget.dense ? 4 : 6),
          ],
          if (widget.leading != null) ...<Widget>[
            widget.leading!,
            const SizedBox(width: 8),
          ],
          Expanded(
            child: widget.header ??
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(widget.title!, style: titleStyle),
                    if (widget.summary != null) ...<Widget>[
                      const SizedBox(height: 1),
                      Text(
                        widget.summary!,
                        style: tt.bodySmall?.copyWith(
                          color: _interactive
                              ? cs.onSurfaceVariant
                              : cs.onSurfaceVariant.withValues(alpha: 0.38),
                        ),
                      ),
                    ],
                  ],
                ),
          ),
          if (widget.badge != null) ...<Widget>[
            const SizedBox(width: 6),
            widget.badge!,
          ],
          if (widget.trailing != null) ...<Widget>[
            const SizedBox(width: 6),
            widget.trailing!,
          ],
          if (!isLeadingChevron) ...<Widget>[
            SizedBox(width: widget.dense ? 4 : 6),
            chevron,
          ],
        ],
      ),
    );

    final Widget interactiveBody;
    if (!isCupertino) {
      if (!widget.showSurface) {
        interactiveBody = Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: effectiveRadius,
            onTap: _interactive ? () => _handleToggle(hapticsEnabled) : null,
            child: rowContent,
          ),
        );
      } else {
        final borderColor = widget.highlighted
            ? cs.primary.withValues(alpha: isDark ? 0.50 : 0.35)
            : cs.outlineVariant.withValues(alpha: 0.60);
        interactiveBody = Material(
          color: widget.backgroundColor ??
              (widget.highlighted
                  ? cs.surfaceContainerHighest.withValues(alpha: 0.72)
                  : cs.surfaceContainerLow),
          shape: RoundedRectangleBorder(
            borderRadius: effectiveRadius,
            side: BorderSide(
              color: borderColor,
              width: widget.highlighted ? 1.0 : morphTheme.hairlineWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _interactive ? () => _handleToggle(hapticsEnabled) : null,
            child: rowContent,
          ),
        );
      }
    } else {
      final highlightColor = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.05);
      final pressChild = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown:
            _interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel:
            _interactive ? () => setState(() => _pressed = false) : null,
        onTap: _interactive ? () => _handleToggle(hapticsEnabled) : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 80),
          color: (_pressed && _interactive)
              ? highlightColor
              : Colors.transparent,
          child: rowContent,
        ),
      );

      if (!widget.showSurface) {
        interactiveBody = effectiveSuperellipse
            ? ClipRSuperellipse(
                borderRadius: effectiveRadius,
                child: pressChild,
              )
            : ClipRRect(
                borderRadius: effectiveRadius,
                child: pressChild,
              );
      } else {
        final cupertinoBg = widget.backgroundColor ??
            (widget.highlighted
                ? (isDark
                    ? const Color(0xFF2C2C2E)
                    : cs.primary.withValues(alpha: 0.08))
                : (isDark ? const Color(0xFF1C1C1E) : Colors.white));
        final side = BorderSide(
          color: widget.highlighted
              ? cs.primary.withValues(alpha: isDark ? 0.50 : 0.35)
              : cs.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.35),
          width: widget.highlighted ? 0.9 : morphTheme.hairlineWidth,
        );
        final materialSurface = Material(
          color: cupertinoBg,
          shape: effectiveSuperellipse
              ? RoundedSuperellipseBorder(
                  borderRadius: effectiveRadius,
                  side: side,
                )
              : RoundedRectangleBorder(
                  borderRadius: effectiveRadius,
                  side: side,
                ),
          child: pressChild,
        );
        interactiveBody = effectiveSuperellipse
            ? ClipRSuperellipse(
                borderRadius: effectiveRadius,
                child: materialSurface,
              )
            : ClipRRect(
                borderRadius: effectiveRadius,
                child: materialSurface,
              );
      }
    }

    final result = Semantics(
      button: true,
      expanded: widget.expanded,
      enabled: _interactive,
      label: widget.semanticLabel,
      child: interactiveBody,
    );

    if (widget.margin == EdgeInsets.zero) {
      return result;
    }
    return Padding(padding: widget.margin, child: result);
  }
}
