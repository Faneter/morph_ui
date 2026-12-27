import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'dart:ui' as ui show FragmentShader;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_action_orb.dart';
import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_liquid_glass_shader.dart';
import '../foundation/morph_sliding_gesture_layer.dart';
import '../foundation/morph_sliding_pill_controller.dart';
import '../foundation/morph_surface_geometry.dart';
import '../foundation/morph_theme.dart';
import 'morph_nav_models.dart';
import 'morph_nav_theme.dart';

/// Dual-island floating bottom navigation bar combining a pill tab dock on the
/// left (or full width when [action] is `null`) with an optional circular
/// action orb on the right.
///
/// Adapts between:
/// - [MorphUiStyle.cupertino]: frosted glass using a shared [BackdropGroup],
///   hairline highlight borders, and scale press feedback.
/// - [MorphUiStyle.material]: tonal elevation with anti-aliased `StadiumBorder`
///   clipping and native ink ripples (zero offscreen blur).
class MorphFloatingNavBar extends StatefulWidget {
  const MorphFloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.onDestinationReselected,
    this.action,
    this.style,
    this.enableHaptics,
    this.showBottomScrim = true,
    this.compact = false,
  }) : assert(
          destinations.length > 0,
          'MorphFloatingNavBar requires at least one destination.',
        );

  /// Top-level navigation destinations displayed inside the pill dock.
  final List<MorphNavDestination> destinations;

  /// Index of the currently active destination.
  final int selectedIndex;

  /// Invoked when the user selects a different destination via tap or drag.
  final ValueChanged<int> onDestinationSelected;

  /// Invoked when the user taps the already-selected destination (useful for
  /// scrolling the active tab back to top).
  final ValueChanged<int>? onDestinationReselected;

  /// Optional circular action orb rendered beside the pill dock.
  final MorphNavAction? action;

  /// Optional style override taking precedence over [MorphNavThemeData.style].
  final MorphUiStyle? style;

  /// Optional haptic toggle overriding [MorphNavThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether to paint a subtle pointer-transparent bottom fade gradient behind
  /// the floating islands for legibility as content scrolls underneath.
  final bool showBottomScrim;

  /// Whether to display the dock in its minimized icon-only compact form
  /// (typically driven by [AdaptiveMorphNavScaffold] when scrolling down).
  final bool compact;

  /// Fallback bottom scroll padding for standalone usage outside
  /// [AdaptiveMorphNavScaffold].
  ///
  /// When inside [AdaptiveMorphNavScaffold], prefer
  /// `MorphNavScope.bottomPaddingOf(context)` or
  /// `MorphNavScope.contentPaddingOf(context)` to avoid double padding.
  static double listBottomPadding(
    BuildContext context, {
    double extra = 24.0,
    double? railBreakpoint,
  }) {
    final navTheme = MorphNavThemeData.of(context);
    final breakpoint = railBreakpoint ?? navTheme.railBreakpoint;
    if (MediaQuery.sizeOf(context).width >= breakpoint) {
      return extra;
    }
    return navTheme.totalDockHeight +
        MediaQuery.paddingOf(context).bottom +
        extra;
  }

  @override
  State<MorphFloatingNavBar> createState() => _MorphFloatingNavBarState();
}

class _MorphFloatingNavBarState extends State<MorphFloatingNavBar>
    with TickerProviderStateMixin {
  final BackdropKey _backdropKey = BackdropKey();
  final GlobalKey _dockKey = GlobalKey(debugLabel: 'MorphFloatingNavBarDock');
  late final MorphSlidingPillController _controller;

  // On-demand sibling-layer refractive droplet shader (Route B).
  ui.FragmentShader? _dropletShader;
  Offset _dockGlobalOrigin = Offset.zero;
  Size _dockSize = Size.zero;
  bool _dockMeasureScheduled = false;

  int? _previewIndex;
  bool _listeningToShader = false;
  double _lastInnerWidth = 0.0;

  int get _maxIndex => widget.destinations.length - 1;

  int get _clampedSelectedIndex => widget.selectedIndex.clamp(0, _maxIndex);

  @override
  void initState() {
    super.initState();
    _controller = MorphSlidingPillController(
      vsync: this,
      initialIndex: _clampedSelectedIndex,
      itemCount: widget.destinations.length,
    );
  }

  @override
  void didUpdateWidget(covariant MorphFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateConfig(itemCount: widget.destinations.length);
    final oldTarget = oldWidget.selectedIndex.clamp(
      0,
      oldWidget.destinations.length - 1,
    );
    final newTarget = _clampedSelectedIndex;
    if (!_controller.isDragging &&
        (newTarget != oldTarget ||
            oldWidget.destinations.length != widget.destinations.length)) {
      final disableAnimations =
          mounted && MediaQuery.disableAnimationsOf(context);
      _controller.animateToIndex(
        newTarget,
        disableAnimations: disableAnimations,
      );
    }
  }

  void _syncShaderLifecycle(bool wantsShader) {
    if (wantsShader && MorphLiquidGlassShader.isSupported) {
      if (!_listeningToShader) {
        MorphLiquidGlassShader.listenable.addListener(_onShaderReady);
        _listeningToShader = true;
      }
      if (!MorphLiquidGlassShader.isLoaded &&
          !MorphLiquidGlassShader.hasFailed) {
        MorphLiquidGlassShader.prewarm();
      }
    } else {
      if (_listeningToShader) {
        MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
        _listeningToShader = false;
      }
      _disposeDropletShader();
    }
  }

  void _disposeDropletShader() {
    _dropletShader?.dispose();
    _dropletShader = null;
  }

  void _onShaderReady() {
    if (!mounted) return;
    setState(() {});
  }

  void _scheduleDockMeasure() {
    if (_dockMeasureScheduled) return;
    _dockMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dockMeasureScheduled = false;
      if (!mounted) return;
      final ro = _dockKey.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) return;
      final origin = ro.localToGlobal(Offset.zero);
      final size = ro.size;
      if ((origin.dx - _dockGlobalOrigin.dx).abs() > 0.5 ||
          (origin.dy - _dockGlobalOrigin.dy).abs() > 0.5 ||
          (size.width - _dockSize.width).abs() > 0.5 ||
          (size.height - _dockSize.height).abs() > 0.5) {
        setState(() {
          _dockGlobalOrigin = origin;
          _dockSize = size;
        });
      }
    });
  }

  @override
  void dispose() {
    if (_listeningToShader) {
      MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
      _listeningToShader = false;
    }
    _controller.dispose();
    _disposeDropletShader();
    super.dispose();
  }

  bool _hapticsEnabled(MorphNavThemeData navTheme) {
    return widget.enableHaptics ?? navTheme.enableHaptics;
  }

  void _handlePreviewIndexChanged(int? preview) {
    if (!mounted || _previewIndex == preview) return;
    setState(() => _previewIndex = preview);
  }

  void _handleTabTap(int index, MorphNavThemeData navTheme) {
    if (index == _clampedSelectedIndex) {
      if (_hapticsEnabled(navTheme)) {
        HapticFeedback.selectionClick();
      }
      widget.onDestinationReselected?.call(index);
      return;
    }
    if (_hapticsEnabled(navTheme)) {
      HapticFeedback.selectionClick();
    }
    widget.onDestinationSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final navTheme = MorphNavThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final effectiveStyle = widget.style ?? navTheme.style;
    final isCupertino = effectiveStyle == MorphUiStyle.cupertino;
    final wantsLiquidShader =
        isCupertino && navTheme.glassEffect == MorphGlassEffect.shader;
    _syncShaderLifecycle(wantsLiquidShader);
    _controller.updateConfig(
      itemCount: widget.destinations.length,
      settleSpring: navTheme.indicatorSpring,
    );
    final usingLiquidShader = wantsLiquidShader &&
        MorphLiquidGlassShader.isSupported &&
        MorphLiquidGlassShader.isLoaded;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final bg = theme.scaffoldBackgroundColor;

    final islandsRow = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.compact ? 0.0 : 1.0),
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, expandFactor, _) {
        final currentBarHeight = lerpDouble(
          navTheme.compactBarHeight,
          navTheme.barHeight,
          expandFactor,
        )!;
        final currentActionSize = lerpDouble(
          navTheme.compactActionButtonSize,
          navTheme.actionButtonSize,
          expandFactor,
        )!;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: currentBarHeight,
                child: _buildDock(
                  context,
                  navTheme: navTheme,
                  effectiveStyle: effectiveStyle,
                  cs: cs,
                  isDark: isDark,
                  isCupertino: isCupertino,
                  disableAnimations: disableAnimations,
                  isRtl: isRtl,
                  barHeight: currentBarHeight,
                  expandFactor: expandFactor,
                  usingLiquidShader: usingLiquidShader,
                ),
              ),
            ),
            if (widget.action != null) ...<Widget>[
              SizedBox(width: navTheme.islandGap),
              MorphActionOrb(
                icon: widget.action!.icon,
                tooltip: widget.action!.tooltip,
                onPressed: widget.action!.onPressed,
                semanticLabel: widget.action!.semanticLabel,
                loading: widget.action!.loading,
                enabled: widget.action!.enabled,
                prominence:
                    widget.action!.prominence == MorphNavActionProminence.primary
                        ? MorphActionOrbProminence.primary
                        : MorphActionOrbProminence.tonal,
                size: currentActionSize,
                style: effectiveStyle,
                glassEffect: navTheme.glassEffect,
                useSuperellipse: navTheme.useSuperellipse,
                blurSigma: navTheme.blurSigma,
                shaderRefraction: navTheme.shaderRefraction,
                shaderBevelWidth: navTheme.shaderBevelWidth,
                shaderBlurRadius: navTheme.shaderBlurRadius,
                shaderDispersion: navTheme.shaderDispersion,
                shaderRimIntensity: navTheme.shaderRimIntensity,
                shaderSaturation: navTheme.shaderSaturation,
                enableHaptics: _hapticsEnabled(navTheme),
                child: widget.action!.child,
              ),
            ],
          ],
        );
      },
    );

    final Widget groupedRow = isCupertino && BackdropGroup.of(context) == null
        ? BackdropGroup(backdropKey: _backdropKey, child: islandsRow)
        : islandsRow;

    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: <Widget>[
          if (widget.showBottomScrim)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        bg.withValues(alpha: 0.0),
                        bg.withValues(
                          alpha: isCupertino
                              ? (usingLiquidShader ? 0.10 : 0.18)
                              : 0.70,
                        ),
                        bg.withValues(
                          alpha: isCupertino
                              ? (usingLiquidShader ? 0.24 : 0.36)
                              : 0.90,
                        ),
                      ],
                      stops: const <double>[0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                navTheme.horizontalMargin,
                navTheme.topPadding,
                navTheme.horizontalMargin,
                navTheme.bottomMargin,
              ),
              child: groupedRow,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteADropletPill({
    required MorphSlidingPillGeometry geo,
    required bool isDark,
    required bool isRtl,
    required bool usingLiquidShader,
  }) {
    final l = geo.lift.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(geo.height * 0.5);
    final shadowAlpha =
        isDark ? (0.20 + 0.16 * l) : (0.05 + 0.10 * l);
    final blur = 5.0 + 7.0 * l;
    final offsetY = 1.5 + 3.5 * l;
    final shadows = shadowAlpha <= 0.002
        ? const <BoxShadow>[]
        : <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: shadowAlpha),
              blurRadius: blur * 0.55,
              offset: Offset(0, offsetY),
            ),
          ];

    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? <Color>[
              Colors.white
                  .withValues(alpha: (0.24 - 0.10 * l).clamp(0.06, 0.3)),
              Colors.white.withValues(
                alpha: ((usingLiquidShader ? 0.10 : 0.12) - 0.06 * l)
                    .clamp(0.03, 0.2),
              ),
              Colors.white
                  .withValues(alpha: (0.14 - 0.04 * l).clamp(0.06, 0.2)),
            ]
          : <Color>[
              Colors.white
                  .withValues(alpha: (0.72 - 0.40 * l).clamp(0.24, 0.8)),
              Colors.white.withValues(
                alpha: ((usingLiquidShader ? 0.48 : 0.52) - 0.36 * l)
                    .clamp(0.10, 0.6),
              ),
              const Color(0xFFF2F8FF)
                  .withValues(alpha: (0.58 - 0.32 * l).clamp(0.20, 0.7)),
            ],
      stops: const <double>[0.0, 0.52, 1.0],
    );
    final rimStart = isRtl ? Alignment.topRight : Alignment.topLeft;
    final rimEnd = isRtl ? Alignment.bottomLeft : Alignment.bottomRight;

    return CustomPaint(
      painter: MorphHollowShadowPainter(
        shadows: shadows,
        isCircle: false,
        useSuperellipse: false,
        borderRadius: radius,
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: gradient,
          border: Border.all(
            color: Colors.white.withValues(
              alpha: isDark ? (0.24 + 0.34 * l) : (0.86 + 0.08 * l),
            ),
            width: 0.7 + 0.65 * l,
          ),
        ),
        child: l > 0.05
            ? ClipRRect(
                borderRadius: radius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: rimStart,
                      end: rimEnd,
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.34 * l),
                        Colors.white.withValues(alpha: 0.0),
                        const Color(0xFFCDE2FF).withValues(alpha: 0.16 * l),
                      ],
                      stops: const <double>[0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }

  Widget _buildRouteBDropletOverlay({
    required BuildContext context,
    required MorphNavThemeData navTheme,
    required MorphSlidingPillGeometry geo,
    required double barHeight,
    required bool isRtl,
    required bool isDark,
  }) {
    final l = geo.lift.clamp(0.0, 1.0);
    final e = l * l * (3.0 - 2.0 * l);
    final fade = ((l - 0.01) / 0.28).clamp(0.0, 1.0);
    final leftFromStart = 4.0 + geo.centerFromStart - geo.width * 0.5;
    final top = (barHeight - geo.height) * 0.5;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final textDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final radius = BorderRadius.circular(geo.height * 0.5);

    final logicalLeft = isRtl
        ? _dockGlobalOrigin.dx + _dockSize.width - (leftFromStart + geo.width)
        : _dockGlobalOrigin.dx + leftFromStart;
    final logicalTop = _dockGlobalOrigin.dy + top;
    final physicalRect = Rect.fromLTWH(
      logicalLeft * dpr,
      logicalTop * dpr,
      geo.width * dpr,
      geo.height * dpr,
    );

    final shader =
        _dropletShader ??= MorphLiquidGlassShader.program!.fragmentShader();
    MorphLiquidGlassShader.configureShader(
      shader,
      cornerRatio: 0.5,
      refraction: 7.6 * dpr * e,
      dispersion: 0.7 * dpr * e,
      rimIntensity: 0.55 * e,
      isRtl: isRtl,
      isDark: isDark,
      useSuperellipse: navTheme.useSuperellipse,
      blurRadius: 0.0,
      bevelWidth: 13.0 * dpr,
      widgetRect: physicalRect,
      saturation: lerpDouble(1.0, navTheme.shaderSaturation, e)!,
      magnification: 0.098 * e,
    );

    final filter = MorphLiquidGlassShader.buildFilter(shader: shader);
    final fillColor = (isDark ? const Color(0xFFDCEBFF) : Colors.white)
        .withValues(alpha: (isDark ? 0.05 : 0.08) * e);

    final filtered = BackdropFilter(
      filter: filter,
      child: CustomPaint(
        foregroundPainter: MorphGlassRimPainter(
          isCircle: false,
          useSuperellipse: navTheme.useSuperellipse,
          borderRadius: radius,
          textDirection: textDirection,
          isRtl: isRtl,
          isDark: isDark,
          drawOuterContour: !isDark,
          rimColor: Colors.white,
          rimWidth: 0.8 + 0.7 * e,
          rimInsetExtra: 0.3,
          rimColors: <Color>[
            Colors.white.withValues(alpha: isDark ? 0.72 * e : 0.94 * e),
            Colors.white.withValues(alpha: isDark ? 0.22 * e : 0.42 * e),
            Colors.white.withValues(alpha: isDark ? 0.54 * e : 0.82 * e),
          ],
          outerContourColor:
              const Color(0xFF0E2040).withValues(alpha: 0.14 * e),
          outerContourWidth: 0.8,
        ),
        child: ColoredBox(color: fillColor),
      ),
    );

    final clipped = navTheme.useSuperellipse
        ? ClipRSuperellipse(borderRadius: radius, child: filtered)
        : ClipRRect(borderRadius: radius, child: filtered);

    final shadowAlpha = isDark ? 0.22 * e : 0.10 * e;
    final blur = 5.0 + 7.0 * e;
    final offsetY = 1.5 + 3.5 * e;
    final shadows = shadowAlpha <= 0.002
        ? const <BoxShadow>[]
        : <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: shadowAlpha),
              blurRadius: blur * 0.55,
              offset: Offset(0, offsetY),
            ),
          ];

    return PositionedDirectional(
      start: leftFromStart,
      top: top,
      width: geo.width,
      height: geo.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: fade,
          child: CustomPaint(
            painter: MorphHollowShadowPainter(
              shadows: shadows,
              isCircle: false,
              useSuperellipse: navTheme.useSuperellipse,
              borderRadius: radius,
              textDirection: textDirection,
            ),
            child: clipped,
          ),
        ),
      ),
    );
  }

  Widget _buildDock(
    BuildContext context, {
    required MorphNavThemeData navTheme,
    required MorphUiStyle effectiveStyle,
    required ColorScheme cs,
    required bool isDark,
    required bool isCupertino,
    required bool disableAnimations,
    required bool isRtl,
    required double barHeight,
    required double expandFactor,
    required bool usingLiquidShader,
  }) {
    final pillRadius = BorderRadius.circular(barHeight / 2);
    final routeBEnabled = isCupertino &&
        usingLiquidShader &&
        navTheme.enableDropletLens &&
        !disableAnimations;
    final hapticsEnabled = _hapticsEnabled(navTheme);

    if (!isCupertino) {
      // Material mode keeps active pill & ink ripples inside the StadiumBorder Material.
      final materialPillDecoration = BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      );
      final materialContent = Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = widget.destinations.length;
            final innerWidth = constraints.maxWidth;
            _lastInnerWidth = innerWidth;
            final itemWidth = count > 0 ? innerWidth / count : 0.0;
            final maxIdx = _maxIndex.toDouble();
            final previewIndex = _controller.isDragging
                ? (_previewIndex ?? _clampedSelectedIndex)
                : _clampedSelectedIndex;

            return MorphSlidingGestureLayer(
              controller: _controller,
              itemCount: count,
              selectedIndex: _clampedSelectedIndex,
              innerWidth: innerWidth,
              onSelected: widget.onDestinationSelected,
              onPreviewIndexChanged: _handlePreviewIndexChanged,
              enablePressPreview: false,
              enableHaptics: hapticsEnabled,
              disableAnimations: disableAnimations,
              isRtl: isRtl,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _controller,
                    child: DecoratedBox(decoration: materialPillDecoration),
                    builder: (context, child) {
                      final frac = _controller.position.clamp(0.0, maxIdx);
                      return PositionedDirectional(
                        start: frac * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: child!,
                      );
                    },
                  ),
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < count; i++)
                        Expanded(
                          child: _buildTabItem(
                            context,
                            index: i,
                            destination: widget.destinations[i],
                            selected: i == previewIndex,
                            navTheme: navTheme,
                            cs: cs,
                            isDark: isDark,
                            isCupertino: false,
                            expandFactor: expandFactor,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );

      return MorphGlassSurface(
        style: effectiveStyle,
        glassEffect: navTheme.glassEffect,
        useSuperellipse: navTheme.useSuperellipse,
        blurSigma: navTheme.blurSigma,
        shaderRefraction: navTheme.shaderRefraction,
        shaderBevelWidth: navTheme.shaderBevelWidth,
        shaderBlurRadius: navTheme.shaderBlurRadius,
        shaderDispersion: navTheme.shaderDispersion,
        shaderRimIntensity: navTheme.shaderRimIntensity,
        shaderSaturation: navTheme.shaderSaturation,
        isCircle: false,
        borderRadius: null,
        child: materialContent,
      );
    }

    if (routeBEnabled) {
      _scheduleDockMeasure();
    }

    // Decoupled 3-layer Cupertino dock so the lifted droplet overflows freely
    // above/below the 60dp capsule without being clipped by MorphGlassSurface.
    return Stack(
      key: _dockKey,
      clipBehavior: Clip.none,
      children: <Widget>[
        // Layer 1: Dock glass surface (strictly clipped to its capsule).
        Positioned.fill(
          child: MorphGlassSurface(
            style: effectiveStyle,
            glassEffect: navTheme.glassEffect,
            useSuperellipse: navTheme.useSuperellipse,
            blurSigma: navTheme.blurSigma,
            shaderRefraction: navTheme.shaderRefraction,
            shaderBevelWidth: navTheme.shaderBevelWidth,
            shaderBlurRadius: navTheme.shaderBlurRadius,
            shaderDispersion: navTheme.shaderDispersion,
            shaderRimIntensity: navTheme.shaderRimIntensity,
            shaderSaturation: navTheme.shaderSaturation,
            isCircle: false,
            borderRadius: pillRadius,
            child: const SizedBox.expand(),
          ),
        ),
        // Layer 2: Gesture layer, resting/Route-A pill, and tab icons/labels.
        Padding(
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = widget.destinations.length;
              final innerWidth = constraints.maxWidth;
              _lastInnerWidth = innerWidth;
              final itemWidth = count > 0 ? innerWidth / count : 0.0;
              final previewIndex = _previewIndex ?? _clampedSelectedIndex;

              return MorphSlidingGestureLayer(
                controller: _controller,
                itemCount: count,
                selectedIndex: _clampedSelectedIndex,
                innerWidth: innerWidth,
                onSelected: widget.onDestinationSelected,
                onPreviewIndexChanged: _handlePreviewIndexChanged,
                enablePressPreview: true,
                enableHaptics: hapticsEnabled,
                disableAnimations: disableAnimations,
                isRtl: isRtl,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final geo = _controller.geometryForItem(
                          itemWidth: itemWidth,
                          trackHeight: barHeight,
                          disableAnimations: disableAnimations,
                        );
                        final double restingAlpha;
                        if (routeBEnabled) {
                          final restT =
                              ((0.55 - geo.lift) / 0.55).clamp(0.0, 1.0);
                          restingAlpha = restT * restT * (3.0 - 2.0 * restT);
                        } else {
                          restingAlpha = 1.0;
                        }
                        if (restingAlpha <= 0.01) {
                          return const SizedBox.shrink();
                        }
                        final top = ((barHeight - 8.0) - geo.height) * 0.5;
                        final pillWidget = _buildRouteADropletPill(
                          geo: geo,
                          isDark: isDark,
                          isRtl: isRtl,
                          usingLiquidShader: usingLiquidShader,
                        );
                        return PositionedDirectional(
                          start: geo.centerFromStart - geo.width * 0.5,
                          top: top,
                          width: geo.width,
                          height: geo.height,
                          child: restingAlpha < 0.999
                              ? Opacity(opacity: restingAlpha, child: pillWidget)
                              : pillWidget,
                        );
                      },
                    ),
                    Row(
                      children: <Widget>[
                        for (int i = 0; i < count; i++)
                          Expanded(
                            child: AnimatedBuilder(
                              animation: _controller,
                              child: _buildTabItem(
                                context,
                                index: i,
                                destination: widget.destinations[i],
                                selected: i == previewIndex,
                                navTheme: navTheme,
                                cs: cs,
                                isDark: isDark,
                                isCupertino: true,
                                expandFactor: expandFactor,
                              ),
                              builder: (context, child) {
                                // Route B optically magnifies icons via the shader lens;
                                // Route A simulates proximity pop with Transform.scale.
                                if (routeBEnabled || disableAnimations) {
                                  return child!;
                                }
                                final double pop;
                                if (_controller.lift <= 0.01) {
                                  pop = 1.0;
                                } else {
                                  final dist = _controller.position - i;
                                  final proximity =
                                      math.exp(-(dist * dist) / 0.24);
                                  pop = 1.0 +
                                      0.09 *
                                          _controller.lift.clamp(0.0, 1.0) *
                                          proximity;
                                }
                                return Transform.scale(
                                  scale: pop,
                                  child: child,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        // Layer 3: On-demand Route B sibling-layer overflowing refractive droplet.
        if (routeBEnabled)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final count = widget.destinations.length;
              if (_controller.lift <= 0.01 ||
                  count == 0 ||
                  _lastInnerWidth <= 0 ||
                  _dockSize.width <= 0) {
                return const SizedBox.shrink();
              }
              final itemWidth = _lastInnerWidth / count;
              final geo = _controller.geometryForItem(
                itemWidth: itemWidth,
                trackHeight: barHeight,
                disableAnimations: disableAnimations,
              );
              return _buildRouteBDropletOverlay(
                context: context,
                navTheme: navTheme,
                geo: geo,
                barHeight: barHeight,
                isRtl: isRtl,
                isDark: isDark,
              );
            },
          ),
      ],
    );
  }

  Widget _buildTabItem(
    BuildContext context, {
    required int index,
    required MorphNavDestination destination,
    required bool selected,
    required MorphNavThemeData navTheme,
    required ColorScheme cs,
    required bool isDark,
    required bool isCupertino,
    required double expandFactor,
  }) {
    final Color fg;
    if (isCupertino) {
      fg = selected
          ? cs.primary
          : cs.onSurface.withValues(alpha: isDark ? 0.72 : 0.64);
    } else {
      fg = selected ? cs.onSecondaryContainer : cs.onSurfaceVariant;
    }

    final iconSize = lerpDouble(22.0, 21.0, expandFactor)!;
    final iconWidget = Icon(
      destination.iconFor(selected: selected),
      size: iconSize,
      color: fg,
    );

    final Widget badgedIcon = destination.badge == null
        ? iconWidget
        : Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              iconWidget,
              PositionedDirectional(
                top: -4,
                end: -7,
                child: destination.badge!,
              ),
            ],
          );

    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              height: 1.15,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: fg,
            ) ??
        TextStyle(
          fontSize: 10.5,
          height: 1.15,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: fg,
        );

    final content = Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          badgedIcon,
          if (expandFactor > 0.01)
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: expandFactor,
                child: Opacity(
                  opacity: expandFactor.clamp(0.0, 1.0),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        destination.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: labelStyle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final Widget interactive;
    if (isCupertino) {
      interactive = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleTabTap(index, navTheme),
        child: content,
      );
    } else {
      interactive = Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _handleTabTap(index, navTheme),
          child: content,
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: destination.semanticLabel ?? destination.label,
      child: interactive,
    );
  }
}
