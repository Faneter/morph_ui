import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Cupertino-inspired press-scale feedback wrapper with automatic
/// `disableAnimations` degradation and optional haptic feedback.
class MorphPressableScale extends StatefulWidget {
  const MorphPressableScale({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.enabled = true,
    this.pressedScale = 0.92,
    this.duration = const Duration(milliseconds: 110),
    this.curve = Curves.easeOut,
    this.enableHaptics = false,
    this.useSelectionHaptic = false,
    this.behavior = HitTestBehavior.opaque,
  });

  /// Content scaled down while pressed.
  final Widget child;

  /// Callback invoked on tap release when [enabled] is `true`.
  final VoidCallback? onPressed;

  /// Optional callback invoked on long-press when [enabled] is `true`.
  final VoidCallback? onLongPress;

  /// Whether taps and press animations are active.
  final bool enabled;

  /// Scale factor applied while pressed.
  final double pressedScale;

  /// Transition duration for press-down and release animations.
  final Duration duration;

  /// Animation curve for scale transitions.
  final Curve curve;

  /// Whether activating [onPressed] triggers haptic feedback.
  final bool enableHaptics;

  /// Uses [HapticFeedback.selectionClick] instead of [HapticFeedback.lightImpact]
  /// when [enableHaptics] is `true`.
  final bool useSelectionHaptic;

  /// Hit test behavior forwarded to [GestureDetector].
  final HitTestBehavior behavior;

  @override
  State<MorphPressableScale> createState() => _MorphPressableScaleState();
}

class _MorphPressableScaleState extends State<MorphPressableScale> {
  bool _pressed = false;

  bool get _interactive =>
      widget.enabled && (widget.onPressed != null || widget.onLongPress != null);

  @override
  void didUpdateWidget(covariant MorphPressableScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_interactive && _pressed) {
      _pressed = false;
    }
  }

  void _handleTap() {
    if (!widget.enabled || widget.onPressed == null) return;
    if (widget.enableHaptics) {
      if (widget.useSelectionHaptic) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    widget.onPressed?.call();
  }

  void _handleLongPress() {
    if (!widget.enabled || widget.onLongPress == null) return;
    if (widget.enableHaptics) {
      HapticFeedback.lightImpact();
    }
    setState(() => _pressed = false);
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final interactive = _interactive;
    final canTap = widget.enabled && widget.onPressed != null;
    final canLongPress = widget.enabled && widget.onLongPress != null;

    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: interactive ? (_) => setState(() => _pressed = true) : null,
      onTapUp: interactive ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: interactive ? () => setState(() => _pressed = false) : null,
      onTap: canTap ? _handleTap : null,
      onLongPress: canLongPress ? _handleLongPress : null,
      child: AnimatedScale(
        scale: (_pressed && interactive && !disableAnimations)
            ? widget.pressedScale
            : 1.0,
        duration: disableAnimations ? Duration.zero : widget.duration,
        curve: widget.curve,
        child: widget.child,
      ),
    );
  }
}
