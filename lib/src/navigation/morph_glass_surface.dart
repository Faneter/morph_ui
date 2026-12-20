import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'morph_liquid_glass_shader.dart';
import 'morph_nav_theme.dart';

/// Pluggable surface chrome used by [MorphFloatingNavBar] islands.
///
/// - In [MorphUiStyle.cupertino]:
///   - Outer drop shadows are rendered via a hollow [PathFillType.evenOdd]
///     painter so [BackdropFilter] never samples its own shadow into the glass
///     interior.
///   - Directional hairline rim highlights paint *after* the tint gradient so
///     highly saturated orbs (such as a primary blue CTA) never show a muted
///     inner halo.
///   - [MorphGlassEffect.blur]: applies frosted translucency using
///     [BackdropFilter.grouped] when inside a [BackdropGroup] with explicit
///     [TileMode.clamp].
///   - [MorphGlassEffect.shader]: executes the physical-pixel optical
///     refraction fragment shader on Impeller, automatically falling back to
///     the blur path on Skia, Web, or while loading.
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
    this.shaderBevelWidth,
    this.shaderBlurRadius,
    this.shaderDispersion,
    this.shaderRimIntensity,
    this.shaderSaturation,
    this.shaderMagnification = 0.0,
    this.suppressShaderRim = false,
    this.useBackdropGroup = true,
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

  /// Blur sigma override for [MorphGlassEffect.blur].
  final double? blurSigma;

  /// Optional override for [MorphNavThemeData.shaderRefraction].
  final double? shaderRefraction;

  /// Optional override for [MorphNavThemeData.shaderBevelWidth].
  final double? shaderBevelWidth;

  /// Optional override for [MorphNavThemeData.shaderBlurRadius].
  final double? shaderBlurRadius;

  /// Optional override for [MorphNavThemeData.shaderDispersion].
  final double? shaderDispersion;

  /// Optional override for [MorphNavThemeData.shaderRimIntensity].
  final double? shaderRimIntensity;

  /// Optional override for [MorphNavThemeData.shaderSaturation].
  final double? shaderSaturation;

  /// Optional central lens magnification (`0.0..0.25`) passed to the liquid
  /// glass shader.
  final double shaderMagnification;

  /// Suppresses the shader's internal Fresnel rim highlight so saturated fills
  /// (like a primary CTA orb) rely solely on the top-layer rim painter.
  final bool suppressShaderRim;

  /// Whether blur mode joins an ancestor [BackdropGroup] when available.
  final bool useBackdropGroup;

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

  /// Drop shadows applied strictly outside the clipped glass layer.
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
    final filter = ui.ImageFilter.blur(
      sigmaX: sigma,
      sigmaY: sigma,
      tileMode: TileMode.clamp,
    );
    final hasGroup = widget.useBackdropGroup && BackdropGroup.of(context) != null;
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
                    const Color(0xFF2C2C2E).withValues(alpha: 0.56),
                    const Color(0xFF1C1C1E).withValues(alpha: 0.42),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.52),
                    Colors.white.withValues(alpha: 0.38),
                  ]));
    final borderColor = widget.cupertinoBorderColor ??
        Colors.white.withValues(alpha: isDark ? 0.22 : 0.78);
    final shadows = widget.cupertinoShadows ??
        <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
            blurRadius: widget.isCircle ? 16 : 18,
            offset: Offset(0, widget.isCircle ? 5 : 6),
          ),
        ];

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final textDirection = Directionality.of(context);
    final gradient = LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: gradientColors,
    );

    // Border stroke is rendered by _GlassRimPainter *after* the gradient fill
    // so tinted orbs never display a washed-out inner halo.
    final Widget fillBox = effectiveUseSuperellipse
        ? DecoratedBox(
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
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
            ),
            child: widget.child,
          );

    final Widget decorated = CustomPaint(
      foregroundPainter: _GlassRimPainter(
        isCircle: widget.isCircle,
        useSuperellipse: effectiveUseSuperellipse,
        borderRadius: effectiveRadius,
        textDirection: textDirection,
        isRtl: isRtl,
        isDark: isDark,
        drawOuterContour: !isDark && !widget.suppressShaderRim,
        rimColor: borderColor,
        rimWidth: widget.cupertinoBorderWidth,
      ),
      child: fillBox,
    );

    final Widget filtered;
    if (canUseShader) {
      _scheduleRectMeasure();
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final refractionPx =
          (widget.shaderRefraction ?? navTheme.shaderRefraction) * dpr;
      final bevelPx =
          (widget.shaderBevelWidth ?? navTheme.shaderBevelWidth) * dpr;
      final blurPx =
          (widget.shaderBlurRadius ?? navTheme.shaderBlurRadius) * dpr;
      final dispersionPx =
          (widget.shaderDispersion ?? navTheme.shaderDispersion) * dpr;
      final saturation = widget.shaderSaturation ?? navTheme.shaderSaturation;
      final rimIntensity = widget.suppressShaderRim
          ? 0.0
          : (widget.shaderRimIntensity ?? navTheme.shaderRimIntensity);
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
            saturation: saturation,
            magnification: widget.shaderMagnification,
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

    return CustomPaint(
      key: _surfaceKey,
      painter: _HollowShadowPainter(
        shadows: shadows,
        isCircle: widget.isCircle,
        useSuperellipse: effectiveUseSuperellipse,
        borderRadius: effectiveRadius,
        textDirection: textDirection,
      ),
      child: clipped,
    );
  }
}

Path _buildSurfacePath(
  Rect rect, {
  required bool isCircle,
  required bool useSuperellipse,
  required BorderRadius borderRadius,
  required TextDirection textDirection,
}) {
  if (isCircle) {
    return Path()..addOval(rect);
  }
  if (useSuperellipse) {
    return RoundedSuperellipseBorder(borderRadius: borderRadius)
        .getOuterPath(rect, textDirection: textDirection);
  }
  return Path()..addRRect(borderRadius.toRRect(rect));
}

/// Paints drop shadows strictly outside the surface contour using an even-odd
/// cutout so `BackdropFilter` never samples its own shadow into the glass.
class _HollowShadowPainter extends CustomPainter {
  const _HollowShadowPainter({
    required this.shadows,
    required this.isCircle,
    required this.useSuperellipse,
    required this.borderRadius,
    required this.textDirection,
  });

  final List<BoxShadow> shadows;
  final bool isCircle;
  final bool useSuperellipse;
  final BorderRadius borderRadius;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty || size.isEmpty) return;
    final rect = Offset.zero & size;
    final shapePath = _buildSurfacePath(
      rect,
      isCircle: isCircle,
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );

    double maxMargin = 0.0;
    for (final s in shadows) {
      final margin =
          s.blurRadius * 2.5 + s.spreadRadius.abs() + s.offset.distance + 4.0;
      if (margin > maxMargin) maxMargin = margin;
    }

    final cutout = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(maxMargin))
      ..addPath(shapePath, Offset.zero);

    canvas.save();
    canvas.clipPath(cutout);
    for (final s in shadows) {
      final paint = s.toPaint();
      final shadowRect = rect.shift(s.offset).inflate(s.spreadRadius);
      final shadowPath = _buildSurfacePath(
        shadowRect,
        isCircle: isCircle,
        useSuperellipse: useSuperellipse,
        borderRadius: borderRadius,
        textDirection: textDirection,
      );
      canvas.drawPath(shadowPath, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HollowShadowPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.shadows != shadows;
  }
}

/// Paints a smooth directional hairline specular rim *above* the glass tint
/// gradient, plus a subtle outer contour on light flat backgrounds.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({
    required this.isCircle,
    required this.useSuperellipse,
    required this.borderRadius,
    required this.textDirection,
    required this.isRtl,
    required this.isDark,
    required this.drawOuterContour,
    required this.rimColor,
    required this.rimWidth,
  });

  final bool isCircle;
  final bool useSuperellipse;
  final BorderRadius borderRadius;
  final TextDirection textDirection;
  final bool isRtl;
  final bool isDark;
  final bool drawOuterContour;
  final Color rimColor;
  final double rimWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    final insetRect = rect.deflate(rimWidth * 0.5 + 0.35);
    final rimPath = _buildSurfacePath(
      insetRect,
      isCircle: isCircle,
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );

    final start = isRtl ? Alignment.topRight : Alignment.topLeft;
    final end = isRtl ? Alignment.bottomLeft : Alignment.bottomRight;
    final baseAlpha = rimColor.a;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimWidth
      ..shader = LinearGradient(
        begin: start,
        end: end,
        colors: <Color>[
          rimColor.withValues(alpha: (baseAlpha * 1.05).clamp(0.0, 1.0)),
          rimColor.withValues(alpha: (baseAlpha * 0.36).clamp(0.0, 1.0)),
          rimColor.withValues(alpha: (baseAlpha * 0.72).clamp(0.0, 1.0)),
        ],
        stops: const <double>[0.0, 0.50, 1.0],
      ).createShader(rect);
    canvas.drawPath(rimPath, rimPaint);

    if (drawOuterContour) {
      final outerPath = _buildSurfacePath(
        rect.deflate(0.35),
        isCircle: isCircle,
        useSuperellipse: useSuperellipse,
        borderRadius: borderRadius,
        textDirection: textDirection,
      );
      final contourPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = const Color(0xFF1E2942).withValues(alpha: 0.075);
      canvas.drawPath(outerPath, contourPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.isDark != isDark ||
        oldDelegate.drawOuterContour != drawOuterContour ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.rimWidth != rimWidth;
  }
}
