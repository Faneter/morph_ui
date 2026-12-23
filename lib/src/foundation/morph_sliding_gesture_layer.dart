import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'morph_sliding_pill_controller.dart';
import 'morph_spring_physics.dart';

/// Shared pointer and horizontal-drag interaction layer for sliding pill controls.
///
/// Wraps [GestureDetector] inside a [Listener] so system [PointerCancelEvent]
/// cancellations always snap back instead of letting
/// [HorizontalDragGestureRecognizer] erroneously trigger `onHorizontalDragEnd`.
class MorphSlidingGestureLayer extends StatefulWidget {
  const MorphSlidingGestureLayer({
    super.key,
    required this.controller,
    required this.itemCount,
    required this.selectedIndex,
    required this.innerWidth,
    required this.onSelected,
    required this.child,
    this.onPreviewIndexChanged,
    this.enablePressPreview = true,
    this.enableHaptics = true,
    this.disableAnimations = false,
    this.isRtl,
  }) : assert(itemCount > 0, 'itemCount must be positive.');

  /// Physics controller receiving target positions, lift, overscroll, and
  /// release velocity updates.
  final MorphSlidingPillController controller;

  /// Number of discrete items across [innerWidth].
  final int itemCount;

  /// Currently committed item index.
  final int selectedIndex;

  /// Available horizontal track width (in logical pixels).
  final double innerWidth;

  /// Called once on drag release when the projected index differs from
  /// [selectedIndex].
  final ValueChanged<int> onSelected;

  /// Optional callback invoked when press/drag preview index changes (or clears
  /// back to `null` upon release/cancel).
  final ValueChanged<int?>? onPreviewIndexChanged;

  /// Whether pressing down immediately previews and lifts the indicator before
  /// horizontal drag slop is exceeded (typically enabled in Cupertino style).
  final bool enablePressPreview;

  /// Whether crossing item boundaries triggers [HapticFeedback.selectionClick].
  final bool enableHaptics;

  /// Whether animations and press-lift feedback are suppressed.
  final bool disableAnimations;

  /// Optional explicit RTL override; defaults to [Directionality.of].
  final bool? isRtl;

  /// Content rendered inside the gesture track.
  final Widget child;

  /// Converts a local horizontal coordinate [dx] inside [innerWidth] into an
  /// unclamped item fraction centered on each slot, respecting RTL mirroring.
  static double rawFractionFromLocalDx(
    double dx,
    double innerWidth,
    int itemCount, {
    required bool isRtl,
  }) {
    if (innerWidth <= 0 || itemCount <= 0) return 0.0;
    final effectiveDx = isRtl ? innerWidth - dx : dx;
    final itemWidth = innerWidth / itemCount;
    return (effectiveDx - itemWidth / 2) / itemWidth;
  }

  @override
  State<MorphSlidingGestureLayer> createState() =>
      _MorphSlidingGestureLayerState();
}

class _MorphSlidingGestureLayerState extends State<MorphSlidingGestureLayer> {
  int? _activePointerId;
  double _pointerDownDx = 0.0;
  bool _isDragging = false;
  int? _lastPreviewIndex;

  int get _maxIndex => widget.itemCount - 1;

  int get _clampedSelectedIndex => widget.selectedIndex.clamp(0, _maxIndex);

  bool _resolveIsRtl(BuildContext context) {
    return widget.isRtl ?? (Directionality.of(context) == TextDirection.rtl);
  }

  void _updatePreview(int? preview) {
    if (_lastPreviewIndex == preview) return;
    _lastPreviewIndex = preview;
    widget.onPreviewIndexChanged?.call(preview);
  }

  void _handlePointerDown(PointerDownEvent event, bool isRtl) {
    if (!widget.enablePressPreview ||
        widget.disableAnimations ||
        _activePointerId != null) {
      return;
    }
    _activePointerId = event.pointer;
    _pointerDownDx = event.localPosition.dx;
    widget.controller.setPointerActive(true);

    final raw = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      event.localPosition.dx,
      widget.innerWidth,
      widget.itemCount,
      isRtl: isRtl,
    );
    final preview = raw.round().clamp(0, _maxIndex);
    widget.controller
      ..setTargetPosition(preview.toDouble())
      ..setTargetOverscroll(0.0)
      ..setTargetLift(1.0)
      ..ensureRunning();
    _updatePreview(preview);
  }

  void _handlePointerMove(PointerMoveEvent event, bool isRtl) {
    if (!widget.enablePressPreview ||
        widget.disableAnimations ||
        _activePointerId != event.pointer ||
        _isDragging) {
      return;
    }
    if ((event.localPosition.dx - _pointerDownDx).abs() <= 8.0) return;

    final raw = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      event.localPosition.dx,
      widget.innerWidth,
      widget.itemCount,
      isRtl: isRtl,
    );
    widget.controller.applyPointerTarget(raw);
    final preview = widget.controller.targetPosition.round().clamp(0, _maxIndex);
    if (preview != _lastPreviewIndex) {
      if (widget.enableHaptics) {
        HapticFeedback.selectionClick();
      }
      _updatePreview(preview);
    }
    widget.controller.ensureRunning();
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (_activePointerId != event.pointer) return;
    _activePointerId = null;
    widget.controller.setPointerActive(false);

    if (!_isDragging) {
      // Do not overwrite targetPosition or velocity here so the glide-bridge
      // smoothly preserves droplet elevation across tap commit.
      widget.controller
        ..setTargetLift(0.0)
        ..setTargetOverscroll(0.0)
        ..ensureRunning();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _activePointerId != null || _isDragging) return;
        _updatePreview(null);
        final committed = _clampedSelectedIndex.toDouble();
        if ((widget.controller.targetPosition - committed).abs() > 0.001 ||
            widget.controller.targetOverscroll.abs() > 0.001) {
          widget.controller
            ..setTargetOverscroll(0.0)
            ..animateToIndex(
              _clampedSelectedIndex,
              disableAnimations: widget.disableAnimations,
            );
        }
      });
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_activePointerId != null && _activePointerId != event.pointer) return;
    _activePointerId = null;
    widget.controller
      ..setPointerActive(false)
      ..setTargetLift(0.0)
      ..setTargetOverscroll(0.0);

    if (_isDragging) {
      _handleDragCancel();
    } else {
      _updatePreview(null);
      widget.controller.animateToIndex(
        _clampedSelectedIndex,
        disableAnimations: widget.disableAnimations,
      );
    }
  }

  void _handleDragStart(DragStartDetails details, bool isRtl) {
    final raw = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      details.localPosition.dx,
      widget.innerWidth,
      widget.itemCount,
      isRtl: isRtl,
    );
    widget.controller.applyPointerTarget(raw);
    final preview = widget.controller.targetPosition.round().clamp(0, _maxIndex);
    _isDragging = true;
    widget.controller.setDragging(true);
    _updatePreview(preview);

    if (widget.disableAnimations) {
      widget.controller
        ..setTargetLift(0.0)
        ..setTargetOverscroll(0.0)
        ..snapToTargets();
    } else {
      widget.controller
        ..setTargetLift(1.0)
        ..ensureRunning();
    }
  }

  void _handleDragUpdate(DragUpdateDetails details, bool isRtl) {
    final raw = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      details.localPosition.dx,
      widget.innerWidth,
      widget.itemCount,
      isRtl: isRtl,
    );
    widget.controller.applyPointerTarget(raw);
    final preview = widget.controller.targetPosition.round().clamp(0, _maxIndex);
    if (preview != _lastPreviewIndex) {
      if (widget.enableHaptics) {
        HapticFeedback.selectionClick();
      }
      _updatePreview(preview);
    }
    if (widget.disableAnimations) {
      widget.controller
        ..setTargetLift(0.0)
        ..setTargetOverscroll(0.0)
        ..snapToTargets();
    } else {
      widget.controller.ensureRunning();
    }
  }

  void _handleDragEnd(DragEndDetails details, bool isRtl) {
    if (!_isDragging) return;
    final itemWidth = widget.itemCount > 0 ? widget.innerWidth / widget.itemCount : 0.0;
    final currentFrac =
        widget.controller.targetPosition.clamp(0.0, _maxIndex.toDouble());
    final rawVelocity = details.primaryVelocity ?? 0.0;
    final signedVelocityPx = isRtl ? -rawVelocity : rawVelocity;
    final velocityInItems = itemWidth > 0 ? signedVelocityPx / itemWidth : 0.0;
    final target = projectReleaseIndex(
      currentPos: currentFrac,
      velocityInItems: velocityInItems,
      maxIndex: _maxIndex,
    );

    _activePointerId = null;
    _isDragging = false;
    widget.controller
      ..setPointerActive(false)
      ..setDragging(false)
      ..setTargetLift(0.0)
      ..setTargetOverscroll(0.0);
    _updatePreview(null);

    final releaseVel = velocityInItems.abs() > 0.5
        ? velocityInItems.clamp(-12.0, 12.0)
        : null;
    widget.controller.animateToIndex(
      target,
      velocity: releaseVel,
      disableAnimations: widget.disableAnimations,
    );
    if (target != _clampedSelectedIndex) {
      widget.onSelected(target);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    final target = _clampedSelectedIndex;
    _activePointerId = null;
    _isDragging = false;
    widget.controller
      ..setPointerActive(false)
      ..setDragging(false)
      ..setTargetLift(0.0)
      ..setTargetOverscroll(0.0);
    _updatePreview(null);
    widget.controller.animateToIndex(
      target,
      disableAnimations: widget.disableAnimations,
    );
  }

  @override
  void didUpdateWidget(covariant MorphSlidingGestureLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging &&
        _activePointerId == null &&
        (oldWidget.selectedIndex != widget.selectedIndex ||
            oldWidget.itemCount != widget.itemCount)) {
      _lastPreviewIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = _resolveIsRtl(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enablePressPreview
          ? (e) => _handlePointerDown(e, isRtl)
          : null,
      onPointerMove: widget.enablePressPreview
          ? (e) => _handlePointerMove(e, isRtl)
          : null,
      onPointerUp: widget.enablePressPreview ? _handlePointerUp : null,
      onPointerCancel: _handlePointerCancel,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (d) => _handleDragStart(d, isRtl),
        onHorizontalDragUpdate: (d) => _handleDragUpdate(d, isRtl),
        onHorizontalDragEnd: (d) => _handleDragEnd(d, isRtl),
        onHorizontalDragCancel: _handleDragCancel,
        child: widget.child,
      ),
    );
  }
}
