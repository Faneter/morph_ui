import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'morph_liquid_glass_shader.dart';
import 'morph_nav_theme.dart';

/// Pluggable surface chrome used by [MorphFloatingNavBar] islands.
///
/// - In [MorphUiStyle.cupertino]:
///   - [MorphGlassEffect.blur]: applies frosted translucency using
///     [BackdropFilter.grouped] when inside a [BackdropGroup] (sharing a single
///     backdrop texture sample across islands), falling back to a standalone
///     [BackdropFilter] otherwise.
///   - [MorphGlassEffect.shader]: composes an inner Gaussian blur with the
///     lightweight optical refraction fragment shader on Impeller, automatically
///     falling back to the blur path on Skia, Web, or while loading.
/// - In [MorphUiStyle.material], renders an anti-aliased tonal [Material]
///   surface with zero offscreen blur and native ink ripple support.
class MorphGlassSurface extends StatefulWidget {
  const MorphGlassSurface({
    super.key,
    required this.child,
    this.style,
    this.glassEffect,
    this.isCircle = false,
    this.blurSigma,
    this.shaderRefraction,
    this.shaderDispersion,
    this.shaderRimIntensity,
    this.materialColor,
    this.materialBorderSide,
    this.materialElevation = 3.0,
    this.materialShadowColor,
    this.cupertinoGradientColors,
    this.cupertinoBorderColor,
    this.cupertinoBorderWidth = 0.85,
    this.cupertinoShadows,
    this.borderRadius,
    this.useSuperellipse,
  });

  /// Content rendered inside the surface.
  final Widget child;

  /// Optional design style overriding [MorphNavThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect overriding [MorphNavThemeData.glassEffect].
  final MorphGlassEffect? glassEffect;

  /// Whether the surface is a circle (`CircleBorder` / `ClipOval`) or a
  /// pill/rounded rectangle (`StadiumBorder` / `ClipRRect` /
  /// `ClipRSuperellipse`).
  final bool isCircle;

  /// Blur sigma override for [MorphGlassEffect.blur] and the inner frosted
  /// pass of [MorphGlassEffect.shader].
  final double? blurSigma;

  /// Optional override for [MorphNavThemeData.shaderRefraction].
  final double? shaderRefraction;

  /// Optional override for [MorphNavThemeData.shaderDispersion].
  final double? shaderDispersion;

  /// Optional override for [MorphNavThemeData.shaderRimIntensity].
  final double? shaderRimIntensity;

  /// Background color for [MorphUiStyle.material].
  final Color? materialColor;

  /// Border side for [MorphUiStyle.material].
  final BorderSide? materialBorderSide;

  /// Elevation for [MorphUiStyle.material].
  final double materialElevation;

  /// Shadow color for [MorphUiStyle.material].
  final Color? materialShadowColor;

  /// Two-or-more color gradient fill for [MorphUiStyle.cupertino].
  final List<Color>? cupertinoGradientColors;

  /// Hairline highlight border color for [MorphUiStyle.cupertino].
  final Color? cupertinoBorderColor;

  /// Hairline highlight border width for [MorphUiStyle.cupertino].
  final double cupertinoBorderWidth;

  /// Drop shadows applied outside the clipped glass layer.
  final List<BoxShadow>? cupertinoShadows;

  /// Optional corner radius override for pill/rounded shapes.
  final BorderRadius? borderRadius;

  /// Whether Cupertino pill/rounded surfaces use continuous superellipse
  /// corners ([ClipRSuperellipse] and [RoundedSuperellipseBorder]).
  /// Defaults to [MorphNavThemeData.useSuperellipse].
  final bool? useSuperellipse;

  @override
  State<MorphGlassSurface> createState() => _MorphGlassSurfaceState();
}

class _MorphGlassSurfaceState extends State<MorphGlassSurface> {
  final GlobalKey _surfaceKey = GlobalKey(debugLabel: 'MorphGlassSurface');
  ui.FragmentShader? _shader;
  bool _listeningToShader = false;
  bool _rectUpdateScheduled = false;
  Rect _globalLogicalRect = Rect.zero;

  void _scheduleRectMeasure() {
    if (_rectUpdateScheduled) return;
    _rectUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rectUpdateScheduled = false;
      if (!mounted) return;
      final ro = _surfaceKey.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) return;
      final origin = ro.localToGlobal(Offset.zero);
      final next = origin & ro.size;
      if ((next.left - _globalLogicalRect.left).abs() > 0.5 ||
          (next.top - _globalLogicalRect.top).abs() > 0.5 ||
          (next.width - _globalLogicalRect.width).abs() > 0.5 ||
          (next.height - _globalLogicalRect.height).abs() > 0.5) {
        setState(() => _globalLogicalRect = next);
      }
    });
  }

  void _syncShaderLifecycle({
    required bool wantsShader,
  }) {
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
      _detachShaderListener();
      _disposeShaderInstance();
    }
  }

  void _onShaderReady() {
    if (!mounted) return;
    setState(() {});
  }

  void _detachShaderListener() {
    if (_listeningToShader) {
      MorphLiquidGlassShader.listenable.removeListener(_onShaderReady);
      _listeningToShader = false;
    }
  }

  void _disposeShaderInstance() {
    _shader?.dispose();
    _shader = null;
  }

  @override
  void dispose() {
    _detachShaderListener();
    _disposeShaderInstance();
    super.dispose();
  }

  Widget _buildBlurFilter({
    required BuildContext context,
    required double sigma,
    required Widget child,
  }) {
    final filter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    final hasGroup = BackdropGroup.of(context) != null;
    return hasGroup
        ? BackdropFilter.grouped(filter: filter, child: child)
        : BackdropFilter(filter: filter, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final navTheme = MorphNavThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);

    if (!isCupertino) {
      _syncShaderLifecycle(wantsShader: false);
      final side = widget.materialBorderSide ??
          BorderSide(
            color: cs.outlineVariant.withValues(alpha: 0.45),
            width: 0.8,
          );
      final ShapeBorder shape = widget.isCircle
          ? CircleBorder(side: side)
          : (widget.borderRadius != null
              ? RoundedRectangleBorder(
                  borderRadius: widget.borderRadius!,
                  side: side,
                )
              : StadiumBorder(side: side));
      return Material(
        shape: shape,
        color: widget.materialColor ?? cs.surfaceContainerHigh,
        elevation: widget.materialElevation,
        shadowColor: widget.materialShadowColor ??
            cs.shadow.withValues(alpha: isDark ? 0.40 : 0.16),
        clipBehavior: Clip.antiAlias,
        child: widget.child,
      );
    }

    final effectiveEffect = widget.glassEffect ?? navTheme.glassEffect;
    final effectiveUseSuperellipse =
        !widget.isCircle && (widget.useSuperellipse ?? navTheme.useSuperellipse);
    final wantsShader = effectiveEffect == MorphGlassEffect.shader;
    _syncShaderLifecycle(wantsShader: wantsShader);

    final bool canUseShader = wantsShader &&
        MorphLiquidGlassShader.isSupported &&
        MorphLiquidGlassShader.isLoaded;

    final effectiveSigma = widget.blurSigma ?? navTheme.blurSigma;
    final effectiveRadius = widget.borderRadius ?? BorderRadius.circular(999);
    final gradientColors = widget.cupertinoGradientColors ??
        (canUseShader
            ? (isDark
                ? <Color>[
                    const Color(0xFF2C2C2E).withValues(alpha: 0.38),
                    const Color(0xFF1C1C1E).withValues(alpha: 0.24),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.28),
                    Colors.white.withValues(alpha: 0.16),
                  ])
            : (isDark
                ? <Color>[
                    const Color(0xFF2C2C2E).withValues(alpha: 0.70),
                    const Color(0xFF1C1C1E).withValues(alpha: 0.56),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.76),
                    Colors.white.withValues(alpha: 0.56),
                  ]));
    final borderColor = widget.cupertinoBorderColor ??
        Colors.white.withValues(alpha: isDark ? 0.18 : 0.84);
    final shadows = widget.cupertinoShadows ??
        <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.11),
            blurRadius: widget.isCircle ? 18 : 22,
            offset: Offset(0, widget.isCircle ? 6 : 8),
          ),
        ];

    final gradient = LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: gradientColors,
    );

    final Widget decorated = effectiveUseSuperellipse
        ? DecoratedBox(
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
                side: BorderSide(
                  color: borderColor,
                  width: widget.cupertinoBorderWidth,
                ),
              ),
              gradient: gradient,
            ),
            child: widget.child,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: widget.isCircle ? null : effectiveRadius,
              gradient: gradient,
              border: Border.all(
                color: borderColor,
                width: widget.cupertinoBorderWidth,
              ),
            ),
            child: widget.child,
          );

    final Widget filtered;
    if (canUseShader) {
      _scheduleRectMeasure();
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final refractionPx =
          (widget.shaderRefraction ?? navTheme.shaderRefraction) * dpr;
      final bevelPx = navTheme.shaderBevelWidth * dpr;
      final blurPx = navTheme.shaderBlurRadius * dpr;
      final dispersionPx =
          (widget.shaderDispersion ?? navTheme.shaderDispersion) * dpr;
      final rimIntensity =
          widget.shaderRimIntensity ?? navTheme.shaderRimIntensity;
      final physicalRect = Rect.fromLTWH(
        _globalLogicalRect.left * dpr,
        _globalLogicalRect.top * dpr,
        _globalLogicalRect.width * dpr,
        _globalLogicalRect.height * dpr,
      );
      final shader = _shader ??= MorphLiquidGlassShader.program!.fragmentShader();

      filtered = LayoutBuilder(
        builder: (context, constraints) {
          final double cornerRatio;
          if (widget.isCircle) {
            cornerRatio = 0.5;
          } else {
            final minSide = math.min(
              constraints.maxWidth.isFinite ? constraints.maxWidth : 60.0,
              constraints.maxHeight.isFinite ? constraints.maxHeight : 60.0,
            );
            cornerRatio = minSide > 0
                ? (effectiveRadius.topLeft.x / minSide).clamp(0.0, 0.5)
                : 0.5;
          }
          MorphLiquidGlassShader.configureShader(
            shader,
            cornerRatio: cornerRatio,
            refraction: refractionPx,
            dispersion: dispersionPx,
            rimIntensity: rimIntensity,
            isRtl: isRtl,
            isDark: isDark,
            useSuperellipse: effectiveUseSuperellipse,
            blurRadius: blurPx,
            bevelWidth: bevelPx,
            widgetRect: physicalRect,
          );
          final filter = MorphLiquidGlassShader.buildFilter(shader: shader);
          // Standalone BackdropFilter (not grouped) so pill and circular orb
          // each receive their own exact physical-pixel bounds and SDF aspect.
          return BackdropFilter(
            filter: filter,
            child: decorated,
          );
        },
      );
    } else {
      filtered = _buildBlurFilter(
        context: context,
        sigma: effectiveSigma,
        child: decorated,
      );
    }

    final Widget clipped = widget.isCircle
        ? ClipOval(child: filtered)
        : (effectiveUseSuperellipse
            ? ClipRSuperellipse(borderRadius: effectiveRadius, child: filtered)
            : ClipRRect(borderRadius: effectiveRadius, child: filtered));

    return DecoratedBox(
      key: _surfaceKey,
      decoration: effectiveUseSuperellipse
          ? ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
              ),
              shadows: shadows,
            )
          : BoxDecoration(
              shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: widget.isCircle ? null : effectiveRadius,
              boxShadow: shadows,
            ),
      child: clipped,
    );
  }
}
