import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_action_orb.dart';
import '../foundation/morph_chrome_insets_scope.dart';
import '../foundation/morph_liquid_glass_shader.dart';
import '../foundation/morph_scroll_direction_tracker.dart';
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

  /// Recommended top padding for scrollable lists inside
  /// [AdaptiveMorphNavScaffold.body] when `extendBodyBehindAppBar` is `true`.
  static double topPaddingOf(BuildContext context, {double extra = 0.0}) {
    return MediaQuery.paddingOf(context).top + extra;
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

  /// Returns [base] expanded by the active top and/or bottom safe-area chrome
  /// insets from `MediaQuery.paddingOf(context)`.
  static EdgeInsets chromePaddingOf(
    BuildContext context, {
    EdgeInsets base = EdgeInsets.zero,
    bool includeTop = true,
    bool includeBottom = true,
  }) {
    final mediaPadding = MediaQuery.paddingOf(context);
    return base.copyWith(
      top: includeTop ? base.top + mediaPadding.top : base.top,
      bottom: includeBottom ? base.bottom + mediaPadding.bottom : base.bottom,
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
/// `MediaQuery.padding.bottom`, [MorphChromeInsetsScope], and [MorphNavScope].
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
    this.extendBodyBehindAppBar = false,
    this.backgroundColor,
    this.railBreakpoint,
    this.railLabelType = NavigationRailLabelType.all,
    this.railTrailing,
    this.style,
    this.enableHaptics,
    this.showBottomScrim = true,
    this.scrollBehavior,
    this.scrollMinimizeThreshold = 28.0,
    this.bottomAccessory,
    this.bottomAccessoryTray,
    this.isBottomAccessoryExpanded = false,
    this.onDismissBottomAccessory,
    this.hideAccessoryOnScroll = true,
    this.bottomAccessoryGap = 8.0,
    this.bottomAccessoryMaxWidth = 640.0,
    this.bottomAccessoryBarrierColor,
  })  : assert(
          destinations.length > 0,
          'AdaptiveMorphNavScaffold requires at least one destination.',
        ),
        assert(
          scrollMinimizeThreshold > 0,
          'scrollMinimizeThreshold must be greater than zero.',
        ),
        assert(
          bottomAccessoryGap >= 0,
          'bottomAccessoryGap must be non-negative.',
        ),
        assert(
          bottomAccessoryMaxWidth > 0,
          'bottomAccessoryMaxWidth must be greater than zero.',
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

  /// Whether [body] extends behind [appBar] so translucent scrolled-under
  /// glass surfaces (such as `MorphAppBar(scrolledUnderGlass: true)`) can blur
  /// real scrolling content.
  ///
  /// When `true`, pad scrollable content using [MorphNavScope.topPaddingOf],
  /// [MorphNavScope.chromePaddingOf], or `MorphChromeInsetsScope.topPaddingOf`.
  final bool extendBodyBehindAppBar;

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

  /// Optional persistent bottom accessory (such as a `MorphFloatingComposer`)
  /// docked above [MorphFloatingNavBar] in narrow mode and centered in the main
  /// content pane in wide [NavigationRail] mode.
  ///
  /// When the soft keyboard opens, [MorphFloatingNavBar] remains stationary
  /// behind the keyboard while [bottomAccessory] and [bottomAccessoryTray] lift
  /// independently with `viewInsets.bottom`.
  final Widget? bottomAccessory;

  /// Optional floating tray (such as a `MorphComposerTray`) anchored directly
  /// above [bottomAccessory] when [isBottomAccessoryExpanded] is `true`.
  final Widget? bottomAccessoryTray;

  /// Whether [bottomAccessory] is currently in its expanded editing state,
  /// showing the scrim barrier, [bottomAccessoryTray], and intercepting system
  /// back / Escape dismissal when [onDismissBottomAccessory] is provided.
  final bool isBottomAccessoryExpanded;

  /// Called when the user taps the background barrier, presses system back, or
  /// presses Escape while [isBottomAccessoryExpanded] is `true`.
  final VoidCallback? onDismissBottomAccessory;

  /// Whether [bottomAccessory] collapses with vertical scrolling when
  /// [scrollBehavior] is [MorphNavScrollBehavior.compact] or
  /// [MorphNavScrollBehavior.hide] (never hides while expanded or while the
  /// keyboard is visible). Defaults to `true`.
  final bool hideAccessoryOnScroll;

  /// Vertical spacing between [MorphFloatingNavBar] (or the soft keyboard) and
  /// [bottomAccessory], and between [bottomAccessory] and
  /// [bottomAccessoryTray]. Defaults to `8.0`.
  final double bottomAccessoryGap;

  /// Maximum width of [bottomAccessory] and [bottomAccessoryTray] in wide
  /// [NavigationRail] mode. Defaults to `640.0`.
  final double bottomAccessoryMaxWidth;

  /// Optional scrim barrier color shown behind [bottomAccessory] and
  /// [bottomAccessoryTray] when [isBottomAccessoryExpanded] is `true`.
  final Color? bottomAccessoryBarrierColor;

  @override
  State<AdaptiveMorphNavScaffold> createState() =>
      _AdaptiveMorphNavScaffoldState();
}

enum _MorphAccessorySlot { scaffold, barrier, accessory, tray }

class _MorphAccessoryBodyConstraints extends BoxConstraints {
  const _MorphAccessoryBodyConstraints({
    required super.maxWidth,
    required super.maxHeight,
    required this.extraBottomInset,
    required this.accessoryChromeInset,
  });

  final double extraBottomInset;
  final double accessoryChromeInset;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _MorphAccessoryBodyConstraints &&
        super == other &&
        other.extraBottomInset == extraBottomInset &&
        other.accessoryChromeInset == accessoryChromeInset;
  }

  @override
  int get hashCode =>
      Object.hash(super.hashCode, extraBottomInset, accessoryChromeInset);
}

class _MorphAccessoryLayoutDelegate extends MultiChildLayoutDelegate {
  _MorphAccessoryLayoutDelegate({
    required this.horizontalMargin,
    required this.maxWidth,
    required this.dockBaseBottom,
    required this.viewInsetsBottom,
    required this.topSafePadding,
    required this.bottomAccessoryGap,
    required this.navBarTopPadding,
    required this.navBarBottomMargin,
    required this.useRail,
    required this.isNavBarHidden,
    required this.isAccessoryHiddenByScroll,
  });

  final double horizontalMargin;
  final double? maxWidth;
  final double dockBaseBottom;
  final double viewInsetsBottom;
  final double topSafePadding;
  final double bottomAccessoryGap;
  final double navBarTopPadding;
  final double navBarBottomMargin;
  final bool useRail;
  final bool isNavBarHidden;
  final bool isAccessoryHiddenByScroll;

  @override
  void performLayout(Size size) {
    final availableWidth = math.max(0.0, size.width - horizontalMargin * 2);
    final slotWidth = maxWidth != null
        ? math.min(availableWidth, maxWidth!)
        : availableWidth;
    final slotX = (size.width - slotWidth) / 2;

    Size accessorySize = Size.zero;
    if (hasChild(_MorphAccessorySlot.accessory)) {
      final maxAccessoryHeight =
          math.max(0.0, size.height - topSafePadding - bottomAccessoryGap);
      accessorySize = layoutChild(
        _MorphAccessorySlot.accessory,
        BoxConstraints(
          minWidth: slotWidth,
          maxWidth: slotWidth,
          maxHeight: maxAccessoryHeight,
        ),
      );
    }

    final keyboardBottom =
        viewInsetsBottom > 0 ? viewInsetsBottom + bottomAccessoryGap : 0.0;
    final accessoryBottom = math.max(dockBaseBottom, keyboardBottom);
    final accessoryTop = math.max(
      topSafePadding,
      size.height - accessoryBottom - accessorySize.height,
    );

    if (hasChild(_MorphAccessorySlot.accessory)) {
      positionChild(_MorphAccessorySlot.accessory, Offset(slotX, accessoryTop));
    }

    if (hasChild(_MorphAccessorySlot.tray)) {
      final maxTrayHeight =
          math.max(0.0, accessoryTop - topSafePadding - bottomAccessoryGap);
      final traySize = layoutChild(
        _MorphAccessorySlot.tray,
        BoxConstraints(
          minWidth: slotWidth,
          maxWidth: slotWidth,
          maxHeight: maxTrayHeight,
        ),
      );
      final trayTop = math.max(
        topSafePadding,
        accessoryTop - bottomAccessoryGap - traySize.height,
      );
      positionChild(_MorphAccessorySlot.tray, Offset(slotX, trayTop));
    }

    final double extraBottomInset;
    final double accessoryChromeInset;
    if (isAccessoryHiddenByScroll) {
      extraBottomInset = 0.0;
      accessoryChromeInset = 0.0;
    } else if (useRail) {
      extraBottomInset = navBarBottomMargin + accessorySize.height;
      accessoryChromeInset = extraBottomInset;
    } else if (isNavBarHidden) {
      extraBottomInset = 0.0;
      accessoryChromeInset = navBarBottomMargin + accessorySize.height;
    } else {
      extraBottomInset = math.max(
        0.0,
        (bottomAccessoryGap - navBarTopPadding) + accessorySize.height,
      );
      accessoryChromeInset = extraBottomInset;
    }

    if (hasChild(_MorphAccessorySlot.scaffold)) {
      layoutChild(
        _MorphAccessorySlot.scaffold,
        _MorphAccessoryBodyConstraints(
          maxWidth: size.width,
          maxHeight: size.height,
          extraBottomInset: extraBottomInset,
          accessoryChromeInset: accessoryChromeInset,
        ),
      );
      positionChild(_MorphAccessorySlot.scaffold, Offset.zero);
    }

    if (hasChild(_MorphAccessorySlot.barrier)) {
      layoutChild(_MorphAccessorySlot.barrier, BoxConstraints.tight(size));
      positionChild(_MorphAccessorySlot.barrier, Offset.zero);
    }
  }

  @override
  bool shouldRelayout(covariant _MorphAccessoryLayoutDelegate oldDelegate) {
    return oldDelegate.horizontalMargin != horizontalMargin ||
        oldDelegate.maxWidth != maxWidth ||
        oldDelegate.dockBaseBottom != dockBaseBottom ||
        oldDelegate.viewInsetsBottom != viewInsetsBottom ||
        oldDelegate.topSafePadding != topSafePadding ||
        oldDelegate.bottomAccessoryGap != bottomAccessoryGap ||
        oldDelegate.navBarTopPadding != navBarTopPadding ||
        oldDelegate.navBarBottomMargin != navBarBottomMargin ||
        oldDelegate.useRail != useRail ||
        oldDelegate.isNavBarHidden != isNavBarHidden ||
        oldDelegate.isAccessoryHiddenByScroll != isAccessoryHiddenByScroll;
  }
}

class _AdaptiveMorphNavScaffoldState extends State<AdaptiveMorphNavScaffold>
    with SingleTickerProviderStateMixin {
  final GlobalKey _bodyKey = GlobalKey(debugLabel: 'AdaptiveMorphNavBody');
  final GlobalKey _accessoryKey =
      GlobalKey(debugLabel: 'AdaptiveMorphNavBottomAccessory');
  final GlobalKey _trayKey =
      GlobalKey(debugLabel: 'AdaptiveMorphNavBottomAccessoryTray');
  final BackdropKey _dockBackdropKey = BackdropKey();
  late final MorphScrollDirectionTracker _scrollTracker =
      MorphScrollDirectionTracker(threshold: widget.scrollMinimizeThreshold);
  late final AnimationController _trayAnimController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 160),
    value: widget.isBottomAccessoryExpanded ? 1.0 : 0.0,
  );
  late final Animation<double> _trayOpacity = CurvedAnimation(
    parent: _trayAnimController,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
  );
  late final Animation<Offset> _traySlide = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _trayAnimController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
  );

  double _extraBottomInset = 0.0;
  double _accessoryChromeInset = 0.0;

  int get _clampedIndex =>
      widget.selectedIndex.clamp(0, widget.destinations.length - 1);

  @override
  void didUpdateWidget(covariant AdaptiveMorphNavScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scrollTracker.threshold = widget.scrollMinimizeThreshold;
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.scrollBehavior == MorphNavScrollBehavior.none) {
      _scrollTracker.reset();
    }
    if (widget.isBottomAccessoryExpanded !=
        oldWidget.isBottomAccessoryExpanded) {
      final disableAnimations =
          mounted && MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _trayAnimController.value =
            widget.isBottomAccessoryExpanded ? 1.0 : 0.0;
      } else if (widget.isBottomAccessoryExpanded) {
        _trayAnimController.forward();
      } else {
        _trayAnimController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _trayAnimController.dispose();
    super.dispose();
  }

  bool _handleScrollNotification(
    ScrollNotification notification,
    MorphNavScrollBehavior behavior,
  ) {
    if (behavior == MorphNavScrollBehavior.none) {
      return false;
    }
    if (_scrollTracker.handleNotification(notification)) {
      setState(() {});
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
    bool isBottomChromeHidden = false,
  }) {
    return Builder(
      builder: (bodyContext) {
        final mq = MediaQuery.of(bodyContext);
        final mediaPadding = mq.padding;
        final viewPadding = mq.viewPadding;
        final addedBottom = widget.bottomAccessory == null
            ? 0.0
            : _extraBottomInset;
        final addedHiddenChrome = widget.bottomAccessory == null
            ? 0.0
            : _accessoryChromeInset;
        final effectiveMediaPaddingBottom = mediaPadding.bottom + addedBottom;
        final effectiveBottomChromeInset = isBottomChromeHidden
            ? viewPadding.bottom + addedHiddenChrome
            : (isUsingRail
                ? math.max(mediaPadding.bottom, viewPadding.bottom) +
                    addedBottom
                : effectiveMediaPaddingBottom);
        final Widget scoped = MorphChromeInsetsScope(
          bottomChromeInset: effectiveBottomChromeInset,
          topChromeInset: mediaPadding.top,
          isBottomChromeMinimized: isMinimized,
          child: MorphNavScope(
            isUsingRail: isUsingRail,
            dockBottomInset: effectiveMediaPaddingBottom,
            isMinimized: isMinimized,
            child: KeyedSubtree(
              key: _bodyKey,
              child: widget.body,
            ),
          ),
        );
        if (addedBottom <= 0) {
          return scoped;
        }
        return MediaQuery(
          data: mq.copyWith(
            padding: mediaPadding.copyWith(bottom: effectiveMediaPaddingBottom),
          ),
          child: scoped,
        );
      },
    );
  }

  Widget _wrapDismissHandlers({
    required bool active,
    required Widget child,
  }) {
    final onDismiss = widget.onDismissBottomAccessory;
    final canDismiss = active && onDismiss != null;
    final wrapped = PopScope(
      canPop: !canDismiss,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canDismiss) {
          onDismiss();
        }
      },
      child: child,
    );
    if (!canDismiss) {
      return wrapped;
    }
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): onDismiss,
      },
      child: wrapped,
    );
  }

  Widget _buildAccessoryOverlay({
    required BuildContext context,
    required MorphNavThemeData navTheme,
    required bool isCupertino,
    required bool disableAnimations,
    required bool isExpanded,
    required bool isAccessoryHiddenByScroll,
    required bool isNavBarHidden,
    required bool useRail,
    required double dockBaseBottom,
    required double viewInsetsBottom,
    required double topSafePadding,
    required double horizontalMargin,
    required double? maxWidth,
    required Widget Function(
      BuildContext context,
      double extraBottomInset,
      double accessoryChromeInset,
    ) scaffoldBuilder,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultBarrier =
        Colors.black.withValues(alpha: isDark ? 0.28 : 0.12);
    final barrierColor = widget.bottomAccessoryBarrierColor ?? defaultBarrier;
    final dismissLabel = MaterialLocalizations.of(context).modalBarrierDismissLabel;

    final barrier = IgnorePointer(
      ignoring: !isExpanded,
      child: AnimatedOpacity(
        opacity: isExpanded ? 1.0 : 0.0,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: Semantics(
          button: isExpanded,
          label: isExpanded ? dismissLabel : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isExpanded ? widget.onDismissBottomAccessory : null,
            child: ColoredBox(color: barrierColor),
          ),
        ),
      ),
    );

    final accessoryWidget = IgnorePointer(
      ignoring: isAccessoryHiddenByScroll,
      child: AnimatedSlide(
        offset:
            isAccessoryHiddenByScroll ? const Offset(0, 0.55) : Offset.zero,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: isAccessoryHiddenByScroll ? 0.0 : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: KeyedSubtree(
            key: _accessoryKey,
            child: widget.bottomAccessory!,
          ),
        ),
      ),
    );

    final Widget? trayChild = widget.bottomAccessoryTray == null
        ? null
        : AnimatedBuilder(
            animation: _trayAnimController,
            builder: (context, child) {
              if (!isExpanded && _trayAnimController.isDismissed) {
                return const SizedBox.shrink();
              }
              return IgnorePointer(
                ignoring: !isExpanded,
                child: FadeTransition(
                  opacity: _trayOpacity,
                  child: SlideTransition(
                    position: _traySlide,
                    child: child,
                  ),
                ),
              );
            },
            child: KeyedSubtree(
              key: _trayKey,
              child: widget.bottomAccessoryTray!,
            ),
          );

    final layout = CustomMultiChildLayout(
      delegate: _MorphAccessoryLayoutDelegate(
        horizontalMargin: horizontalMargin,
        maxWidth: maxWidth,
        dockBaseBottom: dockBaseBottom,
        viewInsetsBottom: viewInsetsBottom,
        topSafePadding: topSafePadding,
        bottomAccessoryGap: widget.bottomAccessoryGap,
        navBarTopPadding: navTheme.topPadding,
        navBarBottomMargin: navTheme.bottomMargin,
        useRail: useRail,
        isNavBarHidden: isNavBarHidden,
        isAccessoryHiddenByScroll: isAccessoryHiddenByScroll,
      ),
      children: <Widget>[
        LayoutId(
          id: _MorphAccessorySlot.scaffold,
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              if (constraints is _MorphAccessoryBodyConstraints) {
                _extraBottomInset = constraints.extraBottomInset;
                _accessoryChromeInset = constraints.accessoryChromeInset;
                return scaffoldBuilder(
                  ctx,
                  constraints.extraBottomInset,
                  constraints.accessoryChromeInset,
                );
              }
              return scaffoldBuilder(ctx, _extraBottomInset, _accessoryChromeInset);
            },
          ),
        ),
        LayoutId(
          id: _MorphAccessorySlot.barrier,
          child: barrier,
        ),
        LayoutId(
          id: _MorphAccessorySlot.accessory,
          child: MorphGlassPositionScope(
            positionToken: dockBaseBottom,
            child: accessoryWidget,
          ),
        ),
        if (trayChild != null)
          LayoutId(
            id: _MorphAccessorySlot.tray,
            child: trayChild,
          ),
      ],
    );

    return isCupertino
        ? BackdropGroup(backdropKey: _dockBackdropKey, child: layout)
        : layout;
  }

  Widget _buildRailLeadingAction(BuildContext context, MorphNavAction action) {
    final cs = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isPrimary = action.prominence == MorphNavActionProminence.primary;
    final interactive = action.isInteractive;
    final fg = isPrimary ? cs.onPrimaryContainer : cs.onSecondaryContainer;
    final bg = isPrimary ? cs.primaryContainer : cs.secondaryContainer;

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
        child: MorphActionOrb.buildAnimatedGlyph(
          icon: action.icon,
          iconColor: fg,
          enabled: action.enabled,
          loading: action.loading,
          disableAnimations: disableAnimations,
          customChild: action.child,
          iconSize: 24,
          loadingIndicatorSize: 18,
          loadingStrokeWidth: 2,
          loadingKey: 'morph_rail_action_loading',
          customKey: 'morph_rail_action_custom',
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
    final hasAccessory = widget.bottomAccessory != null;
    final isExpanded = hasAccessory && widget.isBottomAccessoryExpanded;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final mq = MediaQuery.of(context);
    final viewInsetsBottom = mq.viewInsets.bottom;
    final viewPaddingBottom = mq.viewPadding.bottom;

    if (useRail) {
      final railScaffold = Scaffold(
        appBar: widget.appBar,
        backgroundColor: widget.backgroundColor,
        extendBodyBehindAppBar: widget.extendBodyBehindAppBar,
        resizeToAvoidBottomInset: hasAccessory ? false : null,
        body: SafeArea(
          top: widget.appBar == null && !widget.extendBodyBehindAppBar,
          bottom: !hasAccessory,
          child: Builder(
            builder: (railBodyContext) {
              final railTopPad = widget.extendBodyBehindAppBar
                  ? MediaQuery.paddingOf(railBodyContext).top
                  : 0.0;
              final Widget mainPane;
              if (!hasAccessory) {
                mainPane = _buildScopedBody(
                  isUsingRail: true,
                  isMinimized: false,
                );
              } else {
                mainPane = _buildAccessoryOverlay(
                  context: railBodyContext,
                  navTheme: navTheme,
                  isCupertino: isCupertino,
                  disableAnimations: disableAnimations,
                  isExpanded: isExpanded,
                  isAccessoryHiddenByScroll: false,
                  isNavBarHidden: true,
                  useRail: true,
                  dockBaseBottom: viewPaddingBottom + navTheme.bottomMargin,
                  viewInsetsBottom: viewInsetsBottom,
                  topSafePadding: railTopPad,
                  horizontalMargin: 16.0,
                  maxWidth: widget.bottomAccessoryMaxWidth,
                  scaffoldBuilder: (_, _, _) => _buildScopedBody(
                    isUsingRail: true,
                    isMinimized: false,
                  ),
                );
              }
              return Row(
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.only(top: railTopPad),
                    child: NavigationRail(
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
                  ),
                  const VerticalDivider(thickness: 1, width: 1),
                  Expanded(child: mainPane),
                ],
              );
            },
          ),
        ),
      );
      if (!hasAccessory) {
        return railScaffold;
      }
      return _wrapDismissHandlers(
        active: isExpanded,
        child: railScaffold,
      );
    }

    final effectiveScrollBehavior =
        widget.scrollBehavior ?? navTheme.scrollBehavior;
    final isMinimized =
        effectiveScrollBehavior != MorphNavScrollBehavior.none &&
            _scrollTracker.isCollapsed;
    final isNavBarHidden =
        effectiveScrollBehavior == MorphNavScrollBehavior.hide && isMinimized;

    Widget buildNarrowScaffold() {
      final scopedBody = _buildScopedBody(
        isUsingRail: false,
        isMinimized: isMinimized,
        isBottomChromeHidden: isNavBarHidden,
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
        extendBodyBehindAppBar: widget.extendBodyBehindAppBar,
        resizeToAvoidBottomInset: hasAccessory ? false : null,
        extendBody: true,
        body: body,
        bottomNavigationBar: bottomBar,
      );
    }

    if (!hasAccessory) {
      return buildNarrowScaffold();
    }

    final isAccessoryHiddenByScroll = !isExpanded &&
        viewInsetsBottom <= 0 &&
        widget.hideAccessoryOnScroll &&
        isMinimized;
    final activeBarHeight =
        effectiveScrollBehavior == MorphNavScrollBehavior.compact && isMinimized
            ? navTheme.compactBarHeight
            : navTheme.barHeight;
    final activeActionSize =
        effectiveScrollBehavior == MorphNavScrollBehavior.compact && isMinimized
            ? navTheme.compactActionButtonSize
            : navTheme.actionButtonSize;
    final double targetDockBaseBottom;
    if (isNavBarHidden) {
      targetDockBaseBottom = viewPaddingBottom + navTheme.bottomMargin;
    } else {
      final dockRowHeight = widget.action != null
          ? math.max(activeBarHeight, activeActionSize)
          : activeBarHeight;
      targetDockBaseBottom = viewPaddingBottom +
          navTheme.bottomMargin +
          dockRowHeight +
          widget.bottomAccessoryGap;
    }
    final topSafePadding = widget.appBar != null
        ? mq.viewPadding.top + widget.appBar!.preferredSize.height
        : mq.viewPadding.top;

    return _wrapDismissHandlers(
      active: isExpanded,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: targetDockBaseBottom),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (overlayContext, dockBaseBottom, _) {
          return _buildAccessoryOverlay(
            context: overlayContext,
            navTheme: navTheme,
            isCupertino: isCupertino,
            disableAnimations: disableAnimations,
            isExpanded: isExpanded,
            isAccessoryHiddenByScroll: isAccessoryHiddenByScroll,
            isNavBarHidden: isNavBarHidden,
            useRail: false,
            dockBaseBottom: dockBaseBottom,
            viewInsetsBottom: viewInsetsBottom,
            topSafePadding: topSafePadding,
            horizontalMargin: navTheme.horizontalMargin,
            maxWidth: null,
            scaffoldBuilder: (_, _, _) => buildNarrowScaffold(),
          );
        },
      ),
    );
  }
}
