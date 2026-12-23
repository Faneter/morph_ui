import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';

/// Dual-style collapsible card with smooth animated expansion, rotating
/// chevron indicator, and `disableAnimations` support.
///
/// Places [Material] inside the clipped card surface in Cupertino mode so
/// direct `ListTile` / `InkWell` children inside [child] render without
/// assertions.
class MorphCollapsibleCard extends StatefulWidget {
  const MorphCollapsibleCard({
    super.key,
    this.title,
    this.header,
    this.summary,
    this.leading,
    this.badge,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.highlighted = false,
    this.headerPadding,
    this.bodyPadding,
    this.margin = EdgeInsets.zero,
    this.backgroundColor,
    this.borderRadius,
    this.duration = const Duration(milliseconds: 220),
    this.style,
    this.useSuperellipse,
    this.enableHaptics,
  }) : assert(
          title != null || header != null,
          'Either title or header must be provided.',
        );

  /// Primary header title (ignored when [header] is provided).
  final String? title;

  /// Optional custom header widget replacing [title] and [summary].
  final Widget? header;

  /// Optional supporting summary displayed beneath [title].
  final String? summary;

  /// Optional leading widget rendered before [title] / [header].
  final Widget? leading;

  /// Optional badge widget rendered before the expand/collapse chevron.
  final Widget? badge;

  /// Whether [child] is currently expanded and visible.
  final bool expanded;

  /// Callback invoked when the header is tapped. Passing `null` disables toggle.
  final VoidCallback? onToggle;

  /// Body content shown when [expanded] is `true`.
  final Widget child;

  /// Applies subtle primary border emphasis when `true`.
  final bool highlighted;

  /// Optional padding inside the tappable header row.
  final EdgeInsetsGeometry? headerPadding;

  /// Optional padding surrounding [child] when expanded.
  final EdgeInsetsGeometry? bodyPadding;

  /// Outer margin around the card.
  final EdgeInsetsGeometry margin;

  /// Optional background color overriding the style default.
  final Color? backgroundColor;

  /// Optional corner radius overriding [MorphThemeData.cardRadius].
  final BorderRadius? borderRadius;

  /// Expansion/collapse and chevron rotation duration. Automatically forced to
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

  @override
  State<MorphCollapsibleCard> createState() => _MorphCollapsibleCardState();
}

class _MorphCollapsibleCardState extends State<MorphCollapsibleCard> {
  bool _pressed = false;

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
    final effectiveRadius =
        widget.borderRadius ?? BorderRadius.circular(morphTheme.cardRadius);
    final interactive = widget.onToggle != null;

    final effectiveHeaderPadding = widget.headerPadding ??
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12);
    final effectiveBodyPadding =
        widget.bodyPadding ?? const EdgeInsets.fromLTRB(14, 0, 14, 14);

    final headerRow = Padding(
      padding: effectiveHeaderPadding,
      child: Row(
        children: <Widget>[
          if (widget.leading != null) ...<Widget>[
            widget.leading!,
            const SizedBox(width: 10),
          ],
          Expanded(
            child: widget.header ??
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.title!,
                      style: tt.titleMedium?.copyWith(
                        fontSize: isCupertino ? 15.5 : null,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    if (widget.summary != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        widget.summary!,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
          ),
          if (widget.badge != null) ...<Widget>[
            const SizedBox(width: 8),
            widget.badge!,
          ],
          const SizedBox(width: 4),
          AnimatedRotation(
            turns: widget.expanded ? 0.5 : 0.0,
            duration: effectiveDuration,
            curve: Curves.easeOutCubic,
            child: Icon(
              Icons.expand_more_rounded,
              size: 20,
              color: widget.highlighted ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    final highlightColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.05);

    final interactiveHeader = Semantics(
      button: true,
      expanded: widget.expanded,
      enabled: interactive,
      child: isCupertino
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown:
                  interactive ? (_) => setState(() => _pressed = true) : null,
              onTapUp:
                  interactive ? (_) => setState(() => _pressed = false) : null,
              onTapCancel:
                  interactive ? () => setState(() => _pressed = false) : null,
              onTap: interactive ? () => _handleToggle(hapticsEnabled) : null,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 80),
                color: (_pressed && interactive)
                    ? highlightColor
                    : Colors.transparent,
                child: headerRow,
              ),
            )
          : InkWell(
              onTap: interactive ? () => _handleToggle(hapticsEnabled) : null,
              child: headerRow,
            ),
    );

    final Widget expandedBody = widget.expanded
        ? Padding(
            padding: effectiveBodyPadding,
            child: widget.child,
          )
        : const SizedBox(width: double.infinity, height: 0);

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        interactiveHeader,
        if (effectiveDuration == Duration.zero)
          expandedBody
        else
          ClipRect(
            child: AnimatedSize(
              duration: effectiveDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: expandedBody,
            ),
          ),
      ],
    );

    final borderColor = widget.highlighted
        ? cs.primary.withValues(alpha: isDark ? 0.50 : 0.35)
        : cs.outlineVariant.withValues(
            alpha: isCupertino ? (isDark ? 0.30 : 0.35) : 0.65,
          );
    final side = BorderSide(
      color: borderColor,
      width: widget.highlighted
          ? (isCupertino ? 0.9 : 1.0)
          : morphTheme.hairlineWidth,
    );

    final Widget card;
    if (!isCupertino) {
      card = Material(
        color: widget.backgroundColor ??
            (widget.highlighted
                ? cs.surfaceContainer
                : cs.surfaceContainerLow),
        shape: RoundedRectangleBorder(
          borderRadius: effectiveRadius,
          side: side,
        ),
        clipBehavior: Clip.antiAlias,
        child: column,
      );
    } else {
      final cupertinoBg = widget.backgroundColor ??
          (isDark ? const Color(0xFF1C1C1E) : Colors.white);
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
        child: column,
      );
      card = effectiveSuperellipse
          ? ClipRSuperellipse(
              borderRadius: effectiveRadius,
              child: materialSurface,
            )
          : ClipRRect(
              borderRadius: effectiveRadius,
              child: materialSurface,
            );
    }

    if (widget.margin == EdgeInsets.zero) {
      return card;
    }
    return Padding(padding: widget.margin, child: card);
  }
}
