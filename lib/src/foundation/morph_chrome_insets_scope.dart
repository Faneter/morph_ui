import 'package:material_ui/material_ui.dart';

/// Lightweight inherited contract exposing surrounding floating chrome insets
/// so decoupled component families (such as toasts or banners) can avoid
/// overlapping bottom docks or top bars without importing `navigation/`.
class MorphChromeInsetsScope extends InheritedWidget {
  const MorphChromeInsetsScope({
    super.key,
    this.bottomChromeInset = 0.0,
    this.topChromeInset = 0.0,
    this.isBottomChromeMinimized = false,
    required super.child,
  });

  /// Effective bottom inset occupied by floating bottom chrome (plus system
  /// safe-area padding when reported by `Scaffold`).
  final double bottomChromeInset;

  /// Effective top inset occupied by floating top chrome.
  final double topChromeInset;

  /// Whether floating bottom chrome is currently minimized (compact or hidden).
  final bool isBottomChromeMinimized;

  /// Returns the nearest [MorphChromeInsetsScope], or `null` if none exists.
  static MorphChromeInsetsScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MorphChromeInsetsScope>();
  }

  /// Returns the nearest [bottomChromeInset], falling back to
  /// `MediaQuery.paddingOf(context).bottom` when no scope is present.
  static double bottomInsetOf(BuildContext context) {
    return maybeOf(context)?.bottomChromeInset ??
        MediaQuery.paddingOf(context).bottom;
  }

  /// Returns [bottomInsetOf] plus [extra] margin, convenient for positioning
  /// floating feedback surfaces (such as toasts) above bottom chrome.
  static double bottomPaddingOf(BuildContext context, {double extra = 12.0}) {
    return bottomInsetOf(context) + extra;
  }

  /// Returns the nearest [topChromeInset], falling back to
  /// `MediaQuery.paddingOf(context).top` when no scope is present.
  static double topInsetOf(BuildContext context) {
    return maybeOf(context)?.topChromeInset ?? MediaQuery.paddingOf(context).top;
  }

  /// Returns [topInsetOf] plus [extra] margin, convenient for padding
  /// scrollable content beneath a floating/translucent top app bar when
  /// `extendBodyBehindAppBar` is `true`.
  static double topPaddingOf(BuildContext context, {double extra = 0.0}) {
    return topInsetOf(context) + extra;
  }

  /// Returns whether enclosing bottom chrome is currently minimized.
  static bool isBottomMinimizedOf(BuildContext context) {
    return maybeOf(context)?.isBottomChromeMinimized ?? false;
  }

  @override
  bool updateShouldNotify(covariant MorphChromeInsetsScope oldWidget) {
    return oldWidget.bottomChromeInset != bottomChromeInset ||
        oldWidget.topChromeInset != topChromeInset ||
        oldWidget.isBottomChromeMinimized != isBottomChromeMinimized;
  }
}
