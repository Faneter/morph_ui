import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../controls/morph_action_button.dart';
import '../controls/morph_pill.dart';
import '../foundation/morph_action_orb.dart';
import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_liquid_glass_shader.dart';
import '../foundation/morph_theme.dart';
import 'morph_app_bar_chrome.dart';

/// Controls how raw action widgets in [MorphAppBar.actions] are wrapped into
/// floating liquid-glass islands in [MorphAppBarVariant.floating] mode.
enum MorphAppBarActionsGrouping {
  /// Merges consecutive plain action buttons into a single shared glass
  /// capsule (or a circular orb when alone) while leaving already-surfaced
  /// widgets (such as [MorphPill], [MorphAppBarButton], or [MorphGlassSurface])
  /// unwrapped as independent islands.
  auto,

  /// Merges all plain actions into one shared glass capsule.
  merged,

  /// Wraps each plain action in its own individual glass island.
  separate,

  /// Disables automatic glass wrapping for [actions] and custom [leading].
  none,
}

bool _isSelfSurfacedChrome(Widget widget) {
  return widget is MorphAppBarChromeItem ||
      widget is MorphGlassSurface ||
      widget is MorphActionOrb ||
      widget is MorphActionButton ||
      widget is MorphPill ||
      widget is MorphStatusPill;
}

Widget _unwrapNonVisualWrappers(Widget widget) {
  var current = widget;
  while (true) {
    if (current is KeyedSubtree) {
      current = current.child;
    } else if (current is Tooltip && current.child != null) {
      current = current.child!;
    } else if (current is Semantics && current.child != null) {
      current = current.child!;
    } else if (current is ExcludeSemantics && current.child != null) {
      current = current.child!;
    } else if (current is Padding && current.child != null) {
      current = current.child!;
    } else {
      return current;
    }
  }
}

bool _isPlainIconAction(Widget widget) {
  final inner = _unwrapNonVisualWrappers(widget);
  return inner is IconButton ||
      inner is BackButton ||
      inner is CloseButton ||
      inner is DrawerButton ||
      inner is EndDrawerButton;
}

IconButtonThemeData _compactOrbIconTheme(double size) {
  return IconButtonThemeData(
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: Size.square(size),
      fixedSize: Size.square(size),
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

/// Dual-style (Material 3 + Cupertino) adaptive top app bar.
///
/// - In [MorphUiStyle.material]: defaults to left-aligned title, zero
///   `BackdropFilter`, and transitions smoothly from [backgroundColor] (or
///   `colorScheme.surface`) to [scrolledUnderBackgroundColor] (or
///   `colorScheme.surfaceContainer`) when vertical content scrolls underneath.
/// - In [MorphUiStyle.cupertino]:
///   - [MorphAppBarVariant.floating] (default via [MorphThemeData.appBarVariant]):
///     renders a transparent top bar with 44dp floating liquid-glass islands
///     ([MorphAppBarButton], [MorphAppBarGroup], [MorphAppBarIsland], and
///     auto-wrapped plain actions) plus an optional scroll-driven top fade
///     scrim ([showTopScrim]).
///   - [MorphAppBarVariant.classic]: renders the full-width frosted translucent
///     bar with optional bottom hairline when scrolled under and optional
///     [floatingActions] pill wrapping.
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
    this.variant,
    this.actionsGrouping = MorphAppBarActionsGrouping.auto,
    this.showTopScrim,
    this.islandSize = kMorphAppBarIslandSize,
    this.islandGap = kMorphAppBarIslandGap,
    this.floatingPadding,
    this.primary = true,
    this.forceScrolledUnder,
    this.scrolledUnderResetKey,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    this.systemOverlayStyle,
    this.showBottomHairline,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.shaderRefraction,
    this.shaderBevelWidth,
    this.shaderBlurRadius,
    this.shaderDispersion,
    this.shaderRimIntensity,
    this.shaderSaturation,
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

  /// When `true` in Cupertino [MorphAppBarVariant.classic] mode, wraps
  /// [actions] inside a floating pill [MorphGlassSurface]. Ignored in
  /// Material 3 mode and superseded by floating islands in
  /// [MorphAppBarVariant.floating].
  final bool floatingActions;

  /// Optional layout variant override for Cupertino mode, taking precedence
  /// over [MorphThemeData.appBarVariant].
  final MorphAppBarVariant? variant;

  /// Controls how raw widgets in [actions] are wrapped into floating glass
  /// islands when [MorphAppBarVariant.floating] is active in Cupertino mode.
  final MorphAppBarActionsGrouping actionsGrouping;

  /// Whether a subtle vertical gradient scrim fades in behind the floating bar
  /// when vertical content scrolls underneath. Defaults to `true` in Cupertino
  /// [MorphAppBarVariant.floating] mode.
  final bool? showTopScrim;

  /// Outer height/diameter of floating glass islands in Cupertino floating mode.
  /// Defaults to [kMorphAppBarIslandSize] (`44.0`).
  final double islandSize;

  /// Horizontal spacing between adjacent floating glass islands. Defaults to
  /// [kMorphAppBarIslandGap] (`8.0`).
  final double islandGap;

  /// Outer horizontal padding applied to the toolbar row in Cupertino floating
  /// mode. Defaults to `EdgeInsetsDirectional.symmetric(horizontal: 16)`.
  final EdgeInsetsGeometry? floatingPadding;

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

  /// Optional shader refraction override for 44dp floating islands.
  final double? shaderRefraction;

  /// Optional shader bevel width override for 44dp floating islands.
  final double? shaderBevelWidth;

  /// Optional shader blur radius override for 44dp floating islands.
  final double? shaderBlurRadius;

  /// Optional shader chromatic dispersion override for 44dp floating islands.
  final double? shaderDispersion;

  /// Optional shader Fresnel rim intensity override for 44dp floating islands.
  final double? shaderRimIntensity;

  /// Optional shader saturation override for 44dp floating islands.
  final double? shaderSaturation;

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
  final BackdropKey _backdropKey = BackdropKey();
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
    required bool isFloatingCupertino,
    required bool isRtl,
  }) {
    final customLeading = widget.leading;
    if (customLeading != null) {
      if (!isFloatingCupertino ||
          widget.actionsGrouping == MorphAppBarActionsGrouping.none ||
          _isSelfSurfacedChrome(customLeading)) {
        return customLeading;
      }
      final isIcon = _isPlainIconAction(customLeading);
      return MorphAppBarIsland(
        isCircle: isIcon,
        height: widget.islandSize,
        padding: isIcon
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 10),
        child: isIcon
            ? IconButtonTheme(
                data: _compactOrbIconTheme(widget.islandSize),
                child: customLeading,
              )
            : customLeading,
      );
    }

    if (!widget.automaticallyImplyLeading) return null;

    final scaffold = Scaffold.maybeOf(context);
    if (scaffold?.hasDrawer == true) {
      if (isFloatingCupertino) {
        return MorphAppBarButton.icon(
          icon: Icons.menu_rounded,
          tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
          onPressed: () => Scaffold.of(context).openDrawer(),
        );
      }
      return const DrawerButton();
    }

    final parentRoute = ModalRoute.of(context);
    if (parentRoute?.impliesAppBarDismissal == true) {
      if (parentRoute is PageRoute<dynamic> && parentRoute.fullscreenDialog) {
        if (isFloatingCupertino) {
          return MorphAppBarButton.icon(
            icon: Icons.close_rounded,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.maybePop(context),
          );
        }
        return const CloseButton();
      }
      if (isCupertino) {
        final backIcon =
            isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded;
        if (isFloatingCupertino) {
          return MorphAppBarButton.icon(
            icon: backIcon,
            iconSize: 26,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.maybePop(context),
          );
        }
        return IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(backIcon, size: 28),
          onPressed: () => Navigator.maybePop(context),
        );
      }
      return const BackButton();
    }

    return null;
  }

  Widget _wrapSinglePlainAction(Widget item) {
    final isIcon = _isPlainIconAction(item);
    return MorphAppBarIsland(
      isCircle: isIcon,
      height: widget.islandSize,
      padding: isIcon
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 10),
      child: isIcon
          ? IconButtonTheme(
              data: _compactOrbIconTheme(widget.islandSize),
              child: item,
            )
          : item,
    );
  }

  Widget? _resolveFloatingTrailing(List<Widget>? actions) {
    if (actions == null || actions.isEmpty) return null;

    final islands = <Widget>[];
    switch (widget.actionsGrouping) {
      case MorphAppBarActionsGrouping.none:
        islands.addAll(actions);
      case MorphAppBarActionsGrouping.separate:
        for (final item in actions) {
          islands.add(
            _isSelfSurfacedChrome(item) ? item : _wrapSinglePlainAction(item),
          );
        }
      case MorphAppBarActionsGrouping.merged:
        final plainItems = <Widget>[
          for (final item in actions)
            if (!_isSelfSurfacedChrome(item)) item,
        ];
        var placedGroup = false;
        for (final item in actions) {
          if (_isSelfSurfacedChrome(item)) {
            islands.add(item);
          } else if (!placedGroup) {
            placedGroup = true;
            islands.add(
              plainItems.length == 1
                  ? _wrapSinglePlainAction(plainItems.first)
                  : MorphAppBarGroup(
                      height: widget.islandSize,
                      children: plainItems,
                    ),
            );
          }
        }
      case MorphAppBarActionsGrouping.auto:
        final run = <Widget>[];
        void flushRun() {
          if (run.isEmpty) return;
          if (run.length == 1) {
            islands.add(_wrapSinglePlainAction(run.first));
          } else {
            islands.add(
              MorphAppBarGroup(
                height: widget.islandSize,
                children: List<Widget>.of(run),
              ),
            );
          }
          run.clear();
        }

        for (final item in actions) {
          if (_isSelfSurfacedChrome(item)) {
            flushRun();
            islands.add(item);
          } else {
            run.add(item);
          }
        }
        flushRun();
    }

    if (islands.isEmpty) return null;
    if (islands.length == 1) return islands.first;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        for (var i = 0; i < islands.length; i++) ...<Widget>[
          islands[i],
          if (i < islands.length - 1) SizedBox(width: widget.islandGap),
        ],
      ],
    );
  }

  Widget? _resolveTrailing(
    BuildContext context, {
    required bool isCupertino,
    required bool isFloatingCupertino,
    required MorphThemeData morphTheme,
    required ColorScheme cs,
    required bool isDark,
  }) {
    final actions = widget.actions;
    if (actions == null || actions.isEmpty) return null;
    if (isFloatingCupertino) {
      return _resolveFloatingTrailing(actions);
    }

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
    final effectiveVariant = widget.variant ?? morphTheme.appBarVariant;
    final isFloatingCupertino =
        isCupertino && effectiveVariant == MorphAppBarVariant.floating;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveScrolledUnder = widget.forceScrolledUnder ?? _scrolledUnder;
    final effectiveCenterTitle = widget.centerTitle ?? isCupertino;
    final effectiveToolbarHeight = widget.toolbarHeight ?? kToolbarHeight;
    final effectiveFg = widget.foregroundColor ?? cs.onSurface;
    final transitionDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 180);

    final effectiveGlassEffect = widget.glassEffect ?? morphTheme.glassEffect;
    final calibratedRefraction = widget.shaderRefraction ??
        math.min(morphTheme.shaderRefraction, kMorphAppBarShaderRefraction);
    final calibratedBevelWidth = widget.shaderBevelWidth ??
        math.min(morphTheme.shaderBevelWidth, kMorphAppBarShaderBevelWidth);
    final calibratedBlurRadius = widget.shaderBlurRadius ??
        math.min(morphTheme.shaderBlurRadius, kMorphAppBarShaderBlurRadius);
    final calibratedDispersion = widget.shaderDispersion ??
        math.min(morphTheme.shaderDispersion, kMorphAppBarShaderDispersion);
    final calibratedRimIntensity = widget.shaderRimIntensity ??
        math.min(morphTheme.shaderRimIntensity, kMorphAppBarShaderRimIntensity);
    final calibratedSaturation = widget.shaderSaturation ??
        math.min(morphTheme.shaderSaturation, kMorphAppBarShaderSaturation);

    final useCupertinoBlur = !isFloatingCupertino &&
        isCupertino &&
        widget.scrolledUnderGlass &&
        effectiveScrolledUnder;

    final Color effectiveBg;
    if (isFloatingCupertino) {
      effectiveBg = widget.backgroundColor ?? Colors.transparent;
    } else if (isCupertino) {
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
        (!isFloatingCupertino && isCupertino && effectiveScrolledUnder);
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
      isFloatingCupertino: isFloatingCupertino,
      isRtl: isRtl,
    );
    final Widget? leadingSlot;
    if (resolvedLeading == null) {
      leadingSlot = null;
    } else if (widget.leadingWidth != null) {
      leadingSlot = ConstrainedBox(
        constraints: BoxConstraints.tightFor(width: widget.leadingWidth!),
        child: (isFloatingCupertino || _isSelfSurfacedChrome(resolvedLeading))
            ? Center(child: resolvedLeading)
            : resolvedLeading,
      );
    } else if (isFloatingCupertino) {
      leadingSlot = Center(
        widthFactor: 1.0,
        child: resolvedLeading,
      );
    } else {
      leadingSlot = ConstrainedBox(
        constraints: const BoxConstraints.tightFor(width: kToolbarHeight),
        child: _isSelfSurfacedChrome(resolvedLeading)
            ? Center(child: resolvedLeading)
            : resolvedLeading,
      );
    }

    final trailingSlot = _resolveTrailing(
      context,
      isCupertino: isCupertino,
      isFloatingCupertino: isFloatingCupertino,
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

    final toolbarRow = SizedBox(
      height: effectiveToolbarHeight,
      child: NavigationToolbar(
        leading: leadingSlot,
        middle: widget.title,
        trailing: trailingSlot,
        centerMiddle: effectiveCenterTitle,
        middleSpacing: widget.titleSpacing ??
            (isFloatingCupertino
                ? widget.islandGap
                : NavigationToolbar.kMiddleSpacing),
      ),
    );

    final Widget toolbar = isFloatingCupertino
        ? Padding(
            padding: widget.floatingPadding ??
                const EdgeInsetsDirectional.symmetric(
                  horizontal: kMorphAppBarEdgePadding,
                ),
            child: toolbarRow,
          )
        : toolbarRow;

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

    final scopedContent = MorphAppBarChromeScope(
      isFloatingCupertino: isFloatingCupertino,
      islandSize: widget.islandSize,
      style: widget.style,
      glassEffect: widget.glassEffect,
      blurSigma: widget.blurSigma,
      useSuperellipse: widget.useSuperellipse,
      shaderRefraction: calibratedRefraction,
      shaderBevelWidth: calibratedBevelWidth,
      shaderBlurRadius: calibratedBlurRadius,
      shaderDispersion: calibratedDispersion,
      shaderRimIntensity: calibratedRimIntensity,
      shaderSaturation: calibratedSaturation,
      foregroundColor: effectiveFg,
      child: contentColumn,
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
            child: scopedContent,
          ),
        ),
      ),
    );

    final Widget bar;
    if (isFloatingCupertino) {
      final useStandaloneShader = effectiveGlassEffect == MorphGlassEffect.shader &&
          MorphLiquidGlassShader.isSupported &&
          MorphLiquidGlassShader.isLoaded;
      final groupedContent = useStandaloneShader
          ? innerContent
          : BackdropGroup(
              backdropKey: _backdropKey,
              child: innerContent,
            );
      final effectiveShowTopScrim = widget.showTopScrim ?? true;
      final scrimBase = widget.scrolledUnderBackgroundColor ?? cs.surface;
      final layered = Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          if (effectiveShowTopScrim)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: transitionDuration,
                  curve: Curves.easeOutCubic,
                  opacity: effectiveScrolledUnder ? 1.0 : 0.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          scrimBase.withValues(alpha: isDark ? 0.78 : 0.84),
                          scrimBase.withValues(alpha: isDark ? 0.54 : 0.58),
                          scrimBase.withValues(alpha: 0.0),
                        ],
                        stops: const <double>[0.0, 0.64, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          groupedContent,
        ],
      );
      final bgBox = DecoratedBox(
        decoration: BoxDecoration(color: effectiveBg),
        child: layered,
      );
      bar = border == null
          ? bgBox
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: border),
              child: bgBox,
            );
    } else {
      final animatedSurface = AnimatedContainer(
        duration: transitionDuration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(color: effectiveBg),
        foregroundDecoration: border == null
            ? null
            : BoxDecoration(border: border),
        child: innerContent,
      );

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
