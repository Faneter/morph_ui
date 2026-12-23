import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'morph_spring_physics.dart';
import 'morph_theme.dart';

/// Computed layout metrics for a sliding pill / droplet indicator.
@immutable
class MorphSlidingPillGeometry {
  const MorphSlidingPillGeometry({
    required this.centerFromStart,
    required this.width,
    required this.height,
    required this.lift,
    required this.normOver,
  });

  /// Horizontal center offset measured from the logical start edge.
  final double centerFromStart;

  /// Effective indicator width including stretch and velocity/overscroll squash.
  final double width;

  /// Effective indicator height including press-lift expansion.
  final double height;

  /// Normalized lift value (`0.0` resting, `~1.0` lifted).
  final double lift;

  /// Normalized absolute overscroll amount (`0.0..1.0`).
  final double normOver;
}

/// Coupled 4-state spring controller (`position`, `trailPosition`, `lift`,
/// `overscroll`) driving sliding pill and liquid droplet indicators.
class MorphSlidingPillController extends ChangeNotifier {
  MorphSlidingPillController({
    required TickerProvider vsync,
    required int initialIndex,
    required int itemCount,
    SpringDescription settleSpring = MorphThemeDefaults.defaultSpring,
    this.enableLift = true,
    this.overscrollLimit = 0.16,
    this.overscrollScale = 0.35,
    this.maxSubStep = 0.016,
  })  : _itemCount = itemCount,
        _settleStiffness = settleSpring.stiffness,
        _settleDamping = settleSpring.damping,
        assert(itemCount > 0, 'itemCount must be positive.'),
        assert(maxSubStep > 0, 'maxSubStep must be positive.') {
    final maxIdx = _maxIndex;
    final clamped = initialIndex.clamp(0, maxIdx).toDouble();
    _position = clamped;
    _targetPosition = clamped;
    _trailPosition = clamped;
    _ticker = vsync.createTicker(_onTick);
  }

  /// Whether press/drag interactions elevate the indicator into a lifted state.
  final bool enableLift;

  /// Maximum normalized overscroll distance applied by [rubberBand].
  final double overscrollLimit;

  /// Hyperbolic rubber-band stiffness scale.
  final double overscrollScale;

  /// Maximum integration sub-step (in seconds) guaranteeing numerical stability
  /// across arbitrary refresh rates.
  final double maxSubStep;

  late final Ticker _ticker;
  int _itemCount;
  double _settleStiffness;
  double _settleDamping;

  double _position = 0.0;
  double _velocity = 0.0;
  double _targetPosition = 0.0;

  double _trailPosition = 0.0;
  double _trailVelocity = 0.0;

  double _lift = 0.0;
  double _liftVelocity = 0.0;
  double _targetLift = 0.0;

  double _overscroll = 0.0;
  double _overscrollVelocity = 0.0;
  double _targetOverscroll = 0.0;

  bool _isDragging = false;
  bool _hasActivePointer = false;
  Duration? _lastTickElapsed;

  int get _maxIndex => _itemCount > 0 ? _itemCount - 1 : 0;

  /// Number of discrete items tracked by this controller.
  int get itemCount => _itemCount;

  /// Maximum valid item index.
  int get maxIndex => _maxIndex;

  /// Current continuous indicator position in item coordinates.
  double get position => _position;

  /// Current indicator velocity in items/second.
  double get velocity => _velocity;

  /// Target resting/preview position in item coordinates.
  double get targetPosition => _targetPosition;

  /// Asymmetric trailing edge position in item coordinates.
  double get trailPosition => _trailPosition;

  /// Current lift elevation factor.
  double get lift => _lift;

  /// Target lift elevation factor.
  double get targetLift => _targetLift;

  /// Current normalized edge overscroll offset.
  double get overscroll => _overscroll;

  /// Target normalized edge overscroll offset.
  double get targetOverscroll => _targetOverscroll;

  /// Whether a horizontal drag gesture is currently active.
  bool get isDragging => _isDragging;

  /// Whether the internal animation ticker is currently running.
  bool get isAnimating => _ticker.isActive;

  /// Updates item count and optional settling spring parameters from theme.
  void updateConfig({
    required int itemCount,
    SpringDescription? settleSpring,
  }) {
    _itemCount = itemCount;
    if (settleSpring != null) {
      _settleStiffness = settleSpring.stiffness;
      _settleDamping = settleSpring.damping;
    }
    final maxIdx = _maxIndex.toDouble();
    if (_position > maxIdx || _position < 0.0) {
      _position = _position.clamp(0.0, maxIdx);
      _trailPosition = _position;
    }
    if (_targetPosition > maxIdx || _targetPosition < 0.0) {
      _targetPosition = _targetPosition.clamp(0.0, maxIdx);
    }
  }

  /// Marks whether a pointer is currently held down on the gesture layer.
  void setPointerActive(bool active) {
    _hasActivePointer = active;
  }

  /// Marks whether a horizontal drag gesture is actively tracking movement.
  void setDragging(bool dragging) {
    _isDragging = dragging;
  }

  /// Updates [targetPosition] and [targetOverscroll] from an unclamped item
  /// coordinate, applying hyperbolic rubber-banding beyond `0..maxIndex`.
  void applyPointerTarget(double rawFraction) {
    final maxIdx = _maxIndex.toDouble();
    if (rawFraction < 0.0) {
      _targetPosition = 0.0;
      _targetOverscroll =
          rubberBand(rawFraction, overscrollLimit, overscrollScale);
    } else if (rawFraction > maxIdx) {
      _targetPosition = maxIdx;
      _targetOverscroll =
          rubberBand(rawFraction - maxIdx, overscrollLimit, overscrollScale);
    } else {
      _targetPosition = rawFraction;
      _targetOverscroll = 0.0;
    }
  }

  /// Sets [targetPosition] directly without modifying lift or overscroll.
  void setTargetPosition(double value) {
    _targetPosition = value.clamp(0.0, _maxIndex.toDouble());
  }

  /// Sets [targetLift] directly (ignored when [enableLift] is `false`).
  void setTargetLift(double lift) {
    _targetLift = enableLift ? lift : 0.0;
  }

  /// Sets [targetOverscroll] directly.
  void setTargetOverscroll(double overscroll) {
    _targetOverscroll = overscroll;
  }

  /// Animates the indicator toward [index], optionally injecting release
  /// [velocity] (in items/second).
  void animateToIndex(
    int index, {
    double? velocity,
    bool disableAnimations = false,
  }) {
    _targetPosition = index.clamp(0, _maxIndex).toDouble();
    if (velocity != null) {
      _velocity = velocity;
    }
    if (disableAnimations) {
      _targetLift = 0.0;
      _targetOverscroll = 0.0;
      snapToTargets();
      return;
    }
    ensureRunning();
  }

  /// Starts the animation ticker if it is not already active.
  void ensureRunning() {
    if (!_ticker.isActive) {
      _lastTickElapsed = null;
      _ticker.start();
    }
  }

  /// Stops the ticker and snaps all 4 spring states to their current targets.
  void snapToTargets() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTickElapsed = null;
    _position = _targetPosition;
    _velocity = 0.0;
    _trailPosition = _position;
    _trailVelocity = 0.0;
    _lift = _targetLift;
    _liftVelocity = 0.0;
    _overscroll = _targetOverscroll;
    _overscrollVelocity = 0.0;
    notifyListeners();
  }

  /// Advances the coupled spring simulation by [totalDt] seconds using
  /// adaptive sub-stepping. Returns `true` if the simulation is still moving.
  bool step(double totalDt) {
    final clampedDt = totalDt.clamp(0.001, 0.064);
    final steps = (clampedDt / maxSubStep).ceil().clamp(1, 8);
    final dt = clampedDt / steps;

    final tabK = _isDragging ? 520.0 : _settleStiffness;
    final tabC = _isDragging ? 34.0 : _settleDamping;

    for (var i = 0; i < steps; i++) {
      final (nextTab, nextTabVel) = stepSpring(
        _position,
        _velocity,
        _targetPosition,
        tabK,
        tabC,
        dt,
      );
      _position = nextTab;
      _velocity = nextTabVel;

      final (nextTrail, nextTrailVel) = stepSpring(
        _trailPosition,
        _trailVelocity,
        _position,
        195.0,
        22.0,
        dt,
      );
      _trailPosition = nextTrail;
      _trailVelocity = nextTrailVel;

      if (enableLift) {
        final travelRemaining = (_position - _targetPosition).abs();
        final glideBridge = (_targetLift <= 0.0 &&
                !_isDragging &&
                !_hasActivePointer &&
                _lift > 0.02)
            ? ((travelRemaining - 0.12) / 0.45).clamp(0.0, 0.85)
            : 0.0;
        final effectiveLiftTarget = math.max(_targetLift, glideBridge);
        final isLowering = effectiveLiftTarget < _lift && _targetLift <= 0.0;
        final liftK = isLowering ? 240.0 : 420.0;
        final liftC = isLowering ? 32.0 : 26.0;
        final (nextLift, nextLiftVel) = stepSpring(
          _lift,
          _liftVelocity,
          effectiveLiftTarget,
          liftK,
          liftC,
          dt,
        );
        if (effectiveLiftTarget <= 0.0 && nextLift < 0.0) {
          _lift = 0.0;
          _liftVelocity = 0.0;
        } else {
          _lift = nextLift;
          _liftVelocity = nextLiftVel;
        }
      } else {
        _lift = 0.0;
        _liftVelocity = 0.0;
      }

      final (nextOver, nextOverVel) = stepSpring(
        _overscroll,
        _overscrollVelocity,
        _targetOverscroll,
        360.0,
        24.0,
        dt,
      );
      _overscroll = nextOver;
      _overscrollVelocity = nextOverVel;
    }

    return _isDragging ||
        (_position - _targetPosition).abs() > 0.0015 ||
        _velocity.abs() > 0.006 ||
        (_trailPosition - _position).abs() > 0.0015 ||
        _trailVelocity.abs() > 0.006 ||
        (_lift - _targetLift).abs() > 0.002 ||
        _liftVelocity.abs() > 0.006 ||
        (_overscroll - _targetOverscroll).abs() > 0.0015 ||
        _overscrollVelocity.abs() > 0.006;
  }

  void _onTick(Duration elapsed) {
    final previous = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    final rawDt = previous == null
        ? 0.016
        : (elapsed - previous).inMicroseconds / 1000000.0;
    final isMoving = step(rawDt);
    if (!isMoving) {
      snapToTargets();
      return;
    }
    notifyListeners();
  }

  /// Computes indicator geometry for a slot of [itemWidth] inside a track of
  /// height [trackHeight].
  MorphSlidingPillGeometry geometryForItem({
    required double itemWidth,
    required double trackHeight,
    double verticalInset = 8.0,
    bool disableAnimations = false,
  }) {
    final baseW = itemWidth;
    final baseH = (trackHeight - verticalInset).clamp(24.0, trackHeight);
    final liftVal =
        (disableAnimations || !enableLift) ? 0.0 : _lift.clamp(0.0, 1.25);
    final lag = disableAnimations
        ? 0.0
        : (_position - _trailPosition).clamp(-0.45, 0.45);
    final over = disableAnimations ? 0.0 : _overscroll;
    final normOver = overscrollLimit > 0.0
        ? (over.abs() / overscrollLimit).clamp(0.0, 1.0)
        : 0.0;
    final absVel =
        disableAnimations ? 0.0 : (_velocity.abs() * 0.18).clamp(0.0, 1.0);

    final centerFromStart =
        (_position + 0.5 + over) * itemWidth - lag * itemWidth * 0.24;
    final width = (baseW * (1.0 + 0.09 * liftVal) + lag.abs() * itemWidth * 0.60) *
        (1.0 + 0.07 * absVel) *
        (1.0 - 0.14 * normOver);
    final height = (baseH * (1.0 + 0.38 * liftVal)) /
        (1.0 + 0.16 * absVel) *
        (1.0 + 0.08 * normOver);

    return MorphSlidingPillGeometry(
      centerFromStart: centerFromStart,
      width: width,
      height: height,
      lift: liftVal,
      normOver: normOver,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
