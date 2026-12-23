import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'dart:ui' as ui show FragmentShader;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_liquid_glass_shader.dart';
import '../foundation/morph_theme.dart';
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
    with TickerProviderStateMixin {
  final BackdropKey _backdropKey = BackdropKey();
  final GlobalKey _dockKey = GlobalKey(debugLabel: 'MorphFloatingNavBarDock');
  final _PhysicsNotifier _physicsNotifier = _PhysicsNotifier();
  late final Ticker _physicsTicker;

  // Coupled 2nd-order spring physics state.
  late double _tabPos;
  double _tabVel = 0.0;
  late double _targetTabPos;
  late double _trailPos;
  double _trailVel = 0.0;
  double _lift = 0.0;
  double _liftVel = 0.0;
  double _targetLift = 0.0;
  double _overscroll = 0.0;
  double _overVel = 0.0;
  double _targetOver = 0.0;
  Duration? _lastTickElapsed;

  // Active spring stiffness/damping cached from theme for ticker ticks.
  double _settleStiffness = 420.0;
  double _settleDamping = 32.0;

  // On-demand sibling-layer refractive droplet shader (Route B).
  ui.FragmentShader? _dropletShader;
  Offset _dockGlobalOrigin = Offset.zero;
  Size _dockSize = Size.zero;
  bool _dockMeasureScheduled = false;

  int? _activePointerId;
  double _pointerDownDx = 0.0;
  bool _isDragging = false;
  int? _lastPreviewIndex;
  bool _actionPressed = false;
  bool _listeningToShader = false;
  double _lastInnerWidth = 0.0;

  int get _maxIndex => widget.destinations.length - 1;

  int get _clampedSelectedIndex =>
      widget.selectedIndex.clamp(0, _maxIndex);

  @override
  void initState() {
    super.initState();
    final initial = _clampedSelectedIndex.toDouble();
    _tabPos = initial;
    _targetTabPos = initial;
    _trailPos = initial;
    _physicsTicker = createTicker(_onPhysicsTick);
  }

  @override
  void didUpdateWidget(covariant MorphFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final maxIdx = _maxIndex.toDouble();
    if (_tabPos > maxIdx || _tabPos < 0) {
      _tabPos = _tabPos.clamp(0.0, maxIdx);
      _trailPos = _tabPos;
    }
    if (_targetTabPos > maxIdx || _targetTabPos < 0) {
      _targetTabPos = _targetTabPos.clamp(0.0, maxIdx);
    }
    final oldTarget = oldWidget.selectedIndex.clamp(
      0,
      oldWidget.destinations.length - 1,
    );
    final newTarget = _clampedSelectedIndex;
    if (!_isDragging &&
        (newTarget != oldTarget ||
            oldWidget.destinations.length != widget.destinations.length)) {
      if (_activePointerId == null) {
        _lastPreviewIndex = null;
      }
      _animateIndicatorTo(newTarget);
    }
  }

  void _syncShaderLifecycle(bool wantsShader) {
    if (wantsShader && MorphLiquidGlassShader.isSupported) {
      if (!_listeningToShader) {
        MorphLiquidGlassShader.listenable.addListener(_onShaderReady);
        _listeningToShader = true;
      }
      if (!MorphLiquidGlassShader.isLoaded &&
          !MorphLiquidGlassShader.hasFailed) {
        MorphLiquidGlassShader.prewarm();
      }
    } else {
      if (_listeningToShader) {
        MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
        _listeningToShader = false;
      }
      _disposeDropletShader();
    }
  }

  void _disposeDropletShader() {
    _dropletShader?.dispose();
    _dropletShader = null;
  }

  void _onShaderReady() {
    if (!mounted) return;
    setState(() {});
  }

  void _scheduleDockMeasure() {
    if (_dockMeasureScheduled) return;
    _dockMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dockMeasureScheduled = false;
      if (!mounted) return;
      final ro = _dockKey.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) return;
      final origin = ro.localToGlobal(Offset.zero);
      final size = ro.size;
      if ((origin.dx - _dockGlobalOrigin.dx).abs() > 0.5 ||
          (origin.dy - _dockGlobalOrigin.dy).abs() > 0.5 ||
          (size.width - _dockSize.width).abs() > 0.5 ||
          (size.height - _dockSize.height).abs() > 0.5) {
        setState(() {
          _dockGlobalOrigin = origin;
          _dockSize = size;
        });
      }
    });
  }

  @override
  void dispose() {
    if (_listeningToShader) {
      MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
      _listeningToShader = false;
    }
    _physicsTicker.dispose();
    _physicsNotifier.dispose();
    _disposeDropletShader();
    super.dispose();
  }

  void _ensurePhysicsRunning() {
    if (!_physicsTicker.isActive) {
      _lastTickElapsed = null;
      _physicsTicker.start();
    }
  }

  void _stopPhysicsAndSnap() {
    if (_physicsTicker.isActive) {
      _physicsTicker.stop();
    }
    _lastTickElapsed = null;
    _tabPos = _targetTabPos;
    _tabVel = 0.0;
    _trailPos = _tabPos;
    _trailVel = 0.0;
    _lift = _targetLift;
    _liftVel = 0.0;
    _overscroll = _targetOver;
    _overVel = 0.0;
    _physicsNotifier.notify();
  }

  static (double, double) _stepSpring(
    double value,
    double velocity,
    double target,
    double stiffness,
    double damping,
    double dt,
  ) {
    final force = (target - value) * stiffness - velocity * damping;
    final nextVel = velocity + force * dt;
    final nextVal = value + nextVel * dt;
    return (nextVal, nextVel);
  }

  static double _rubberBand(double excess, double limit, double scale) {
    final a = excess.abs();
    return excess.sign * limit * (1.0 - 1.0 / (1.0 + a / scale));
  }

  void _onPhysicsTick(Duration elapsed) {
    final previous = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    final rawDt = previous == null
        ? 0.016
        : (elapsed - previous).inMicroseconds / 1000000.0;
    final totalDt = rawDt.clamp(0.001, 0.064);

    // Sub-step integration guarantees unconditional stability at any refresh rate.
    const maxSubStep = 0.016;
    final steps = (totalDt / maxSubStep).ceil().clamp(1, 8);
    final dt = totalDt / steps;

    final tabK = _isDragging ? 520.0 : _settleStiffness;
    final tabC = _isDragging ? 34.0 : _settleDamping;

    for (var i = 0; i < steps; i++) {
      final (nextTab, nextTabVel) =
          _stepSpring(_tabPos, _tabVel, _targetTabPos, tabK, tabC, dt);
      _tabPos = nextTab;
      _tabVel = nextTabVel;

      final (nextTrail, nextTrailVel) =
          _stepSpring(_trailPos, _trailVel, _tabPos, 195.0, 22.0, dt);
      _trailPos = nextTrail;
      _trailVel = nextTrailVel;

      final travelRemaining = (_tabPos - _targetTabPos).abs();
      final glideBridge = (_targetLift <= 0.0 &&
              !_isDragging &&
              _activePointerId == null &&
              _lift > 0.02)
          ? ((travelRemaining - 0.12) / 0.45).clamp(0.0, 0.85)
          : 0.0;
      final effectiveLiftTarget = math.max(_targetLift, glideBridge);
      final isLowering = effectiveLiftTarget < _lift && _targetLift <= 0.0;
      final liftK = isLowering ? 240.0 : 420.0;
      final liftC = isLowering ? 32.0 : 26.0;
      final (nextLift, nextLiftVel) = _stepSpring(
        _lift,
        _liftVel,
        effectiveLiftTarget,
        liftK,
        liftC,
        dt,
      );
      if (effectiveLiftTarget <= 0.0 && nextLift < 0.0) {
        _lift = 0.0;
        _liftVel = 0.0;
      } else {
        _lift = nextLift;
        _liftVel = nextLiftVel;
      }

      final (nextOver, nextOverVel) =
          _stepSpring(_overscroll, _overVel, _targetOver, 360.0, 24.0, dt);
      _overscroll = nextOver;
      _overVel = nextOverVel;
    }

    final isMoving = _isDragging ||
        (_tabPos - _targetTabPos).abs() > 0.0015 ||
        _tabVel.abs() > 0.006 ||
        (_trailPos - _tabPos).abs() > 0.0015 ||
        _trailVel.abs() > 0.006 ||
        (_lift - _targetLift).abs() > 0.002 ||
        _liftVel.abs() > 0.006 ||
        (_overscroll - _targetOver).abs() > 0.0015 ||
        _overVel.abs() > 0.006;

    if (!isMoving) {
      _stopPhysicsAndSnap();
      return;
    }
    _physicsNotifier.notify();
  }

  void _animateIndicatorTo(int target, {double? velocity}) {
    final disableAnimations =
        mounted && MediaQuery.disableAnimationsOf(context);
    final navTheme = MorphNavThemeData.of(context);
    _settleStiffness = navTheme.indicatorSpring.stiffness;
    _settleDamping = navTheme.indicatorSpring.damping;
    _targetTabPos = target.toDouble();
    if (velocity != null) {
      _tabVel = velocity;
    }
    if (disableAnimations) {
      _targetLift = 0.0;
      _targetOver = 0.0;
      _stopPhysicsAndSnap();
      return;
    }
    _ensurePhysicsRunning();
  }

  bool _hapticsEnabled(BuildContext context) {
    return widget.enableHaptics ?? MorphNavThemeData.of(context).enableHaptics;
  }

  double _rawFractionFromLocalDx(double dx, double innerWidth, bool isRtl) {
    if (innerWidth <= 0 || widget.destinations.isEmpty) return 0.0;
    final count = widget.destinations.length;
    final effectiveDx = isRtl ? innerWidth - dx : dx;
    final itemWidth = innerWidth / count;
    return (effectiveDx - itemWidth / 2) / itemWidth;
  }

  void _applyPointerTarget(double raw) {
    final maxIdx = _maxIndex.toDouble();
    if (raw < 0.0) {
      _targetTabPos = 0.0;
      _targetOver = _rubberBand(raw, 0.16, 0.35);
    } else if (raw > maxIdx) {
      _targetTabPos = maxIdx;
      _targetOver = _rubberBand(raw - maxIdx, 0.16, 0.35);
    } else {
      _targetTabPos = raw;
      _targetOver = 0.0;
    }
  }

  void _handlePointerDown(
    PointerDownEvent event, {
    required double innerWidth,
    required bool isRtl,
    required bool isCupertino,
    required bool disableAnimations,
  }) {
    if (!isCupertino || disableAnimations || _activePointerId != null) return;
    _activePointerId = event.pointer;
    _pointerDownDx = event.localPosition.dx;
    final raw =
        _rawFractionFromLocalDx(event.localPosition.dx, innerWidth, isRtl);
    final preview = raw.round().clamp(0, _maxIndex);
    _targetTabPos = preview.toDouble();
    _targetOver = 0.0;
    if (_lastPreviewIndex != preview) {
      setState(() {
        _lastPreviewIndex = preview;
      });
    }
    _targetLift = 1.0;
    _ensurePhysicsRunning();
  }

  void _handlePointerMove(
    PointerMoveEvent event, {
    required double innerWidth,
    required bool isRtl,
    required bool isCupertino,
    required bool disableAnimations,
  }) {
    if (!isCupertino ||
        disableAnimations ||
        _activePointerId != event.pointer ||
        _isDragging) {
      return;
    }
    if ((event.localPosition.dx - _pointerDownDx).abs() <= 8.0) return;
    final raw =
        _rawFractionFromLocalDx(event.localPosition.dx, innerWidth, isRtl);
    _applyPointerTarget(raw);
    final preview = _targetTabPos.round().clamp(0, _maxIndex);
    if (preview != _lastPreviewIndex) {
      if (_hapticsEnabled(context)) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _lastPreviewIndex = preview;
      });
    }
    _ensurePhysicsRunning();
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (_activePointerId != event.pointer) return;
    _activePointerId = null;
    if (!_isDragging) {
      _targetLift = 0.0;
      _targetOver = 0.0;
      _ensurePhysicsRunning();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _activePointerId != null || _isDragging) return;
        if (_lastPreviewIndex != null) {
          setState(() => _lastPreviewIndex = null);
        }
        final committed = _clampedSelectedIndex.toDouble();
        if ((_targetTabPos - committed).abs() > 0.001 ||
            _targetOver.abs() > 0.001) {
          _targetOver = 0.0;
          _animateIndicatorTo(_clampedSelectedIndex);
        }
      });
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_activePointerId != null && _activePointerId != event.pointer) return;
    _activePointerId = null;
    _targetLift = 0.0;
    _targetOver = 0.0;
    if (_isDragging) {
      _handleDragCancel();
    } else {
      if (_lastPreviewIndex != null) {
        setState(() => _lastPreviewIndex = null);
      }
      _animateIndicatorTo(_clampedSelectedIndex);
    }
  }

  void _handleDragStart(
    DragStartDetails details,
    double innerWidth,
    bool isRtl,
    bool disableAnimations,
  ) {
    final raw =
        _rawFractionFromLocalDx(details.localPosition.dx, innerWidth, isRtl);
    _applyPointerTarget(raw);
    final preview = _targetTabPos.round().clamp(0, _maxIndex);
    setState(() {
      _isDragging = true;
      _lastPreviewIndex = preview;
    });
    if (disableAnimations) {
      _targetLift = 0.0;
      _targetOver = 0.0;
      _stopPhysicsAndSnap();
    } else {
      _targetLift = 1.0;
      _ensurePhysicsRunning();
    }
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    double innerWidth,
    bool isRtl,
    bool disableAnimations,
  ) {
    final raw =
        _rawFractionFromLocalDx(details.localPosition.dx, innerWidth, isRtl);
    _applyPointerTarget(raw);
    final preview = _targetTabPos.round().clamp(0, _maxIndex);
    if (preview != _lastPreviewIndex) {
      if (_hapticsEnabled(context)) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _lastPreviewIndex = preview;
      });
    }
    if (disableAnimations) {
      _targetLift = 0.0;
      _targetOver = 0.0;
      _stopPhysicsAndSnap();
    } else {
      _ensurePhysicsRunning();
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
    final currentFrac = _targetTabPos.clamp(0.0, _maxIndex.toDouble());
    final rawVelocity = details.primaryVelocity ?? 0.0;
    final signedVelocityPx = isRtl ? -rawVelocity : rawVelocity;
    final velocityInItems = itemWidth > 0 ? signedVelocityPx / itemWidth : 0.0;
    final projected =
        (currentFrac + velocityInItems * 0.06).clamp(0.0, _maxIndex.toDouble());
    final target = projected.round().clamp(0, _maxIndex);

    _activePointerId = null;
    _targetLift = 0.0;
    _targetOver = 0.0;
    setState(() {
      _isDragging = false;
      _lastPreviewIndex = null;
    });

    final releaseVel = velocityInItems.abs() > 0.5
        ? velocityInItems.clamp(-12.0, 12.0)
        : null;
    _animateIndicatorTo(target, velocity: releaseVel);
    if (target != _clampedSelectedIndex) {
      widget.onDestinationSelected(target);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    final target = _clampedSelectedIndex;
    _activePointerId = null;
    _targetLift = 0.0;
    _targetOver = 0.0;
    setState(() {
      _isDragging = false;
      _lastPreviewIndex = null;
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
    _syncShaderLifecycle(wantsLiquidShader);
    _settleStiffness = navTheme.indicatorSpring.stiffness;
    _settleDamping = navTheme.indicatorSpring.damping;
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
        clipBehavior: Clip.none,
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
                              ? (usingLiquidShader ? 0.10 : 0.18)
                              : 0.70,
                        ),
                        bg.withValues(
                          alpha: isCupertino
                              ? (usingLiquidShader ? 0.24 : 0.36)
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

  _DropletGeometry _computeDropletGeometry({
    required double itemWidth,
    required double barHeight,
    required bool disableAnimations,
  }) {
    final baseW = itemWidth;
    final baseH = (barHeight - 8.0).clamp(24.0, barHeight);
    final lift = disableAnimations ? 0.0 : _lift.clamp(0.0, 1.25);
    final lag = disableAnimations
        ? 0.0
        : (_tabPos - _trailPos).clamp(-0.45, 0.45);
    final over = disableAnimations ? 0.0 : _overscroll;
    final normOver = (over.abs() / 0.16).clamp(0.0, 1.0);
    final absVel = disableAnimations ? 0.0 : (_tabVel.abs() * 0.18).clamp(0.0, 1.0);

    final centerFromStart =
        (_tabPos + 0.5 + over) * itemWidth - lag * itemWidth * 0.24;
    final width = (baseW * (1.0 + 0.09 * lift) + lag.abs() * itemWidth * 0.60) *
        (1.0 + 0.07 * absVel) *
        (1.0 - 0.14 * normOver);
    final height = (baseH * (1.0 + 0.38 * lift)) /
        (1.0 + 0.16 * absVel) *
        (1.0 + 0.08 * normOver);

    return _DropletGeometry(
      centerFromStart: centerFromStart,
      width: width,
      height: height,
      lift: lift,
      normOver: normOver,
    );
  }

  Widget _buildRouteADropletPill({
    required _DropletGeometry geo,
    required bool isDark,
    required bool isRtl,
    required bool usingLiquidShader,
  }) {
    final l = geo.lift.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(geo.height * 0.5);
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? <Color>[
              Colors.white.withValues(alpha: (0.24 - 0.10 * l).clamp(0.06, 0.3)),
              Colors.white.withValues(
                alpha: ((usingLiquidShader ? 0.10 : 0.12) - 0.06 * l).clamp(0.03, 0.2),
              ),
              Colors.white.withValues(alpha: (0.14 - 0.04 * l).clamp(0.06, 0.2)),
            ]
          : <Color>[
              Colors.white.withValues(alpha: (0.72 - 0.40 * l).clamp(0.24, 0.8)),
              Colors.white.withValues(
                alpha: ((usingLiquidShader ? 0.48 : 0.52) - 0.36 * l).clamp(0.10, 0.6),
              ),
              const Color(0xFFF2F8FF)
                  .withValues(alpha: (0.58 - 0.32 * l).clamp(0.20, 0.7)),
            ],
      stops: const <double>[0.0, 0.52, 1.0],
    );
    final rimStart = isRtl ? Alignment.topRight : Alignment.topLeft;
    final rimEnd = isRtl ? Alignment.bottomLeft : Alignment.bottomRight;

    return CustomPaint(
      painter: _DropletShadowPainter(
        isDark: isDark,
        lift: l,
        borderRadius: radius,
        useSuperellipse: false,
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: gradient,
          border: Border.all(
            color: Colors.white.withValues(
              alpha: isDark ? (0.24 + 0.34 * l) : (0.86 + 0.08 * l),
            ),
            width: 0.7 + 0.65 * l,
          ),
        ),
        child: l > 0.05
            ? ClipRRect(
                borderRadius: radius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: rimStart,
                      end: rimEnd,
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.34 * l),
                        Colors.white.withValues(alpha: 0.0),
                        const Color(0xFFCDE2FF).withValues(alpha: 0.16 * l),
                      ],
                      stops: const <double>[0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }

  Widget _buildRouteBDropletOverlay({
    required BuildContext context,
    required MorphNavThemeData navTheme,
    required _DropletGeometry geo,
    required double barHeight,
    required bool isRtl,
    required bool isDark,
  }) {
    final l = geo.lift.clamp(0.0, 1.0);
    final e = l * l * (3.0 - 2.0 * l);
    final fade = ((l - 0.01) / 0.28).clamp(0.0, 1.0);
    final leftFromStart = 4.0 + geo.centerFromStart - geo.width * 0.5;
    final top = (barHeight - geo.height) * 0.5;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final textDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final radius = BorderRadius.circular(geo.height * 0.5);

    final logicalLeft = isRtl
        ? _dockGlobalOrigin.dx + _dockSize.width - (leftFromStart + geo.width)
        : _dockGlobalOrigin.dx + leftFromStart;
    final logicalTop = _dockGlobalOrigin.dy + top;
    final physicalRect = Rect.fromLTWH(
      logicalLeft * dpr,
      logicalTop * dpr,
      geo.width * dpr,
      geo.height * dpr,
    );

    final shader =
        _dropletShader ??= MorphLiquidGlassShader.program!.fragmentShader();
    MorphLiquidGlassShader.configureShader(
      shader,
      cornerRatio: 0.5,
      refraction: 7.6 * dpr * e,
      dispersion: 0.7 * dpr * e,
      rimIntensity: 0.55 * e,
      isRtl: isRtl,
      isDark: isDark,
      useSuperellipse: navTheme.useSuperellipse,
      blurRadius: 0.0,
      bevelWidth: 13.0 * dpr,
      widgetRect: physicalRect,
      saturation: lerpDouble(1.0, navTheme.shaderSaturation, e)!,
      magnification: 0.098 * e,
    );

    final filter = MorphLiquidGlassShader.buildFilter(shader: shader);
    final fillColor = (isDark ? const Color(0xFFDCEBFF) : Colors.white)
        .withValues(alpha: (isDark ? 0.05 : 0.08) * e);

    final filtered = BackdropFilter(
      filter: filter,
      child: CustomPaint(
        foregroundPainter: _DropletRimPainter(
          isRtl: isRtl,
          isDark: isDark,
          lift: e,
          useSuperellipse: navTheme.useSuperellipse,
          borderRadius: radius,
          textDirection: textDirection,
        ),
        child: ColoredBox(color: fillColor),
      ),
    );

    final clipped = navTheme.useSuperellipse
        ? ClipRSuperellipse(borderRadius: radius, child: filtered)
        : ClipRRect(borderRadius: radius, child: filtered);

    return PositionedDirectional(
      start: leftFromStart,
      top: top,
      width: geo.width,
      height: geo.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: fade,
          child: CustomPaint(
            painter: _DropletShadowPainter(
              isDark: isDark,
              lift: e,
              borderRadius: radius,
              useSuperellipse: navTheme.useSuperellipse,
              textDirection: textDirection,
              includeRestingShadow: false,
            ),
            child: clipped,
          ),
        ),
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
    final routeBEnabled = isCupertino &&
        usingLiquidShader &&
        navTheme.enableDropletLens &&
        !disableAnimations;

    if (!isCupertino) {
      // Material mode keeps active pill & ink ripples inside the StadiumBorder Material.
      final materialPillDecoration = BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      );
      final materialContent = Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = widget.destinations.length;
            final innerWidth = constraints.maxWidth;
            _lastInnerWidth = innerWidth;
            final itemWidth = count > 0 ? innerWidth / count : 0.0;
            final maxIdx = _maxIndex.toDouble();
            final previewIndex = _isDragging
                ? (_lastPreviewIndex ?? _clampedSelectedIndex)
                : _clampedSelectedIndex;

            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerCancel: _handlePointerCancel,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (d) =>
                    _handleDragStart(d, innerWidth, isRtl, disableAnimations),
                onHorizontalDragUpdate: (d) =>
                    _handleDragUpdate(d, innerWidth, isRtl, disableAnimations),
                onHorizontalDragEnd: (d) =>
                    _handleDragEnd(d, _lastInnerWidth, isRtl),
                onHorizontalDragCancel: _handleDragCancel,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    AnimatedBuilder(
                      animation: _physicsNotifier,
                      child: DecoratedBox(decoration: materialPillDecoration),
                      builder: (context, child) {
                        final frac = _tabPos.clamp(0.0, maxIdx);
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
                              isCupertino: false,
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
        borderRadius: null,
        child: materialContent,
      );
    }

    if (routeBEnabled) {
      _scheduleDockMeasure();
    }

    // Decoupled 3-layer Cupertino dock so the lifted droplet overflows freely
    // above/below the 60dp capsule without being clipped by MorphGlassSurface.
    return Stack(
      key: _dockKey,
      clipBehavior: Clip.none,
      children: <Widget>[
        // Layer 1: Dock glass surface (strictly clipped to its capsule).
        Positioned.fill(
          child: MorphGlassSurface(
            style: widget.style,
            blurSigma: navTheme.blurSigma,
            isCircle: false,
            borderRadius: pillRadius,
            child: const SizedBox.expand(),
          ),
        ),
        // Layer 2: Gesture layer, resting/Route-A pill, and tab icons/labels.
        Padding(
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = widget.destinations.length;
              final innerWidth = constraints.maxWidth;
              _lastInnerWidth = innerWidth;
              final itemWidth = count > 0 ? innerWidth / count : 0.0;
              final previewIndex = _lastPreviewIndex ?? _clampedSelectedIndex;

              return Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (e) => _handlePointerDown(
                  e,
                  innerWidth: innerWidth,
                  isRtl: isRtl,
                  isCupertino: true,
                  disableAnimations: disableAnimations,
                ),
                onPointerMove: (e) => _handlePointerMove(
                  e,
                  innerWidth: innerWidth,
                  isRtl: isRtl,
                  isCupertino: true,
                  disableAnimations: disableAnimations,
                ),
                onPointerUp: _handlePointerUp,
                onPointerCancel: _handlePointerCancel,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (d) =>
                      _handleDragStart(d, innerWidth, isRtl, disableAnimations),
                  onHorizontalDragUpdate: (d) =>
                      _handleDragUpdate(d, innerWidth, isRtl, disableAnimations),
                  onHorizontalDragEnd: (d) =>
                      _handleDragEnd(d, _lastInnerWidth, isRtl),
                  onHorizontalDragCancel: _handleDragCancel,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _physicsNotifier,
                        builder: (context, _) {
                          final geo = _computeDropletGeometry(
                            itemWidth: itemWidth,
                            barHeight: barHeight,
                            disableAnimations: disableAnimations,
                          );
                          final double restingAlpha;
                          if (routeBEnabled) {
                            final restT =
                                ((0.55 - geo.lift) / 0.55).clamp(0.0, 1.0);
                            restingAlpha =
                                restT * restT * (3.0 - 2.0 * restT);
                          } else {
                            restingAlpha = 1.0;
                          }
                          if (restingAlpha <= 0.01) {
                            return const SizedBox.shrink();
                          }
                          final top = ((barHeight - 8.0) - geo.height) * 0.5;
                          final pillWidget = _buildRouteADropletPill(
                            geo: geo,
                            isDark: isDark,
                            isRtl: isRtl,
                            usingLiquidShader: usingLiquidShader,
                          );
                          return PositionedDirectional(
                            start: geo.centerFromStart - geo.width * 0.5,
                            top: top,
                            width: geo.width,
                            height: geo.height,
                            child: restingAlpha < 0.999
                                ? Opacity(opacity: restingAlpha, child: pillWidget)
                                : pillWidget,
                          );
                        },
                      ),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < count; i++)
                            Expanded(
                              child: AnimatedBuilder(
                                animation: _physicsNotifier,
                                child: _buildTabItem(
                                  context,
                                  index: i,
                                  destination: widget.destinations[i],
                                  selected: i == previewIndex,
                                  cs: cs,
                                  isDark: isDark,
                                  isCupertino: true,
                                  disableAnimations: disableAnimations,
                                  expandFactor: expandFactor,
                                ),
                                builder: (context, child) {
                                  // Route B optically magnifies icons via the shader lens;
                                  // Route A simulates proximity pop with Transform.scale.
                                  if (routeBEnabled || disableAnimations) {
                                    return child!;
                                  }
                                  final double pop;
                                  if (_lift <= 0.01) {
                                    pop = 1.0;
                                  } else {
                                    final dist = _tabPos - i;
                                    final proximity =
                                        math.exp(-(dist * dist) / 0.24);
                                    pop = 1.0 +
                                        0.09 *
                                            _lift.clamp(0.0, 1.0) *
                                            proximity;
                                  }
                                  return Transform.scale(
                                    scale: pop,
                                    child: child,
                                  );
                                },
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
        ),
        // Layer 3: On-demand Route B sibling-layer overflowing refractive droplet.
        if (routeBEnabled)
          AnimatedBuilder(
            animation: _physicsNotifier,
            builder: (context, _) {
              final count = widget.destinations.length;
              if (_lift <= 0.01 ||
                  count == 0 ||
                  _lastInnerWidth <= 0 ||
                  _dockSize.width <= 0) {
                return const SizedBox.shrink();
              }
              final itemWidth = _lastInnerWidth / count;
              final geo = _computeDropletGeometry(
                itemWidth: itemWidth,
                barHeight: barHeight,
                disableAnimations: disableAnimations,
              );
              return _buildRouteBDropletOverlay(
                context: context,
                navTheme: navTheme,
                geo: geo,
                barHeight: barHeight,
                isRtl: isRtl,
                isDark: isDark,
              );
            },
          ),
      ],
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
        onTap: () => _handleTabTap(index),
        child: content,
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
      cupertinoGradient = <Color>[
        cs.primary.withValues(alpha: action.enabled ? 0.84 : 0.42),
        cs.primary.withValues(alpha: action.enabled ? 0.72 : 0.30),
      ];
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.34 : 0.46);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: cs.primary.withValues(alpha: isDark ? 0.40 : 0.24),
          blurRadius: 16,
          offset: const Offset(0, 5),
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
                  cs.primary.withValues(alpha: action.enabled ? 0.44 : 0.22),
                  cs.primary.withValues(alpha: action.enabled ? 0.26 : 0.14),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.16),
                ])
          : (isDark
              ? <Color>[
                  cs.primary.withValues(alpha: action.enabled ? 0.56 : 0.30),
                  cs.primary.withValues(alpha: action.enabled ? 0.40 : 0.22),
                ]
              : <Color>[
                  Colors.white.withValues(alpha: 0.52),
                  Colors.white.withValues(alpha: 0.38),
                ]);
      cupertinoBorder = Colors.white.withValues(alpha: isDark ? 0.26 : 0.78);
      cupertinoShadows = <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
          blurRadius: 16,
          offset: const Offset(0, 5),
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
        suppressShaderRim: isPrimary,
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

class _PhysicsNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _DropletGeometry {
  const _DropletGeometry({
    required this.centerFromStart,
    required this.width,
    required this.height,
    required this.lift,
    required this.normOver,
  });

  final double centerFromStart;
  final double width;
  final double height;
  final double lift;
  final double normOver;
}

Path _dropletPath(
  Rect rect, {
  required bool useSuperellipse,
  required BorderRadius borderRadius,
  required TextDirection textDirection,
}) {
  if (useSuperellipse) {
    return RoundedSuperellipseBorder(borderRadius: borderRadius)
        .getOuterPath(rect, textDirection: textDirection);
  }
  return Path()..addRRect(borderRadius.toRRect(rect));
}

class _DropletShadowPainter extends CustomPainter {
  const _DropletShadowPainter({
    required this.isDark,
    required this.lift,
    required this.borderRadius,
    required this.useSuperellipse,
    required this.textDirection,
    this.includeRestingShadow = true,
  });

  final bool isDark;
  final double lift;
  final BorderRadius borderRadius;
  final bool useSuperellipse;
  final TextDirection textDirection;
  final bool includeRestingShadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final alpha = includeRestingShadow
        ? (isDark ? (0.20 + 0.16 * lift) : (0.05 + 0.10 * lift))
        : (isDark ? 0.22 * lift : 0.10 * lift);
    if (alpha <= 0.002) return;
    final rect = Offset.zero & size;
    final shapePath = _dropletPath(
      rect,
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );
    final blur = 5.0 + 7.0 * lift;
    final offsetY = 1.5 + 3.5 * lift;
    final margin = blur * 2.5 + offsetY + 4.0;
    final cutout = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(margin))
      ..addPath(shapePath, Offset.zero);

    canvas.save();
    canvas.clipPath(cutout);
    final shadowPath = _dropletPath(
      rect.shift(Offset(0, offsetY)),
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.55),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DropletShadowPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        (oldDelegate.lift - lift).abs() > 0.005 ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.includeRestingShadow != includeRestingShadow;
  }
}

class _DropletRimPainter extends CustomPainter {
  const _DropletRimPainter({
    required this.isRtl,
    required this.isDark,
    required this.lift,
    required this.useSuperellipse,
    required this.borderRadius,
    required this.textDirection,
  });

  final bool isRtl;
  final bool isDark;
  final double lift;
  final bool useSuperellipse;
  final BorderRadius borderRadius;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final strokeW = 0.8 + 0.7 * lift;
    final rimPath = _dropletPath(
      rect.deflate(strokeW * 0.5 + 0.3),
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );
    final start = isRtl ? Alignment.topRight : Alignment.topLeft;
    final end = isRtl ? Alignment.bottomLeft : Alignment.bottomRight;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..shader = LinearGradient(
        begin: start,
        end: end,
        colors: <Color>[
          Colors.white.withValues(alpha: isDark ? 0.72 * lift : 0.94 * lift),
          Colors.white.withValues(alpha: isDark ? 0.22 * lift : 0.42 * lift),
          Colors.white.withValues(alpha: isDark ? 0.54 * lift : 0.82 * lift),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawPath(rimPath, rimPaint);

    if (!isDark) {
      final outerPath = _dropletPath(
        rect.deflate(0.35),
        useSuperellipse: useSuperellipse,
        borderRadius: borderRadius,
        textDirection: textDirection,
      );
      canvas.drawPath(
        outerPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0xFF0E2040).withValues(alpha: 0.14 * lift),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DropletRimPainter oldDelegate) {
    return oldDelegate.isRtl != isRtl ||
        oldDelegate.isDark != isDark ||
        (oldDelegate.lift - lift).abs() > 0.005 ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection;
  }
}
