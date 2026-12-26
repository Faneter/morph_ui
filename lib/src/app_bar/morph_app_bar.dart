import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_theme.dart';

/// Dual-style (Material 3 + Cupertino) adaptive top app bar.
///
/// - In [MorphUiStyle.material]: defaults to left-aligned title, zero
///   `BackdropFilter`, and transitions smoothly from [backgroundColor] (or
///   `colorScheme.surface`) to [scrolledUnderBackgroundColor] (or
///   `colorScheme.surfaceContainer`) when vertical content scrolls underneath.
/// - In [MorphUiStyle.cupertino]: defaults to centered title, transparent at
///   rest, transitioning to a frosted translucent glass backing (and optional
///   bottom hairline) when vertical content scrolls underneath and
///   [scrolledUnderGlass] is `true`. Optionally wraps [actions] inside a
///   floating pill [MorphGlassSurface] when [floatingActions] is `true`.
class MorphAppBar extends StatefulWidget implements PreferredSizeWidget {
  const MorphAppBar({
    super.key,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.title,
    this.actions,
    this.bottom,
    this.centerTitle,
    this.titleSpacing,
    this.toolbarHeight,
    this.leadingWidth,
    this.backgroundColor,
    this.scrolledUnderBackgroundColor,
    this.foregroundColor,
    this.scrolledUnderGlass = true,
    this.floatingActions = false,
    this.primary = true,
    this.forceScrolledUnder,
    this.scrolledUnderResetKey,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    this.systemOverlayStyle,
    this.showBottomHairline,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
  });

  /// Widget displayed before [title]. When `null` and
  /// [automaticallyImplyLeading] is `true`, infers a drawer, close, or back
  /// button from the enclosing [Scaffold] and [ModalRoute].
  final Widget? leading;

  /// Whether to automatically insert a contextual leading button when
  /// [leading] is `null`.
  final bool automaticallyImplyLeading;

  /// Primary widget displayed in the app bar middle slot.
  final Widget? title;

  /// Action widgets displayed after [title].
  final List<Widget>? actions;

  /// Optional widget displayed below the toolbar (e.g. a tab or filter bar).
  final PreferredSizeWidget? bottom;

  /// Whether [title] is centered. Defaults to `true` in Cupertino style and
  /// `false` in Material 3 style.
  final bool? centerTitle;

  /// Horizontal spacing around [title] passed to [NavigationToolbar].
  final double? titleSpacing;

  /// Height of the toolbar row (excluding [bottom] and status-bar padding).
  /// Defaults to [kToolbarHeight].
  final double? toolbarHeight;

  /// Width allocated for the [leading] slot. Defaults to [kToolbarHeight].
  final double? leadingWidth;

  /// Background fill when content has not scrolled under the bar.
  final Color? backgroundColor;

  /// Background fill (or translucent glass tint in Cupertino) when content has
  /// scrolled under the bar.
  final Color? scrolledUnderBackgroundColor;

  /// Foreground color applied to icons and title text inside the bar.
  final Color? foregroundColor;

  /// Enables frosted backdrop blur when scrolled under in Cupertino mode.
  /// Has no blur effect in Material 3 mode.
  ///
  /// Pair with `Scaffold(extendBodyBehindAppBar: true)` or
  /// `AdaptiveMorphNavScaffold(extendBodyBehindAppBar: true)` so scrolling
  /// content passes beneath the bar for genuine translucency; set to `false`
  /// when content starts strictly below the bar to avoid no-op GPU blur passes.
  final bool scrolledUnderGlass;

  /// When `true` in Cupertino mode, wraps [actions] inside a floating pill
  /// [MorphGlassSurface]. Ignored for blur in Material 3 mode.
  final bool floatingActions;

  /// Whether top status-bar safe-area padding is applied above the toolbar.
  final bool primary;

  /// Optional explicit override for the scrolled-under state. When `null`,
  /// tracks vertical scroll notifications via [ScrollNotificationObserver].
  final bool? forceScrolledUnder;

  /// When this value changes (for example, when switching tabs or segments) and
  /// [forceScrolledUnder] is `null`, clears the cached scrolled-under state so
  /// newly shown content at offset `0` does not inherit stale scrolled styling.
  final Object? scrolledUnderResetKey;

  /// Filters which [ScrollNotification] events drive the scrolled-under state.
  ///
  /// For vertical scrollables nested inside a horizontal `PageView`
  /// (`depth == 1`), pass `notificationPredicate: (n) => n.metrics.axis == Axis.vertical`.
  final ScrollNotificationPredicate notificationPredicate;

  /// Optional status-bar / system UI overlay styling.
  final SystemUiOverlayStyle? systemOverlayStyle;

  /// Explicit toggle for the bottom hairline divider. Defaults to `true` when
  /// scrolled under in Cupertino mode and `false` otherwise.
  final bool? showBottomHairline;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to floating Cupertino surfaces.
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma override for scrolled-under glass and floating
  /// Cupertino actions.
  final double? blurSigma;

  /// Optional superellipse corner override for floating Cupertino actions.
  final bool? useSuperellipse;

  @override
  Size get preferredSize => Size.fromHeight(
        (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0.0),
      );

  @override
  State<MorphAppBar> createState() => _MorphAppBarState();
}

class _MorphAppBarState extends State<MorphAppBar> {
  ScrollNotificationObserverState? _scrollNotificationObserver;
  bool _scrolledUnder = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scrollNotificationObserver?.removeListener(_handleScrollNotification);
    _scrollNotificationObserver = ScrollNotificationObserver.maybeOf(context);
    _scrollNotificationObserver?.addListener(_handleScrollNotification);
  }

  @override
  void didUpdateWidget(covariant MorphAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notificationPredicate != oldWidget.notificationPredicate &&
        widget.forceScrolledUnder == null) {
      _scrollNotificationObserver?.removeListener(_handleScrollNotification);
      _scrollNotificationObserver?.addListener(_handleScrollNotification);
    }
    if (widget.scrolledUnderResetKey != oldWidget.scrolledUnderResetKey &&
        widget.forceScrolledUnder == null &&
        _scrolledUnder) {
      _scrolledUnder = false;
    }
  }

  @override
  void dispose() {
    _scrollNotificationObserver?.removeListener(_handleScrollNotification);
    _scrollNotificationObserver = null;
    super.dispose();
  }

  void _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return;
    if (!widget.notificationPredicate(notification)) return;

    final nextScrolledUnder = notification.metrics.extentBefore > 0.0;
    if (nextScrolledUnder != _scrolledUnder && mounted) {
      setState(() => _scrolledUnder = nextScrolledUnder);
    }
  }

  Widget? _resolveLeading(
    BuildContext context, {
    required bool isCupertino,
    required bool isRtl,
  }) {
    if (widget.leading != null) return widget.leading;
    if (!widget.automaticallyImplyLeading) return null;

    final scaffold = Scaffold.maybeOf(context);
    if (scaffold?.hasDrawer == true) {
      return const DrawerButton();
    }

    final parentRoute = ModalRoute.of(context);
    if (parentRoute?.impliesAppBarDismissal == true) {
      if (parentRoute is PageRoute<dynamic> && parentRoute.fullscreenDialog) {
        return const CloseButton();
      }
      if (isCupertino) {
        return IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(
            isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
            size: 28,
          ),
          onPressed: () => Navigator.maybePop(context),
        );
      }
      return const BackButton();
    }

    return null;
  }

  Widget? _resolveTrailing(
    BuildContext context, {
    required bool isCupertino,
    required MorphThemeData morphTheme,
    required ColorScheme cs,
    required bool isDark,
  }) {
    final actions = widget.actions;
    if (actions == null || actions.isEmpty) return null;

    final actionsRow = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: actions,
    );

    if (!widget.floatingActions || !isCupertino) {
      return actionsRow;
    }

    final gradientColors = isDark
        ? <Color>[
            cs.surfaceContainerHigh.withValues(alpha: 0.72),
            cs.surfaceContainerHigh.withValues(alpha: 0.56),
          ]
        : <Color>[
            Colors.white.withValues(alpha: 0.74),
            Colors.white.withValues(alpha: 0.58),
          ];
    final borderColor =
        Colors.white.withValues(alpha: isDark ? 0.22 : 0.76);
    final shadows = <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: MorphGlassSurface(
        style: widget.style,
        glassEffect: widget.glassEffect,
        useSuperellipse: widget.useSuperellipse,
        blurSigma: widget.blurSigma,
        borderRadius: BorderRadius.circular(morphTheme.pillRadius),
        cupertinoGradientColors: gradientColors,
        cupertinoBorderColor: borderColor,
        cupertinoShadows: shadows,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: actionsRow,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveScrolledUnder = widget.forceScrolledUnder ?? _scrolledUnder;
    final effectiveCenterTitle = widget.centerTitle ?? isCupertino;
    final effectiveToolbarHeight = widget.toolbarHeight ?? kToolbarHeight;
    final effectiveFg = widget.foregroundColor ?? cs.onSurface;
    final transitionDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 180);

    final useCupertinoBlur =
        isCupertino && widget.scrolledUnderGlass && effectiveScrolledUnder;

    final Color effectiveBg;
    if (isCupertino) {
      if (useCupertinoBlur) {
        effectiveBg = widget.scrolledUnderBackgroundColor ??
            cs.surface.withValues(alpha: isDark ? 0.78 : 0.84);
      } else if (effectiveScrolledUnder) {
        effectiveBg = widget.scrolledUnderBackgroundColor ?? cs.surface;
      } else {
        effectiveBg = widget.backgroundColor ?? Colors.transparent;
      }
    } else {
      effectiveBg = effectiveScrolledUnder
          ? (widget.scrolledUnderBackgroundColor ?? cs.surfaceContainer)
          : (widget.backgroundColor ?? cs.surface);
    }

    final showHairline = widget.showBottomHairline ??
        (isCupertino && effectiveScrolledUnder);
    final hairlineColor =
        cs.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.55);
    final border = showHairline
        ? Border(
            bottom: BorderSide(
              color: hairlineColor,
              width: morphTheme.hairlineWidth,
            ),
          )
        : null;

    final resolvedLeading = _resolveLeading(
      context,
      isCupertino: isCupertino,
      isRtl: isRtl,
    );
    final leadingSlot = resolvedLeading == null
        ? null
        : ConstrainedBox(
            constraints: BoxConstraints.tightFor(
              width: widget.leadingWidth ?? kToolbarHeight,
            ),
            child: resolvedLeading,
          );

    final trailingSlot = _resolveTrailing(
      context,
      isCupertino: isCupertino,
      morphTheme: morphTheme,
      cs: cs,
      isDark: isDark,
    );

    final titleStyle = (theme.textTheme.titleLarge ??
            const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))
        .copyWith(
      color: effectiveFg,
      fontSize: isCupertino ? 17.0 : null,
      fontWeight: isCupertino ? FontWeight.w600 : null,
    );

    final toolbar = SizedBox(
      height: effectiveToolbarHeight,
      child: NavigationToolbar(
        leading: leadingSlot,
        middle: widget.title,
        trailing: trailingSlot,
        centerMiddle: effectiveCenterTitle,
        middleSpacing: widget.titleSpacing ?? NavigationToolbar.kMiddleSpacing,
      ),
    );

    final contentColumn = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        toolbar,
        if (widget.bottom != null)
          SizedBox(
            height: widget.bottom!.preferredSize.height,
            child: widget.bottom,
          ),
      ],
    );

    final innerContent = SafeArea(
      top: widget.primary,
      bottom: false,
      child: IconTheme.merge(
        data: IconThemeData(color: effectiveFg),
        child: DefaultTextStyle.merge(
          style: titleStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          child: Material(
            type: MaterialType.transparency,
            child: contentColumn,
          ),
        ),
      ),
    );

    final animatedSurface = AnimatedContainer(
      duration: transitionDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(color: effectiveBg),
      foregroundDecoration: border == null
          ? null
          : BoxDecoration(border: border),
      child: innerContent,
    );

    final Widget bar;
    if (useCupertinoBlur) {
      final sigma = widget.blurSigma ?? morphTheme.blurSigma;
      final filter = ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.clamp,
      );
      final hasBackdropGroup = BackdropGroup.of(context) != null;
      bar = ClipRect(
        child: hasBackdropGroup
            ? BackdropFilter.grouped(filter: filter, child: animatedSurface)
            : BackdropFilter(filter: filter, child: animatedSurface),
      );
    } else {
      bar = animatedSurface;
    }

    final overlayStyle = widget.systemOverlayStyle ??
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);

    return Semantics(
      explicitChildNodes: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: bar,
      ),
    );
  }
}
