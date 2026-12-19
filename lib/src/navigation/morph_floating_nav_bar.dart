import 'dart:ui' show lerpDouble;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'morph_glass_surface.dart';
import 'morph_liquid_glass_shader.dart';
import 'morph_nav_models.dart';
import 'morph_nav_theme.dart';

/// Dual-island floating bottom navigation bar combining a pill tab dock on the
/// left (or full width when [action] is `null`) with an optional circular
/// action orb on the right.
///
/// Adapts between:
/// - [MorphUiStyle.cupertino]: frosted glass using a shared [BackdropGroup],
///   hairline highlight borders, and scale press feedback.
/// - [MorphUiStyle.material]: tonal elevation with anti-aliased `StadiumBorder`
///   clipping and native ink ripples (zero offscreen blur).
class MorphFloatingNavBar extends StatefulWidget {
  const MorphFloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.onDestinationReselected,
    this.action,
    this.style,
    this.enableHaptics,
    this.showBottomScrim = true,
    this.compact = false,
  }) : assert(
          destinations.length > 0,
          'MorphFloatingNavBar requires at least one destination.',
        );

  /// Top-level navigation destinations displayed inside the pill dock.
  final List<MorphNavDestination> destinations;

  /// Index of the currently active destination.
  final int selectedIndex;

  /// Invoked when the user selects a different destination via tap or drag.
  final ValueChanged<int> onDestinationSelected;

  /// Invoked when the user taps the already-selected destination (useful for
  /// scrolling the active tab back to top).
  final ValueChanged<int>? onDestinationReselected;

  /// Optional circular action orb rendered beside the pill dock.
  final MorphNavAction? action;

  /// Optional style override taking precedence over [MorphNavThemeData.style].
  final MorphUiStyle? style;

  /// Optional haptic toggle overriding [MorphNavThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether to paint a subtle pointer-transparent bottom fade gradient behind
  /// the floating islands for legibility as content scrolls underneath.
  final bool showBottomScrim;

  /// Whether to display the dock in its minimized icon-only compact form
  /// (typically driven by [AdaptiveMorphNavScaffold] when scrolling down).
  final bool compact;

  /// Fallback bottom scroll padding for standalone usage outside
  /// [AdaptiveMorphNavScaffold].
  ///
  /// When inside [AdaptiveMorphNavScaffold], prefer
  /// `MorphNavScope.bottomPaddingOf(context)` or
  /// `MorphNavScope.contentPaddingOf(context)` to avoid double padding.
  static double listBottomPadding(
    BuildContext context, {
    double extra = 24.0,
    double? railBreakpoint,
  }) {
    final navTheme = MorphNavThemeData.of(context);
    final breakpoint = railBreakpoint ?? navTheme.railBreakpoint;
    if (MediaQuery.sizeOf(context).width >= breakpoint) {
      return extra;
    }
    return navTheme.totalDockHeight +
        MediaQuery.paddingOf(context).bottom +
        extra;
  }

  @override
  State<MorphFloatingNavBar> createState() => _MorphFloatingNavBarState();
}

class _MorphFloatingNavBarState extends State<MorphFloatingNavBar>
    with SingleTickerProviderStateMixin {
  final BackdropKey _backdropKey = BackdropKey();
  late final AnimationController _indicatorController;

  bool _isDragging = false;
  int? _lastPreviewIndex;
  int? _pressedTab;
  bool _actionPressed = false;
  bool _listeningToShader = false;
  double _lastInnerWidth = 0.0;

  int get _maxIndex => widget.destinations.length - 1;

  int get _clampedSelectedIndex =>
      widget.selectedIndex.clamp(0, _maxIndex);

  @override
  void initState() {
    super.initState();
    _indicatorController = AnimationController.unbounded(
      vsync: this,
      value: _clampedSelectedIndex.toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant MorphFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final maxIdx = _maxIndex.toDouble();
    if (_indicatorController.value > maxIdx || _indicatorController.value < 0) {
      _indicatorController.value = _indicatorController.value.clamp(0.0, maxIdx);
    }
    final oldTarget = oldWidget.selectedIndex.clamp(
      0,
      oldWidget.destinations.length - 1,
    );
    final newTarget = _clampedSelectedIndex;
    if (!_isDragging &&
        (newTarget != oldTarget ||
            oldWidget.destinations.length != widget.destinations.length)) {
      _animateIndicatorTo(newTarget);
    }
  }

  void _syncShaderListener(bool wantsShader) {
    if (wantsShader && MorphLiquidGlassShader.isSupported) {
      if (!_listeningToShader) {
        MorphLiquidGlassShader.listenable.addListener(_onShaderReady);
        _listeningToShader = true;
      }
      if (!MorphLiquidGlassShader.isLoaded &&
          !MorphLiquidGlassShader.hasFailed) {
        MorphLiquidGlassShader.prewarm();
      }
    } else if (_listeningToShader) {
      MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
      _listeningToShader = false;
    }
  }

  void _onShaderReady() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    if (_listeningToShader) {
      MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
      _listeningToShader = false;
    }
    _indicatorController.dispose();
    super.dispose();
  }

  void _animateIndicatorTo(int target, {double velocity = 0.0}) {
    final disableAnimations =
        mounted && MediaQuery.disableAnimationsOf(context);
    final targetValue = target.toDouble();
    if (disableAnimations) {
      _indicatorController.stop();
      _indicatorController.value = targetValue;
      return;
    }
    final spring = MorphNavThemeData.of(context).indicatorSpring;
    final simulation = SpringSimulation(
      spring,
      _indicatorController.value,
      targetValue,
      velocity,
    );
    _indicatorController.animateWith(simulation);
  }

  bool _hapticsEnabled(BuildContext context) {
    return widget.enableHaptics ?? MorphNavThemeData.of(context).enableHaptics;
  }

  double _fractionFromLocalDx(double dx, double innerWidth, bool isRtl) {
    if (innerWidth <= 0 || widget.destinations.isEmpty) return 0.0;
    final count = widget.destinations.length;
    final effectiveDx = isRtl ? innerWidth - dx : dx;
    final itemWidth = innerWidth / count;
    final raw = (effectiveDx - itemWidth / 2) / itemWidth;
    return raw.clamp(0.0, _maxIndex.toDouble());
  }

  void _handleDragStart(
    DragStartDetails details,
    double innerWidth,
    bool isRtl,
  ) {
    _indicatorController.stop();
    final frac = _fractionFromLocalDx(details.localPosition.dx, innerWidth, isRtl);
    final preview = frac.round().clamp(0, _maxIndex);
    _indicatorController.value = frac;
    setState(() {
      _isDragging = true;
      _lastPreviewIndex = preview;
      _pressedTab = null;
    });
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    double innerWidth,
    bool isRtl,
  ) {
    final frac = _fractionFromLocalDx(details.localPosition.dx, innerWidth, isRtl);
    _indicatorController.value = frac;
    final preview = frac.round().clamp(0, _maxIndex);
    if (preview != _lastPreviewIndex) {
      if (_hapticsEnabled(context)) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _lastPreviewIndex = preview;
      });
    }
  }

  void _handleDragEnd(
    DragEndDetails details,
    double innerWidth,
    bool isRtl,
  ) {
    if (!_isDragging) return;
    final count = widget.destinations.length;
    final itemWidth = count > 0 ? innerWidth / count : 0.0;
    final currentFrac = _indicatorController.value.clamp(0.0, _maxIndex.toDouble());
    final rawVelocity = details.primaryVelocity ?? 0.0;
    final signedVelocityPx = isRtl ? -rawVelocity : rawVelocity;
    final velocityInItems = itemWidth > 0 ? signedVelocityPx / itemWidth : 0.0;
    final projected =
        (currentFrac + velocityInItems * 0.06).clamp(0.0, _maxIndex.toDouble());
    final target = projected.round().clamp(0, _maxIndex);

    setState(() {
      _isDragging = false;
      _lastPreviewIndex = null;
      _pressedTab = null;
    });

    _animateIndicatorTo(target, velocity: velocityInItems.clamp(-12.0, 12.0));
    if (target != _clampedSelectedIndex) {
      widget.onDestinationSelected(target);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    final target = _clampedSelectedIndex;
    setState(() {
      _isDragging = false;
      _lastPreviewIndex = null;
      _pressedTab = null;
    });
    _animateIndicatorTo(target);
  }

  void _handleTabTap(int index) {
    if (index == _clampedSelectedIndex) {
      if (_hapticsEnabled(context)) {
        HapticFeedback.selectionClick();
      }
      widget.onDestinationReselected?.call(index);
      return;
    }
    if (_hapticsEnabled(context)) {
      HapticFeedback.selectionClick();
    }
    widget.onDestinationSelected(index);
  }

  void _handleActionTap(MorphNavAction action) {
    if (!action.isInteractive) return;
    if (_hapticsEnabled(context)) {
      HapticFeedback.lightImpact();
    }
    action.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final navTheme = MorphNavThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final wantsLiquidShader = isCupertino &&
        navTheme.glassEffect == MorphGlassEffect.shader;
    _syncShaderListener(wantsLiquidShader);
    final usingLiquidShader = wantsLiquidShader &&
        MorphLiquidGlassShader.isSupported &&
        MorphLiquidGlassShader.isLoaded;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final bg = theme.scaffoldBackgroundColor;

    final islandsRow = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.compact ? 0.0 : 1.0),
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, expandFactor, _) {
        final currentBarHeight = lerpDouble(
          navTheme.compactBarHeight,
          navTheme.barHeight,
          expandFactor,
        )!;
        final currentActionSize = lerpDouble(
          navTheme.compactActionButtonSize,
          navTheme.actionButtonSize,
          expandFactor,
        )!;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: currentBarHeight,
                child: _buildDock(
                  context,
                  navTheme: navTheme,
                  cs: cs,
                  isDark: isDark,
                  isCupertino: isCupertino,
                  disableAnimations: disableAnimations,
                  isRtl: isRtl,
                  barHeight: currentBarHeight,
                  expandFactor: expandFactor,
                  usingLiquidShader: usingLiquidShader,
                ),
              ),
            ),
            if (widget.action != null) ...<Widget>[
              SizedBox(width: navTheme.islandGap),
              _buildActionOrb(
                context,
                action: widget.action!,
                navTheme: navTheme,
                cs: cs,
                isDark: isDark,
                isCupertino: isCupertino,
                disableAnimations: disableAnimations,
                size: currentActionSize,
                usingLiquidShader: usingLiquidShader,
              ),
            ],
          ],
        );
      },
    );

    final Widget groupedRow = isCupertino
        ? BackdropGroup(backdropKey: _backdropKey, child: islandsRow)
        : islandsRow;

    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          if (widget.showBottomScrim)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        bg.withValues(alpha: 0.0),
                        bg.withValues(
                          alpha: isCupertino
                              ? (usingLiquidShader ? 0.10 : 0.54)
                              : 0.70,
                        ),
                        bg.withValues(
                          alpha: isCupertino
                              ? (usingLiquidShader ? 0.26 : 0.84)
                              : 0.90,
                        ),
                      ],
                      stops: const <double>[0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                navTheme.horizontalMargin,
                navTheme.topPadding,
                navTheme.horizontalMargin,
                navTheme.bottomMargin,
              ),
              child: groupedRow,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDock(
    BuildContext context, {
    required MorphNavThemeData navTheme,
    required ColorScheme cs,
    required bool isDark,
    required bool isCupertino,
    required bool disableAnimations,
    required bool isRtl,
    required double barHeight,
    required double expandFactor,
    required bool usingLiquidShader,
  }) {
    final pillRadius = BorderRadius.circular(barHeight / 2);
    final indicatorRadius = BorderRadius.circular((barHeight - 8) / 2);

    final Decoration pillDecoration;
    if (isCupertino) {
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: usingLiquidShader
            ? (isDark
                ? <Color>[
                    Colors.white.withValues(alpha: 0.26),
                    Colors.white.withValues(alpha: 0.14),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.54),
                    Colors.white.withValues(alpha: 0.32),
                  ])
            : (isDark
                ? <Color>[
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.12),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.92),
                    Colors.white.withValues(alpha: 0.72),
                  ]),
      );
      final side = BorderSide(
        color: Colors.white.withValues(alpha: isDark ? 0.24 : 0.94),
        width: 0.7,
      );
      final shadows = <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.08),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
      pillDecoration = navTheme.useSuperellipse
          ? ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: indicatorRadius,
                side: side,
              ),
              gradient: gradient,
              shadows: shadows,
            )
          : BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: gradient,
              border: Border.fromBorderSide(side),
              boxShadow: shadows,
            );
    } else {
      pillDecoration = BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      );
    }

    final innerContent = Padding(
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = widget.destinations.length;
          final innerWidth = constraints.maxWidth;
          _lastInnerWidth = innerWidth;
          final itemWidth = count > 0 ? innerWidth / count : 0.0;
          final maxIdx = _maxIndex.toDouble();
          final previewIndex =
              _isDragging ? (_lastPreviewIndex ?? _clampedSelectedIndex) : _clampedSelectedIndex;

          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerCancel: (_) => _handleDragCancel(),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (d) =>
                  _handleDragStart(d, innerWidth, isRtl),
              onHorizontalDragUpdate: (d) =>
                  _handleDragUpdate(d, innerWidth, isRtl),
              onHorizontalDragEnd: (d) =>
                  _handleDragEnd(d, _lastInnerWidth, isRtl),
              onHorizontalDragCancel: _handleDragCancel,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _indicatorController,
                    child: AnimatedScale(
                      scale: _isDragging && !disableAnimations ? 1.04 : 1.0,
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      curve: Curves.easeOutCubic,
                      child: DecoratedBox(decoration: pillDecoration),
                    ),
                    builder: (context, child) {
                      final frac = _indicatorController.value.clamp(0.0, maxIdx);
                      return PositionedDirectional(
                        start: frac * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: child!,
                      );
                    },
                  ),
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < count; i++)
                        Expanded(
                          child: _buildTabItem(
                            context,
                            index: i,
                            destination: widget.destinations[i],
                            selected: i == previewIndex,
                            cs: cs,
                            isDark: isDark,
                            isCupertino: isCupertino,
                            disableAnimations: disableAnimations,
                            expandFactor: expandFactor,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    return MorphGlassSurface(
      style: widget.style,
      blurSigma: navTheme.blurSigma,
      isCircle: false,
      borderRadius: isCupertino ? pillRadius : null,
      child: innerContent,
    );
  }

  Widget _buildTabItem(
    BuildContext context, {
    required int index,
    required MorphNavDestination destination,
    required bool selected,
    required ColorScheme cs,
    required bool isDark,
    required bool isCupertino,
    required bool disableAnimations,
    required double expandFactor,
  }) {
    final Color fg;
    if (isCupertino) {
      fg = selected
          ? cs.primary
          : cs.onSurface.withValues(alpha: isDark ? 0.72 : 0.64);
    } else {
      fg = selected ? cs.onSecondaryContainer : cs.onSurfaceVariant;
    }

    final iconSize = lerpDouble(22.0, 21.0, expandFactor)!;
    final iconWidget = Icon(
      destination.iconFor(selected: selected),
      size: iconSize,
      color: fg,
    );

    final Widget badgedIcon = destination.badge == null
        ? iconWidget
        : Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              iconWidget,
              PositionedDirectional(
                top: -4,
                end: -7,
                child: destination.badge!,
              ),
            ],
          );

    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 10.5,
          height: 1.15,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: fg,
        ) ??
        TextStyle(
          fontSize: 10.5,
          height: 1.15,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: fg,
        );

    final content = Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          badgedIcon,
          if (expandFactor > 0.01)
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: expandFactor,
                child: Opacity(
                  opacity: expandFactor.clamp(0.0, 1.0),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        destination.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: labelStyle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final Widget interactive;
    if (isCupertino) {
      interactive = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressedTab = index),
        onTapUp: (_) {
          if (_pressedTab == index) {
            setState(() => _pressedTab = null);
          }
        },
        onTapCancel: () {
          if (_pressedTab == index) {
            setState(() => _pressedTab = null);
          }
        },
        onTap: () => _handleTabTap(index),
        child: AnimatedScale(
          scale: _pressedTab == index && !disableAnimations ? 0.92 : 1.0,
          duration:
              disableAnimations ? Duration.zero : const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: content,
        ),
      );
    } else {
      interactive = Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _handleTabTap(index),
          child: content,
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: destination.semanticLabel ?? destination.label,
      child: interactive,
    );
  }

  Widget _buildActionOrb(
    BuildContext context, {
    required MorphNavAction action,
    required MorphNavThemeData navTheme,
    required ColorScheme cs,
    required bool isDark,
    required bool isCupertino,
    required bool disableAnimations,
    required double size,
    required bool usingLiquidShader,
  }) {
    final interactive = action.isInteractive;
    final isPrimary = action.prominence == MorphNavActionProminence.primary;

    final Color iconColor;
    final List<Color>? cupertinoGradient;
    final Color? cupertinoBorder;
    final List<BoxShadow>? cupertinoShadows;
    final Color materialBg;
    final BorderSide materialSide;
    final double materialElevation;
    final Color materialShadow;

    if (isPrimary) {
      iconColor = isCupertino ? cs.onPrimary : cs.onPrimaryContainer;
      cupertinoGradient = usingLiquidShader
          ? <Color>[
              cs.primary.withValues(alpha: action.enabled ? 0.88 : 0.42),
              cs.primary.withValues(alpha: action.enabled ? 0.72 : 0.30),
            ]
          : <Color>[
              cs.primary.withValues(alpha: action.enabled ? 0.95 : 0.45),
              cs.primary.withValues(alpha: action.enabled ? 0.80 : 0.35),
            ];
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.28 : 0.48);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: cs.primary.withValues(alpha: isDark ? 0.42 : 0.28),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
      materialBg = action.enabled
          ? cs.primaryContainer
          : cs.surfaceContainerHigh;
      materialSide = BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.40),
        width: 0.5,
      );
      materialElevation = action.enabled ? 3.0 : 0.0;
      materialShadow = cs.shadow.withValues(alpha: isDark ? 0.42 : 0.18);
    } else {
      iconColor = isCupertino
          ? (isDark ? Colors.white : cs.primary)
          : cs.onSecondaryContainer;
      cupertinoGradient = usingLiquidShader
          ? (isDark
              ? <Color>[
                  cs.primary.withValues(alpha: action.enabled ? 0.42 : 0.22),
                  cs.primary.withValues(alpha: action.enabled ? 0.24 : 0.14),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.26),
                  Colors.white.withValues(alpha: 0.12),
                ])
          : (isDark
              ? <Color>[
                  cs.primary.withValues(alpha: action.enabled ? 0.72 : 0.36),
                  cs.primary.withValues(alpha: action.enabled ? 0.48 : 0.24),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.80),
                  Colors.white.withValues(alpha: 0.58),
                ]);
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.26 : 0.90);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.13),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
      materialBg = action.enabled
          ? cs.secondaryContainer
          : cs.surfaceContainerHigh;
      materialSide = BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.45),
        width: 0.6,
      );
      materialElevation = action.enabled ? 2.0 : 0.0;
      materialShadow = cs.shadow.withValues(alpha: isDark ? 0.35 : 0.15);
    }

    final Widget innerGlyph;
    if (action.loading) {
      innerGlyph = SizedBox(
        key: const ValueKey<String>('morph_action_loading'),
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: iconColor,
        ),
      );
    } else if (action.child != null) {
      innerGlyph = KeyedSubtree(
        key: const ValueKey<String>('morph_action_custom'),
        child: action.child!,
      );
    } else {
      innerGlyph = Icon(
        action.icon,
        key: ValueKey<Object>(action.icon),
        size: 25,
        color: action.enabled ? iconColor : iconColor.withValues(alpha: 0.38),
      );
    }

    final animatedGlyph = AnimatedSwitcher(
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.80, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: innerGlyph,
    );

    final Widget orbChild = isCupertino
        ? Center(child: animatedGlyph)
        : Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: interactive ? () => _handleActionTap(action) : null,
              child: Center(child: animatedGlyph),
            ),
          );

    final Widget surface = SizedBox(
      width: size,
      height: size,
      child: MorphGlassSurface(
        style: widget.style,
        blurSigma: navTheme.blurSigma,
        isCircle: true,
        materialColor: materialBg,
        materialBorderSide: materialSide,
        materialElevation: materialElevation,
        materialShadowColor: materialShadow,
        cupertinoGradientColors: cupertinoGradient,
        cupertinoBorderColor: cupertinoBorder,
        cupertinoShadows: cupertinoShadows,
        child: orbChild,
      ),
    );

    final Widget wrapped = isCupertino
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: interactive
                ? (_) => setState(() => _actionPressed = true)
                : null,
            onTapUp: interactive
                ? (_) => setState(() => _actionPressed = false)
                : null,
            onTapCancel: interactive
                ? () => setState(() => _actionPressed = false)
                : null,
            onTap: interactive ? () => _handleActionTap(action) : null,
            child: AnimatedScale(
              scale: _actionPressed && interactive && !disableAnimations
                  ? 0.92
                  : 1.0,
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: surface,
            ),
          )
        : surface;

    return Semantics(
      button: true,
      enabled: interactive,
      label: action.semanticLabel ?? action.tooltip,
      child: Tooltip(
        message: action.tooltip,
        child: wrapped,
      ),
    );
  }
}
