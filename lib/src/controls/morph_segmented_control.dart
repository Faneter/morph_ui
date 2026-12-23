import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_sliding_gesture_layer.dart';
import '../foundation/morph_sliding_pill_controller.dart';
import '../foundation/morph_surface_geometry.dart';
import '../foundation/morph_theme.dart';
import 'morph_segment_option.dart';

/// Dual-style adaptive segmented control backed by a shared second-order spring
/// physics controller.
///
/// - In [MorphUiStyle.material], renders a tonal outlined track with a sliding
///   `secondaryContainer` indicator, optional selection checkmark, and native
///   [InkWell] ripples with zero backdrop blur.
/// - In [MorphUiStyle.cupertino], renders a continuous superellipse sliding
///   track (optionally backed by [MorphGlassSurface] when [useGlassTrack] is
///   `true`) with a lifted spring-driven thumb, RTL mirroring, and
///   `PointerCancelEvent`-safe drag handling.
class MorphSegmentedControl<T extends Object> extends StatefulWidget {
  const MorphSegmentedControl({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.style,
    this.compact = false,
    this.showSelectedIcon = true,
    this.enableDrag = true,
    this.enableHaptics,
    this.expand = true,
    this.useSuperellipse,
    this.useGlassTrack = false,
    this.glassEffect,
    this.iconSize,
    this.borderRadius,
  }) : assert(options.length > 0, 'options must not be empty.');

  /// Segments displayed in order from logical start to end.
  final List<MorphSegmentOption<T>> options;

  /// Currently selected segment value.
  final T selectedValue;

  /// Callback invoked when the user selects a different enabled segment.
  /// Passing `null` disables the entire control.
  final ValueChanged<T>? onChanged;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Uses denser height, padding, and typography for toolbars and sheets.
  final bool compact;

  /// Shows a leading checkmark (`Icons.check_rounded`) on the selected segment
  /// in [MorphUiStyle.material]. Ignored in [MorphUiStyle.cupertino].
  final bool showSelectedIcon;

  /// Enables horizontal drag scrubbing across segments when interactive.
  final bool enableDrag;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Expands to fill bounded parent width when `true`; sizes intrinsically to
  /// equal-width slots when `false` or inside an unbounded parent.
  final bool expand;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Renders the Cupertino track with [MorphGlassSurface] instead of a
  /// lightweight translucent fill. Always ignored in Material mode.
  final bool useGlassTrack;

  /// Optional glass effect override forwarded to [MorphGlassSurface] when
  /// [useGlassTrack] is `true`.
  final MorphGlassEffect? glassEffect;

  /// Optional icon size overriding the style/density default.
  final double? iconSize;

  /// Optional outer corner radius override.
  final BorderRadius? borderRadius;

  @override
  State<MorphSegmentedControl<T>> createState() =>
      _MorphSegmentedControlState<T>();
}

class _MorphSegmentedControlState<T extends Object>
    extends State<MorphSegmentedControl<T>>
    with SingleTickerProviderStateMixin {
  late final MorphSlidingPillController _controller;
  int? _previewIndex;

  int _indexForValue(List<MorphSegmentOption<T>> options, T value) {
    final index = options.indexWhere((option) => option.value == value);
    return index >= 0 ? index : 0;
  }

  int get _selectedIndex => _indexForValue(widget.options, widget.selectedValue);

  @override
  void initState() {
    super.initState();
    _controller = MorphSlidingPillController(
      vsync: this,
      initialIndex: _selectedIndex,
      itemCount: widget.options.length,
      enableLift: true,
      overscrollLimit: 0.14,
      overscrollScale: 0.32,
    );
  }

  @override
  void didUpdateWidget(covariant MorphSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final morphTheme = MorphThemeData.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller.updateConfig(
      itemCount: widget.options.length,
      settleSpring: morphTheme.defaultSpring,
    );
    final oldIndex =
        _indexForValue(oldWidget.options, oldWidget.selectedValue);
    final newIndex = _selectedIndex;
    if (oldIndex != newIndex ||
        oldWidget.options.length != widget.options.length) {
      _previewIndex = null;
      _controller.animateToIndex(
        newIndex,
        disableAnimations: disableAnimations,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handlePreviewIndexChanged(int? preview) {
    if (!mounted || _previewIndex == preview) return;
    setState(() => _previewIndex = preview);
  }

  void _handleTap(int index, {required bool hapticsEnabled}) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final option = widget.options[index];
    if (!option.enabled || option.value == widget.selectedValue) return;
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    onChanged(option.value);
  }

  void _handleDragSelect(int index, {required bool disableAnimations}) {
    final onChanged = widget.onChanged;
    if (onChanged == null ||
        index < 0 ||
        index >= widget.options.length ||
        !widget.options[index].enabled) {
      _controller.animateToIndex(
        _selectedIndex,
        disableAnimations: disableAnimations,
      );
      return;
    }
    final option = widget.options[index];
    if (option.value != widget.selectedValue) {
      onChanged(option.value);
    }
  }

  double _computePreferredWidth(
    BuildContext context, {
    required TextStyle baseStyle,
    required TextDirection textDirection,
    required double iconSize,
    required double iconGap,
    required double segmentHorizontalPadding,
    required double trackHorizontalInset,
    required bool reserveSelectedCheckmark,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    double maxSlotWidth = 0.0;
    for (final option in widget.options) {
      final painter = TextPainter(
        text: TextSpan(text: option.label, style: baseStyle),
        maxLines: 1,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      final textWidth = painter.width;
      painter.dispose();

      final hasIcon = option.icon != null || reserveSelectedCheckmark;
      final slotWidth = segmentHorizontalPadding * 2 +
          textWidth +
          (hasIcon ? iconSize + iconGap : 0.0);
      if (slotWidth > maxSlotWidth) {
        maxSlotWidth = slotWidth;
      }
    }
    return maxSlotWidth * widget.options.length + trackHorizontalInset * 2;
  }

  Widget _wrapSegmentSemantics({
    required MorphSegmentOption<T> option,
    required bool selected,
    required bool enabled,
    required Widget child,
  }) {
    final semantics = Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: option.semanticLabel ?? option.label,
      child: child,
    );
    final tooltip = option.tooltip;
    if (tooltip != null && tooltip.isNotEmpty) {
      return Tooltip(message: tooltip, child: semantics);
    }
    return semantics;
  }

  Widget _buildSegmentContent({
    required MorphSegmentOption<T> option,
    required bool isSelected,
    required bool segmentEnabled,
    required bool isCupertino,
    required Color foregroundColor,
    required TextStyle textStyle,
    required double iconSize,
    required double iconGap,
    required double horizontalPadding,
  }) {
    final IconData? resolvedIcon;
    if (!isCupertino && isSelected && widget.showSelectedIcon) {
      resolvedIcon = Icons.check_rounded;
    } else {
      resolvedIcon = option.icon;
    }

    final effectiveColor = segmentEnabled
        ? foregroundColor
        : foregroundColor.withValues(alpha: 0.38);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (resolvedIcon != null) ...<Widget>[
              Icon(resolvedIcon, size: iconSize, color: effectiveColor),
              SizedBox(width: iconGap),
            ],
            Flexible(
              child: Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: textStyle.copyWith(color: effectiveColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClipped({
    required bool useSuperellipse,
    required BorderRadius borderRadius,
    required Widget child,
  }) {
    if (useSuperellipse) {
      return ClipRSuperellipse(borderRadius: borderRadius, child: child);
    }
    return ClipRRect(borderRadius: borderRadius, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final useSuperellipse = widget.useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final textDirection = Directionality.of(context);
    final isRtl = textDirection == TextDirection.rtl;

    _controller.updateConfig(
      itemCount: widget.options.length,
      settleSpring: morphTheme.defaultSpring,
    );

    final trackHeight = widget.compact ? 34.0 : 40.0;
    final cupertinoInset = widget.compact ? 2.5 : 3.0;
    final effectiveIconSize = widget.iconSize ??
        (isCupertino
            ? (widget.compact ? 15.0 : 16.0)
            : (widget.compact ? 16.0 : 18.0));
    final iconGap = widget.compact ? 4.0 : 6.0;
    final horizontalPadding = widget.compact ? 10.0 : 14.0;
    final fontSize = isCupertino
        ? (widget.compact ? 12.5 : 13.5)
        : (widget.compact ? 13.0 : 14.0);
    final baseFontFamily = theme.textTheme.labelLarge?.fontFamily;
    final baseTextStyle = TextStyle(
      fontFamily: baseFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.15,
    );
    final trackHorizontalInset = isCupertino ? cupertinoInset : 0.0;

    final preferredWidth = _computePreferredWidth(
      context,
      baseStyle: baseTextStyle,
      textDirection: textDirection,
      iconSize: effectiveIconSize,
      iconGap: iconGap,
      segmentHorizontalPadding: horizontalPadding,
      trackHorizontalInset: trackHorizontalInset,
      reserveSelectedCheckmark: !isCupertino && widget.showSelectedIcon,
    );

    final count = widget.options.length;
    final selectedIndex = _selectedIndex;
    final activeIndex = _previewIndex ?? selectedIndex;
    final controlEnabled = widget.onChanged != null;
    final dragActive =
        widget.enableDrag && controlEnabled && count > 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double resolvedWidth;
        if (widget.expand && constraints.hasBoundedWidth) {
          resolvedWidth = constraints.maxWidth;
        } else if (constraints.hasBoundedWidth) {
          resolvedWidth =
              preferredWidth.clamp(constraints.minWidth, constraints.maxWidth);
        } else {
          resolvedWidth =
              preferredWidth.clamp(constraints.minWidth, double.infinity);
        }

        final innerWidth =
            math.max(0.0, resolvedWidth - trackHorizontalInset * 2);
        final itemWidth = count > 0 ? innerWidth / count : 0.0;

        if (!isCupertino) {
          final outerRadius = widget.borderRadius ??
              BorderRadius.circular(morphTheme.pillRadius);
          final borderColor = controlEnabled
              ? cs.outline
              : cs.outline.withValues(alpha: 0.38);

          Widget innerContent = Stack(
            children: <Widget>[
              // Sliding M3 tonal indicator (no lift expansion in Material).
              if (itemWidth > 0)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final clampedPos = disableAnimations
                        ? selectedIndex.toDouble()
                        : _controller.position
                            .clamp(0.0, math.max(0, count - 1).toDouble());
                    final indicatorStart = clampedPos * itemWidth;
                    return PositionedDirectional(
                      start: indicatorStart,
                      top: 0,
                      bottom: 0,
                      width: itemWidth,
                      child: ColoredBox(
                        color: controlEnabled
                            ? cs.secondaryContainer
                            : cs.onSurface.withValues(alpha: 0.08),
                      ),
                    );
                  },
                ),
              // Subtle vertical dividers between unselected adjacent slots.
              if (count > 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < count; i++)
                          Expanded(
                            child: i == count - 1
                                ? const SizedBox.shrink()
                                : Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Container(
                                      width: 1.0,
                                      color: (i == activeIndex ||
                                              i + 1 == activeIndex)
                                          ? Colors.transparent
                                          : cs.outlineVariant.withValues(
                                              alpha: controlEnabled
                                                  ? 0.85
                                                  : 0.35,
                                            ),
                                    ),
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
              // Interactive segments with native Material ink ripples.
              Row(
                children: <Widget>[
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: _wrapSegmentSemantics(
                        option: widget.options[i],
                        selected: i == selectedIndex,
                        enabled: controlEnabled && widget.options[i].enabled,
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: (controlEnabled && widget.options[i].enabled)
                                ? () => _handleTap(
                                      i,
                                      hapticsEnabled: hapticsEnabled,
                                    )
                                : null,
                            child: _buildSegmentContent(
                              option: widget.options[i],
                              isSelected: i == selectedIndex,
                              segmentEnabled:
                                  controlEnabled && widget.options[i].enabled,
                              isCupertino: false,
                              foregroundColor: i == activeIndex
                                  ? cs.onSecondaryContainer
                                  : cs.onSurface,
                              textStyle: baseTextStyle.copyWith(
                                fontWeight: i == activeIndex
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              iconSize: effectiveIconSize,
                              iconGap: iconGap,
                              horizontalPadding: horizontalPadding,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );

          if (dragActive) {
            innerContent = MorphSlidingGestureLayer(
              controller: _controller,
              itemCount: count,
              selectedIndex: selectedIndex,
              innerWidth: innerWidth,
              onSelected: (index) => _handleDragSelect(
                index,
                disableAnimations: disableAnimations,
              ),
              onPreviewIndexChanged: _handlePreviewIndexChanged,
              enablePressPreview: false,
              enableHaptics: hapticsEnabled,
              disableAnimations: disableAnimations,
              isRtl: isRtl,
              child: innerContent,
            );
          }

          return SizedBox(
            width: resolvedWidth,
            height: trackHeight,
            child: Material(
              color: cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: outerRadius,
                side: BorderSide(
                  color: borderColor,
                  width: morphTheme.hairlineWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: innerContent,
            ),
          );
        }

        // Cupertino style: continuous superellipse track + spring-driven thumb.
        final outerRadius = widget.borderRadius ??
            BorderRadius.circular(widget.compact ? 10.0 : 12.0);
        final innerRadiusValue =
            math.max(0.0, outerRadius.topLeft.x - cupertinoInset);
        final thumbRadius = BorderRadius.circular(innerRadiusValue);
        final innerHeight = math.max(0.0, trackHeight - cupertinoInset * 2);

        final trackFill =
            isDark ? const Color(0x3D767680) : const Color(0x1F767680);
        final trackRimColor =
            Colors.white.withValues(alpha: isDark ? 0.10 : 0.35);
        final thumbFill = isDark
            ? Color.lerp(const Color(0xFF636366), Colors.white, 0.04)!
            : Colors.white;

        Widget innerContent = Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            // Subtle vertical separators between unselected adjacent slots.
            if (count > 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: Row(
                    children: <Widget>[
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: i == count - 1
                              ? const SizedBox.shrink()
                              : Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Container(
                                    width: 0.5,
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 7.0,
                                    ),
                                    color: (i == activeIndex ||
                                            i + 1 == activeIndex)
                                        ? Colors.transparent
                                        : cs.outlineVariant
                                            .withValues(alpha: 0.45),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
              ),
            // Refined spring-driven sliding thumb (moderate lift tailored for controls).
            if (itemWidth > 0)
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final liftVal = disableAnimations
                      ? 0.0
                      : _controller.lift.clamp(0.0, 1.15);
                  final lag = disableAnimations
                      ? 0.0
                      : (_controller.position - _controller.trailPosition)
                          .clamp(-0.35, 0.35);
                  final over = disableAnimations ? 0.0 : _controller.overscroll;
                  final normOver = _controller.overscrollLimit > 0.0
                      ? (over.abs() / _controller.overscrollLimit)
                          .clamp(0.0, 1.0)
                      : 0.0;
                  final absVel = disableAnimations
                      ? 0.0
                      : (_controller.velocity.abs() * 0.14).clamp(0.0, 1.0);

                  final centerFromStart =
                      (_controller.position + 0.5 + over) * itemWidth -
                          lag * itemWidth * 0.20;
                  final thumbWidth = (itemWidth * (1.0 + 0.03 * liftVal) +
                          lag.abs() * itemWidth * 0.35) *
                      (1.0 + 0.04 * absVel) *
                      (1.0 - 0.10 * normOver);
                  final thumbHeight = innerHeight *
                      (1.0 + 0.06 * liftVal) /
                      (1.0 + 0.08 * absVel);
                  final leftFromStart = centerFromStart - thumbWidth / 2;
                  final top = (innerHeight - thumbHeight) / 2;

                  final shadows = <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark
                            ? (0.28 + 0.10 * liftVal)
                            : (0.10 + 0.06 * liftVal),
                      ),
                      blurRadius: 6.0 + 4.0 * liftVal,
                      offset: Offset(0, 1.5 + 1.5 * liftVal),
                    ),
                    if (!isDark)
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 1.0,
                        offset: const Offset(0, 0.5),
                      ),
                  ];

                  return PositionedDirectional(
                    start: leftFromStart,
                    top: top,
                    width: thumbWidth,
                    height: thumbHeight,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: MorphHollowShadowPainter(
                          shadows: shadows,
                          isCircle: false,
                          useSuperellipse: useSuperellipse,
                          borderRadius: thumbRadius,
                          textDirection: textDirection,
                        ),
                        foregroundPainter: MorphGlassRimPainter(
                          isCircle: false,
                          useSuperellipse: useSuperellipse,
                          borderRadius: thumbRadius,
                          textDirection: textDirection,
                          isRtl: isRtl,
                          isDark: isDark,
                          drawOuterContour: !isDark,
                          rimColor: Colors.white.withValues(
                            alpha: isDark ? 0.22 : 0.72,
                          ),
                          rimWidth: isDark ? 0.65 : 0.85,
                          outerContourColor:
                              Colors.black.withValues(alpha: 0.06),
                          outerContourWidth: 0.5,
                        ),
                        child: _buildClipped(
                          useSuperellipse: useSuperellipse,
                          borderRadius: thumbRadius,
                          child: ColoredBox(
                            color: controlEnabled
                                ? thumbFill
                                : thumbFill.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            // Segment tap targets & labels.
            Row(
              children: <Widget>[
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: _wrapSegmentSemantics(
                      option: widget.options[i],
                      selected: i == selectedIndex,
                      enabled: controlEnabled && widget.options[i].enabled,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: (controlEnabled && widget.options[i].enabled)
                            ? () => _handleTap(
                                  i,
                                  hapticsEnabled: hapticsEnabled,
                                )
                            : null,
                        child: _buildSegmentContent(
                          option: widget.options[i],
                          isSelected: i == selectedIndex,
                          segmentEnabled:
                              controlEnabled && widget.options[i].enabled,
                          isCupertino: true,
                          foregroundColor: i == activeIndex
                              ? cs.onSurface
                              : cs.onSurfaceVariant,
                          textStyle: baseTextStyle.copyWith(
                            fontWeight: i == activeIndex
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                          iconSize: effectiveIconSize,
                          iconGap: iconGap,
                          horizontalPadding: horizontalPadding,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );

        if (dragActive) {
          innerContent = MorphSlidingGestureLayer(
            controller: _controller,
            itemCount: count,
            selectedIndex: selectedIndex,
            innerWidth: innerWidth,
            onSelected: (index) => _handleDragSelect(
              index,
              disableAnimations: disableAnimations,
            ),
            onPreviewIndexChanged: _handlePreviewIndexChanged,
            enablePressPreview: true,
            enableHaptics: hapticsEnabled,
            disableAnimations: disableAnimations,
            isRtl: isRtl,
            child: innerContent,
          );
        }

        final Widget trackBackground = widget.useGlassTrack
            ? MorphGlassSurface(
                style: MorphUiStyle.cupertino,
                glassEffect: widget.glassEffect,
                useSuperellipse: useSuperellipse,
                borderRadius: outerRadius,
                cupertinoGradientColors: isDark
                    ? <Color>[
                        const Color(0xFF767680).withValues(alpha: 0.28),
                        const Color(0xFF767680).withValues(alpha: 0.18),
                      ]
                    : <Color>[
                        const Color(0xFF767680).withValues(alpha: 0.16),
                        const Color(0xFF767680).withValues(alpha: 0.10),
                      ],
                cupertinoBorderColor: trackRimColor,
                cupertinoBorderWidth: morphTheme.hairlineWidth,
                child: const SizedBox.expand(),
              )
            : _buildClipped(
                useSuperellipse: useSuperellipse,
                borderRadius: outerRadius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: trackFill,
                    border: Border.all(
                      color: trackRimColor,
                      width: morphTheme.hairlineWidth,
                    ),
                    borderRadius: useSuperellipse ? null : outerRadius,
                  ),
                  child: const SizedBox.expand(),
                ),
              );

        return SizedBox(
          width: resolvedWidth,
          height: trackHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(child: trackBackground),
              Padding(
                padding: EdgeInsets.all(cupertinoInset),
                child: innerContent,
              ),
            ],
          ),
        );
      },
    );
  }
}
