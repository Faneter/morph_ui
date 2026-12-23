import 'package:material_ui/material_ui.dart';

/// Stateful vertical scroll direction tracker that collapses chrome after
/// scrolling down past [threshold] and expands it when scrolling up past
/// [threshold] or returning near the top.
class MorphScrollDirectionTracker {
  MorphScrollDirectionTracker({
    this.threshold = 28.0,
    this.topExpandTolerance = 4.0,
  }) : assert(threshold > 0, 'threshold must be greater than zero.');

  /// Accumulated vertical scroll delta (in logical pixels) required to toggle
  /// [isCollapsed].
  double threshold;

  /// Distance from `minScrollExtent` within which chrome automatically expands.
  final double topExpandTolerance;

  bool _isCollapsed = false;
  double _accumulator = 0.0;

  /// Whether tracked chrome is currently collapsed/minimized.
  bool get isCollapsed => _isCollapsed;

  /// Resets accumulation and expands chrome. Returns `true` if [isCollapsed]
  /// changed.
  bool reset() {
    _accumulator = 0.0;
    if (!_isCollapsed) return false;
    _isCollapsed = false;
    return true;
  }

  /// Processes a vertical scroll update sample. Returns `true` if [isCollapsed]
  /// changed and listeners should rebuild.
  bool handleScrollUpdate({
    required double pixels,
    required double minScrollExtent,
    required double maxScrollExtent,
    required double delta,
  }) {
    if (pixels <= minScrollExtent + topExpandTolerance) {
      _accumulator = 0.0;
      if (_isCollapsed) {
        _isCollapsed = false;
        return true;
      }
      return false;
    }
    if (delta == 0.0) {
      return false;
    }
    if (pixels >= maxScrollExtent && delta > 0) {
      return false;
    }
    if ((delta > 0 && _accumulator < 0) || (delta < 0 && _accumulator > 0)) {
      _accumulator = 0.0;
    }
    _accumulator += delta;

    if (_accumulator >= threshold && !_isCollapsed) {
      _accumulator = 0.0;
      _isCollapsed = true;
      return true;
    }
    if (_accumulator <= -threshold && _isCollapsed) {
      _accumulator = 0.0;
      _isCollapsed = false;
      return true;
    }
    return false;
  }

  /// Convenience adapter for [NotificationListener<ScrollNotification>].
  /// Returns `true` if [isCollapsed] changed.
  bool handleNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical ||
        notification is! ScrollUpdateNotification) {
      return false;
    }
    final metrics = notification.metrics;
    return handleScrollUpdate(
      pixels: metrics.pixels,
      minScrollExtent: metrics.minScrollExtent,
      maxScrollExtent: metrics.maxScrollExtent,
      delta: notification.scrollDelta ?? 0.0,
    );
  }
}
