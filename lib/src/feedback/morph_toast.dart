import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_chrome_insets_scope.dart';
import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Semantic tone for [MorphToast] and [showMorphToast].
enum MorphToastTone {
  /// Default informational/neutral feedback.
  neutral,

  /// Positive confirmation feedback.
  success,

  /// Cautionary or pending-attention feedback.
  warning,

  /// Error or failure feedback.
  error,
}

/// Controller handle returned by [showMorphToast] allowing programmatic
/// dismissal and visibility checks.
class MorphToastHandle {
  MorphToastHandle._({
    required this._isVisible,
    required this._onDismiss,
  });

  MorphToastHandle._dismissed()
      : _isVisible = _alwaysFalse,
        _onDismiss = _noop;

  static bool _alwaysFalse() => false;
  static void _noop() {}

  final bool Function() _isVisible;
  final VoidCallback _onDismiss;

  /// Whether the associated toast is still mounted in the overlay.
  bool get isVisible => _isVisible();

  /// Dismisses the associated toast if it is currently visible.
  void dismiss() => _onDismiss();
}

typedef _ToastPalette = ({
  Color bg,
  Color fg,
  Color actionFg,
  Color indicator,
});

_ToastPalette _resolveMaterialPalette(
  ColorScheme cs,
  bool isDark,
  MorphToastTone tone,
) {
  switch (tone) {
    case MorphToastTone.neutral:
      return (
        bg: cs.inverseSurface,
        fg: cs.onInverseSurface,
        actionFg: cs.inversePrimary,
        indicator: cs.inversePrimary,
      );
    case MorphToastTone.success:
      return (
        bg: isDark ? const Color(0xFF14532D) : const Color(0xFF166534),
        fg: Colors.white,
        actionFg: const Color(0xFFBBF7D0),
        indicator: const Color(0xFF86EFAC),
      );
    case MorphToastTone.warning:
      return (
        bg: isDark ? const Color(0xFF78350F) : const Color(0xFF92400E),
        fg: Colors.white,
        actionFg: const Color(0xFFFDE68A),
        indicator: const Color(0xFFFCD34D),
      );
    case MorphToastTone.error:
      return (
        bg: cs.error,
        fg: cs.onError,
        actionFg: cs.onError,
        indicator: cs.onError,
      );
  }
}

Color _resolveCupertinoToneColor(
  ColorScheme cs,
  bool isDark,
  MorphToastTone tone,
) {
  switch (tone) {
    case MorphToastTone.neutral:
      return cs.onSurfaceVariant.withValues(alpha: 0.72);
    case MorphToastTone.success:
      return isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
    case MorphToastTone.warning:
      return isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
    case MorphToastTone.error:
      return cs.error;
  }
}

IconData? _defaultToneIcon(MorphToastTone tone) {
  switch (tone) {
    case MorphToastTone.neutral:
      return null;
    case MorphToastTone.success:
      return Icons.check_circle_rounded;
    case MorphToastTone.warning:
      return Icons.warning_amber_rounded;
    case MorphToastTone.error:
      return Icons.error_rounded;
  }
}

class _ActiveToastEntry {
  _ActiveToastEntry({
    required this.entry,
  });

  final OverlayEntry entry;
  VoidCallback? requestDismiss;
  bool removed = false;

  void removeImmediately() {
    if (removed) return;
    removed = true;
    entry.remove();
    if (identical(_activeToastEntry, this)) {
      _activeToastEntry = null;
    }
  }

  void dismiss() {
    if (removed) return;
    final callback = requestDismiss;
    if (callback != null) {
      callback();
    } else {
      removeImmediately();
    }
  }
}

_ActiveToastEntry? _activeToastEntry;

/// Dual-style floating feedback banner/capsule.
///
/// Typically displayed via [showMorphToast], which manages single-instance
/// replacement, swipe-to-dismiss, auto-dismiss timing, and automatic bottom
/// inset avoidance via [MorphChromeInsetsScope].
class MorphToast extends StatelessWidget {
  const MorphToast({
    super.key,
    required this.message,
    this.tone = MorphToastTone.neutral,
    this.icon,
    this.showToneIndicator = true,
    this.actionLabel,
    this.onAction,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Immediately removes any active toast presented via [showMorphToast].
  static void dismissActive() {
    _activeToastEntry?.removeImmediately();
  }

  /// Primary message text shown in the toast.
  final String message;

  /// Semantic tone controlling indicator and Material surface colors.
  final MorphToastTone tone;

  /// Optional leading icon overriding the default [tone] indicator.
  final IconData? icon;

  /// Whether to show a semantic dot or icon before [message].
  final bool showToneIndicator;

  /// Optional label for an inline action button (requires [onAction]).
  final String? actionLabel;

  /// Callback invoked when the inline action button is tapped.
  final VoidCallback? onAction;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface] in
  /// Cupertino mode.
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  void _handleAction(bool hapticsEnabled) {
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    onAction?.call();
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final hasAction = actionLabel != null && onAction != null;

    final Widget? indicatorWidget;
    if (!showToneIndicator && icon == null) {
      indicatorWidget = null;
    } else {
      final indicatorColor = isCupertino
          ? _resolveCupertinoToneColor(cs, isDark, tone)
          : _resolveMaterialPalette(cs, isDark, tone).indicator;
      final resolvedIcon = icon ?? _defaultToneIcon(tone);
      indicatorWidget = Padding(
        padding: const EdgeInsetsDirectional.only(end: 10),
        child: resolvedIcon != null
            ? Icon(resolvedIcon, size: 18, color: indicatorColor)
            : Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  shape: BoxShape.circle,
                ),
              ),
      );
    }

    final Widget surface;
    if (isCupertino) {
      final accent = tone == MorphToastTone.neutral
          ? cs.primary
          : _resolveCupertinoToneColor(cs, isDark, tone);
      final Widget? actionWidget = hasAction
          ? Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: MorphPressableScale(
                enableHaptics: hapticsEnabled,
                onPressed: onAction,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    actionLabel!,
                    style: (theme.textTheme.labelLarge ??
                            const TextStyle(fontSize: 13.5))
                        .copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            )
          : null;

      final row = Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          12,
          hasAction ? 10 : 16,
          12,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ?indicatorWidget,
            Flexible(
              child: Text(
                message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: (theme.textTheme.bodyMedium ??
                        const TextStyle(fontSize: 14))
                    .copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ?actionWidget,
          ],
        ),
      );

      surface = MorphGlassSurface(
        style: MorphUiStyle.cupertino,
        glassEffect: glassEffect,
        useSuperellipse: useSuperellipse,
        useBackdropGroup: false,
        borderRadius: BorderRadius.circular(20),
        cupertinoGradientColors: isDark
            ? const <Color>[Color(0xD81C1C1E), Color(0xC21C1C1E)]
            : const <Color>[Color(0xEBFFFFFF), Color(0xD6F8F9FA)],
        cupertinoBorderColor:
            Colors.white.withValues(alpha: isDark ? 0.24 : 0.78),
        cupertinoShadows: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        child: Material(
          type: MaterialType.transparency,
          child: row,
        ),
      );
    } else {
      final palette = _resolveMaterialPalette(cs, isDark, tone);
      final Widget? actionWidget = hasAction
          ? Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: palette.actionFg,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _handleAction(hapticsEnabled),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            )
          : null;

      surface = Material(
        color: palette.bg,
        elevation: 6.0,
        shadowColor: cs.shadow.withValues(alpha: isDark ? 0.45 : 0.24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            16,
            12,
            hasAction ? 8 : 16,
            12,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ?indicatorWidget,
              Flexible(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: (theme.textTheme.bodyMedium ??
                          const TextStyle(fontSize: 14))
                      .copyWith(color: palette.fg),
                ),
              ),
              ?actionWidget,
            ],
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: surface,
    );
  }
}

/// Presents a single-instance floating [MorphToast] inside the nearest
/// [Overlay], automatically lifting above surrounding bottom chrome reported by
/// [MorphChromeInsetsScope] as well as system safe-area and keyboard insets.
///
/// Showing a new toast immediately replaces any currently active toast without
/// stacking.
MorphToastHandle showMorphToast(
  BuildContext context, {
  required String message,
  MorphToastTone tone = MorphToastTone.neutral,
  IconData? icon,
  bool showToneIndicator = true,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 3),
  bool dismissible = true,
  DismissDirection dismissDirection = DismissDirection.down,
  double? bottomOffset,
  double bottomMargin = 12.0,
  double maxWidth = 480.0,
  bool rootOverlay = true,
  MorphUiStyle? style,
  MorphGlassEffect? glassEffect,
  bool? useSuperellipse,
  bool? enableHaptics,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: rootOverlay);
  if (overlay == null) {
    return MorphToastHandle._dismissed();
  }

  final capturedTheme = Theme.of(context);
  final capturedTextDirection =
      Directionality.maybeOf(context) ?? TextDirection.ltr;
  final capturedChromeBottom =
      bottomOffset ?? MorphChromeInsetsScope.bottomInsetOf(context);
  final capturedDisableAnimations = MediaQuery.disableAnimationsOf(context);

  // Enforce single-instance replacement before inserting the next entry.
  _activeToastEntry?.removeImmediately();

  late final _ActiveToastEntry activeEntry;
  final entry = OverlayEntry(
    builder: (overlayContext) {
      return _MorphToastOverlay(
        activeEntry: activeEntry,
        capturedTheme: capturedTheme,
        capturedTextDirection: capturedTextDirection,
        capturedChromeBottom: capturedChromeBottom,
        disableAnimations: capturedDisableAnimations,
        bottomMargin: bottomMargin,
        maxWidth: maxWidth,
        duration: duration,
        dismissible: dismissible,
        dismissDirection: dismissDirection,
        message: message,
        tone: tone,
        icon: icon,
        showToneIndicator: showToneIndicator,
        actionLabel: actionLabel,
        onAction: onAction,
        style: style,
        glassEffect: glassEffect,
        useSuperellipse: useSuperellipse,
        enableHaptics: enableHaptics,
      );
    },
  );

  activeEntry = _ActiveToastEntry(entry: entry);
  _activeToastEntry = activeEntry;
  overlay.insert(entry);

  return MorphToastHandle._(
    isVisible: () => !activeEntry.removed,
    onDismiss: activeEntry.dismiss,
  );
}

class _MorphToastOverlay extends StatefulWidget {
  const _MorphToastOverlay({
    required this.activeEntry,
    required this.capturedTheme,
    required this.capturedTextDirection,
    required this.capturedChromeBottom,
    required this.disableAnimations,
    required this.bottomMargin,
    required this.maxWidth,
    required this.duration,
    required this.dismissible,
    required this.dismissDirection,
    required this.message,
    required this.tone,
    required this.icon,
    required this.showToneIndicator,
    required this.actionLabel,
    required this.onAction,
    required this.style,
    required this.glassEffect,
    required this.useSuperellipse,
    required this.enableHaptics,
  });

  final _ActiveToastEntry activeEntry;
  final ThemeData capturedTheme;
  final TextDirection capturedTextDirection;
  final double capturedChromeBottom;
  final bool disableAnimations;
  final double bottomMargin;
  final double maxWidth;
  final Duration duration;
  final bool dismissible;
  final DismissDirection dismissDirection;
  final String message;
  final MorphToastTone tone;
  final IconData? icon;
  final bool showToneIndicator;
  final String? actionLabel;
  final VoidCallback? onAction;
  final MorphUiStyle? style;
  final MorphGlassEffect? glassEffect;
  final bool? useSuperellipse;
  final bool? enableHaptics;

  @override
  State<_MorphToastOverlay> createState() => _MorphToastOverlayState();
}

class _MorphToastOverlayState extends State<_MorphToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  final Key _dismissKey = UniqueKey();
  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      reverseDuration: widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 180),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _opacity = _curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(_curved);

    widget.activeEntry.requestDismiss = _dismiss;

    if (widget.disableAnimations) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }

    if (widget.duration > Duration.zero) {
      _autoDismissTimer = Timer(widget.duration, _dismiss);
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    if (identical(widget.activeEntry.requestDismiss, _dismiss)) {
      widget.activeEntry.requestDismiss = null;
    }
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    if (_dismissing || widget.activeEntry.removed) return;
    _dismissing = true;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;

    if (widget.disableAnimations || !mounted) {
      widget.activeEntry.removeImmediately();
      return;
    }

    _controller.reverse().whenComplete(() {
      widget.activeEntry.removeImmediately();
    });
  }

  void _handleImmediateRemove() {
    _dismissing = true;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    widget.activeEntry.removeImmediately();
  }

  @override
  Widget build(BuildContext context) {
    final overlayMq = MediaQuery.of(context);
    final effectiveBottom = math.max(
      widget.capturedChromeBottom,
      math.max(overlayMq.viewPadding.bottom, overlayMq.viewInsets.bottom),
    );

    final VoidCallback? wrappedAction =
        widget.actionLabel != null && widget.onAction != null
            ? () {
                widget.onAction?.call();
                _dismiss();
              }
            : null;

    Widget toast = MorphToast(
      message: widget.message,
      tone: widget.tone,
      icon: widget.icon,
      showToneIndicator: widget.showToneIndicator,
      actionLabel: widget.actionLabel,
      onAction: wrappedAction,
      style: widget.style,
      glassEffect: widget.glassEffect,
      useSuperellipse: widget.useSuperellipse,
      enableHaptics: widget.enableHaptics,
    );

    if (widget.dismissible) {
      toast = Dismissible(
        key: _dismissKey,
        direction: widget.dismissDirection,
        onDismissed: (_) => _handleImmediateRemove(),
        child: toast,
      );
    }

    if (!widget.disableAnimations) {
      toast = FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: toast,
        ),
      );
    }

    return Theme(
      data: widget.capturedTheme,
      child: Directionality(
        textDirection: widget.capturedTextDirection,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16.0 + overlayMq.viewPadding.left,
              0.0,
              16.0 + overlayMq.viewPadding.right,
              effectiveBottom + widget.bottomMargin,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              child: toast,
            ),
          ),
        ),
      ),
    );
  }
}
