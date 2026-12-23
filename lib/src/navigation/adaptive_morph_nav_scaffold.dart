import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';
import 'morph_floating_nav_bar.dart';
import 'morph_nav_models.dart';
import 'morph_nav_theme.dart';

/// Inherited navigation layout metadata exposed to descendants of
/// [AdaptiveMorphNavScaffold].
///
/// Inside [AdaptiveMorphNavScaffold.body], `Scaffold(extendBody: true)`
/// automatically measures the floating dock and folds its height into
/// `MediaQuery.padding.bottom`. Use [bottomPaddingOf] or [contentPaddingOf]
/// instead of manually adding dock height constants.
class MorphNavScope extends InheritedWidget {
  const MorphNavScope({
    super.key,
    required this.isUsingRail,
    required this.dockBottomInset,
    this.isMinimized = false,
    required super.child,
  });

  /// Whether the scaffold is currently showing the wide-screen [NavigationRail]
  /// instead of the bottom [MorphFloatingNavBar].
  final bool isUsingRail;

  /// Effective bottom inset reported by `MediaQuery.paddingOf(context).bottom`
  /// at the scaffold body boundary (includes the measured floating dock height
  /// in mobile mode, or only the system inset in rail mode).
  final double dockBottomInset;

  /// Whether the floating dock is currently minimized (compact or hidden) due
  /// to vertical scroll activity. Always `false` in rail mode.
  final bool isMinimized;

  /// Returns the nearest [MorphNavScope], or `null` if none exists.
  static MorphNavScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MorphNavScope>();
  }

  /// Whether the enclosing [AdaptiveMorphNavScaffold] is currently in rail
  /// mode (defaults to `false` if outside a scaffold).
  static bool isUsingRailOf(BuildContext context) {
    return maybeOf(context)?.isUsingRail ?? false;
  }

  /// Whether the enclosing [AdaptiveMorphNavScaffold] floating dock is
  /// currently minimized (defaults to `false` if outside a scaffold).
  static bool isMinimizedOf(BuildContext context) {
    return maybeOf(context)?.isMinimized ?? false;
  }

  /// Recommended bottom padding for scrollable lists inside
  /// [AdaptiveMorphNavScaffold.body].
  ///
  /// Uses `MediaQuery.paddingOf(context).bottom` directly so the floating dock
  /// height is never double-counted in narrow mode and collapses cleanly to
  /// system padding + [extra] in wide rail mode.
  static double bottomPaddingOf(BuildContext context, {double extra = 16.0}) {
    return MediaQuery.paddingOf(context).bottom + extra;
  }

  /// Returns [base] with `MediaQuery.paddingOf(context).bottom` added to its
  /// bottom edge.
  static EdgeInsets contentPaddingOf(
    BuildContext context, [
    EdgeInsets base = EdgeInsets.zero,
  ]) {
    return base.copyWith(
      bottom: base.bottom + MediaQuery.paddingOf(context).bottom,
    );
  }

  @override
  bool updateShouldNotify(covariant MorphNavScope oldWidget) {
    return oldWidget.isUsingRail != isUsingRail ||
        oldWidget.dockBottomInset != dockBottomInset ||
        oldWidget.isMinimized != isMinimized;
  }
}

/// Responsive navigation shell that switches between [MorphFloatingNavBar]
/// (narrow viewports) and [NavigationRail] (wide viewports) at
/// [railBreakpoint] while preserving [body] widget state and scroll positions.
///
/// In narrow mode, `Scaffold(extendBody: true)` automatically measures the
/// bottom floating dock and exposes the inset through
/// `MediaQuery.padding.bottom` and [MorphNavScope].
class AdaptiveMorphNavScaffold extends StatefulWidget {
  const AdaptiveMorphNavScaffold({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.onDestinationReselected,
    required this.body,
    this.action,
    this.appBar,
    this.backgroundColor,
    this.railBreakpoint,
    this.railLabelType = NavigationRailLabelType.all,
    this.railTrailing,
    this.style,
    this.enableHaptics,
    this.showBottomScrim = true,
    this.scrollBehavior,
    this.scrollMinimizeThreshold = 28.0,
  })  : assert(
          destinations.length > 0,
          'AdaptiveMorphNavScaffold requires at least one destination.',
        ),
        assert(
          scrollMinimizeThreshold > 0,
          'scrollMinimizeThreshold must be greater than zero.',
        );

  /// Top-level navigation destinations shared by dock and rail modes.
  final List<MorphNavDestination> destinations;

  /// Index of the currently selected destination.
  final int selectedIndex;

  /// Invoked when a different destination is selected.
  final ValueChanged<int> onDestinationSelected;

  /// Invoked when the already-selected destination is tapped again.
  final ValueChanged<int>? onDestinationReselected;

  /// Main page content (for example a [MorphLazyIndexedStack] or router view).
  /// Reparented via a stable [GlobalKey] across breakpoint changes so state
  /// and scroll offsets remain intact.
  final Widget body;

  /// Optional action rendered as the circular orb in dock mode and a small
  /// [FloatingActionButton] in the leading slot of [NavigationRail].
  final MorphNavAction? action;

  /// Optional top app bar shared across dock and rail layouts.
  final PreferredSizeWidget? appBar;

  /// Optional scaffold background color override.
  final Color? backgroundColor;

  /// Width threshold (in logical pixels) for switching to [NavigationRail].
  /// Defaults to [MorphNavThemeData.railBreakpoint] (`600.0`).
  final double? railBreakpoint;

  /// Label visibility mode for [NavigationRail].
  final NavigationRailLabelType railLabelType;

  /// Optional widget rendered at the bottom of [NavigationRail].
  final Widget? railTrailing;

  /// Optional style override taking precedence over [MorphNavThemeData.style].
  final MorphUiStyle? style;

  /// Optional haptic toggle overriding [MorphNavThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether to render the subtle bottom fade gradient behind the floating
  /// dock in narrow mode.
  final bool showBottomScrim;

  /// Scroll-linked dock behavior overriding
  /// [MorphNavThemeData.scrollBehavior].
  final MorphNavScrollBehavior? scrollBehavior;

  /// Accumulated vertical scroll delta (in logical pixels) required to toggle
  /// between expanded and minimized states when [scrollBehavior] is
  /// [MorphNavScrollBehavior.compact] or [MorphNavScrollBehavior.hide].
  final double scrollMinimizeThreshold;

  @override
  State<AdaptiveMorphNavScaffold> createState() =>
      _AdaptiveMorphNavScaffoldState();
}

class _AdaptiveMorphNavScaffoldState extends State<AdaptiveMorphNavScaffold> {
  final GlobalKey _bodyKey = GlobalKey(debugLabel: 'AdaptiveMorphNavBody');
  bool _isMinimized = false;
  double _scrollAccumulator = 0.0;

  int get _clampedIndex =>
      widget.selectedIndex.clamp(0, widget.destinations.length - 1);

  @override
  void didUpdateWidget(covariant AdaptiveMorphNavScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.scrollBehavior == MorphNavScrollBehavior.none) {
      _isMinimized = false;
      _scrollAccumulator = 0.0;
    }
  }

  bool _handleScrollNotification(
    ScrollNotification notification,
    MorphNavScrollBehavior behavior,
  ) {
    if (behavior == MorphNavScrollBehavior.none ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      final metrics = notification.metrics;
      if (metrics.pixels <= metrics.minScrollExtent + 4.0) {
        _scrollAccumulator = 0.0;
        if (_isMinimized) {
          setState(() => _isMinimized = false);
        }
        return false;
      }
      final delta = notification.scrollDelta ?? 0.0;
      if (delta == 0.0) {
        return false;
      }
      if (metrics.pixels >= metrics.maxScrollExtent && delta > 0) {
        return false;
      }
      if ((delta > 0 && _scrollAccumulator < 0) ||
          (delta < 0 && _scrollAccumulator > 0)) {
        _scrollAccumulator = 0.0;
      }
      _scrollAccumulator += delta;

      if (_scrollAccumulator >= widget.scrollMinimizeThreshold &&
          !_isMinimized) {
        _scrollAccumulator = 0.0;
        setState(() => _isMinimized = true);
      } else if (_scrollAccumulator <= -widget.scrollMinimizeThreshold &&
          _isMinimized) {
        _scrollAccumulator = 0.0;
        setState(() => _isMinimized = false);
      }
    }
    return false;
  }

  bool _hapticsEnabled(BuildContext context) {
    return widget.enableHaptics ?? MorphNavThemeData.of(context).enableHaptics;
  }

  void _handleRailSelect(BuildContext context, int index) {
    if (index == _clampedIndex) {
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

  Widget _buildScopedBody({
    required bool isUsingRail,
    required bool isMinimized,
  }) {
    return Builder(
      builder: (bodyContext) {
        final bottomInset = MediaQuery.paddingOf(bodyContext).bottom;
        return MorphNavScope(
          isUsingRail: isUsingRail,
          dockBottomInset: bottomInset,
          isMinimized: isMinimized,
          child: KeyedSubtree(
            key: _bodyKey,
            child: widget.body,
          ),
        );
      },
    );
  }

  Widget _buildRailLeadingAction(BuildContext context, MorphNavAction action) {
    final cs = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isPrimary = action.prominence == MorphNavActionProminence.primary;
    final interactive = action.isInteractive;
    final fg = isPrimary ? cs.onPrimaryContainer : cs.onSecondaryContainer;
    final bg = isPrimary ? cs.primaryContainer : cs.secondaryContainer;

    final Widget glyph;
    if (action.loading) {
      glyph = SizedBox(
        key: const ValueKey<String>('morph_rail_action_loading'),
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: fg),
      );
    } else if (action.child != null) {
      glyph = KeyedSubtree(
        key: const ValueKey<String>('morph_rail_action_custom'),
        child: action.child!,
      );
    } else {
      glyph = Icon(
        action.icon,
        key: ValueKey<Object>(action.icon),
        color: action.enabled ? fg : fg.withValues(alpha: 0.38),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: FloatingActionButton.small(
        tooltip: action.tooltip,
        backgroundColor: action.enabled ? bg : cs.surfaceContainerHigh,
        foregroundColor: fg,
        elevation: action.enabled ? (isPrimary ? 2 : 0) : 0,
        onPressed: interactive
            ? () {
                if (_hapticsEnabled(context)) {
                  HapticFeedback.lightImpact();
                }
                action.onPressed?.call();
              }
            : null,
        child: AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.80, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: glyph,
        ),
      ),
    );
  }

  Widget _buildBadgeIcon(MorphNavDestination d, {required bool selected}) {
    final icon = Icon(d.iconFor(selected: selected));
    if (d.badge == null) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        icon,
        PositionedDirectional(
          top: -4,
          end: -7,
          child: d.badge!,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final navTheme = MorphNavThemeData.of(context);
    final breakpoint = widget.railBreakpoint ?? navTheme.railBreakpoint;
    final useRail = MediaQuery.sizeOf(context).width >= breakpoint;
    final index = _clampedIndex;

    if (useRail) {
      return Scaffold(
        appBar: widget.appBar,
        backgroundColor: widget.backgroundColor,
        body: SafeArea(
          top: widget.appBar == null,
          child: Row(
            children: <Widget>[
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: (i) => _handleRailSelect(context, i),
                labelType: widget.railLabelType,
                leading: widget.action == null
                    ? null
                    : _buildRailLeadingAction(context, widget.action!),
                trailing: widget.railTrailing,
                destinations: widget.destinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: _buildBadgeIcon(d, selected: false),
                        selectedIcon: _buildBadgeIcon(d, selected: true),
                        label: Text(d.label),
                      ),
                    )
                    .toList(growable: false),
              ),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(
                child: _buildScopedBody(
                  isUsingRail: true,
                  isMinimized: false,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final effectiveScrollBehavior =
        widget.scrollBehavior ?? navTheme.scrollBehavior;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isMinimized =
        effectiveScrollBehavior != MorphNavScrollBehavior.none && _isMinimized;

    final scopedBody = _buildScopedBody(
      isUsingRail: false,
      isMinimized: isMinimized,
    );
    final body = effectiveScrollBehavior == MorphNavScrollBehavior.none
        ? scopedBody
        : NotificationListener<ScrollNotification>(
            onNotification: (n) =>
                _handleScrollNotification(n, effectiveScrollBehavior),
            child: scopedBody,
          );

    final navBar = MorphFloatingNavBar(
      destinations: widget.destinations,
      selectedIndex: index,
      onDestinationSelected: widget.onDestinationSelected,
      onDestinationReselected: widget.onDestinationReselected,
      action: widget.action,
      style: widget.style,
      enableHaptics: widget.enableHaptics,
      showBottomScrim: widget.showBottomScrim,
      compact: effectiveScrollBehavior == MorphNavScrollBehavior.compact &&
          isMinimized,
    );

    final bottomBar = effectiveScrollBehavior == MorphNavScrollBehavior.hide
        ? IgnorePointer(
            ignoring: isMinimized,
            child: AnimatedSlide(
              offset: isMinimized ? const Offset(0, 1.25) : Offset.zero,
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: isMinimized ? 0.0 : 1.0,
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: navBar,
              ),
            ),
          )
        : navBar;

    return Scaffold(
      appBar: widget.appBar,
      backgroundColor: widget.backgroundColor,
      extendBody: true,
      body: body,
      bottomNavigationBar: bottomBar,
    );
  }
}
