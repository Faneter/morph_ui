import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'morph_liquid_glass_shader.dart';
import 'morph_surface_geometry.dart';
import 'morph_theme.dart';

/// Pluggable surface chrome shared across `morph_ui` components.
///
/// - In [MorphUiStyle.cupertino]:
///   - Outer drop shadows are rendered via [MorphHollowShadowPainter] using an
///     even-odd cutout so [BackdropFilter] never samples its own shadow into
///     the glass interior.
///   - Directional hairline rim highlights are rendered by
///     [MorphGlassRimPainter] *after* the tint gradient so highly saturated
///     orbs (such as a primary blue CTA) never show a muted inner halo.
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
    this.blurSaturation,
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

  /// Optional design style overriding [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect overriding [MorphThemeData.glassEffect].
  final MorphGlassEffect? glassEffect;

  /// Whether the surface is a circle (`CircleBorder` / `ClipOval`) or a
  /// pill/rounded rectangle (`StadiumBorder` / `ClipRRect` /
  /// `ClipRSuperellipse`).
  final bool isCircle;

  /// Blur sigma override for [MorphGlassEffect.blur].
  final double? blurSigma;

  /// Optional Rec. 709 luma-preserving saturation boost for
  /// [MorphGlassEffect.blur]. Defaults to `1.35` in dark mode and `1.45` in
  /// light mode. Pass `1.0` to disable vibrancy boosting.
  final double? blurSaturation;

  /// Builds a Cupertino frosted blur [ui.ImageFilter] optionally composed with
  /// a Rec. 709 luma-preserving saturation boost (iOS vibrancy).
  static ui.ImageFilter buildFrostedBlurFilter({
    required double sigma,
    required bool isDark,
    double? saturation,
  }) {
    final blur = ui.ImageFilter.blur(
      sigmaX: sigma,
      sigmaY: sigma,
      tileMode: TileMode.clamp,
    );
    final effectiveSaturation = saturation ?? (isDark ? 1.35 : 1.45);
    if ((effectiveSaturation - 1.0).abs() <= 0.001) {
      return blur;
    }
    final inv = 1.0 - effectiveSaturation;
    const lr = 0.2126;
    const lg = 0.7152;
    const lb = 0.0722;
    final matrix = <double>[
      lr * inv + effectiveSaturation, lg * inv, lb * inv, 0.0, 0.0,
      lr * inv, lg * inv + effectiveSaturation, lb * inv, 0.0, 0.0,
      lr * inv, lg * inv, lb * inv + effectiveSaturation, 0.0, 0.0,
      0.0, 0.0, 0.0, 1.0, 0.0,
    ];
    return ui.ImageFilter.compose(
      outer: ColorFilter.matrix(matrix),
      inner: blur,
    );
  }

  /// Optional override for [MorphThemeData.shaderRefraction].
  final double? shaderRefraction;

  /// Optional override for [MorphThemeData.shaderBevelWidth].
  final double? shaderBevelWidth;

  /// Optional override for [MorphThemeData.shaderBlurRadius].
  final double? shaderBlurRadius;

  /// Optional override for [MorphThemeData.shaderDispersion].
  final double? shaderDispersion;

  /// Optional override for [MorphThemeData.shaderRimIntensity].
  final double? shaderRimIntensity;

  /// Optional override for [MorphThemeData.shaderSaturation].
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
  /// Defaults to [MorphThemeData.useSuperellipse].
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
    required bool isDark,
    required Widget child,
  }) {
    final filter = MorphGlassSurface.buildFrostedBlurFilter(
      sigma: sigma,
      isDark: isDark,
      saturation: widget.blurSaturation,
    );
    final hasGroup = widget.useBackdropGroup && BackdropGroup.of(context) != null;
    return hasGroup
        ? BackdropFilter.grouped(filter: filter, child: child)
        : BackdropFilter(filter: filter, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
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

    final effectiveEffect = widget.glassEffect ?? morphTheme.glassEffect;
    final effectiveUseSuperellipse = !widget.isCircle &&
        (widget.useSuperellipse ?? morphTheme.useSuperellipse);
    final wantsShader = effectiveEffect == MorphGlassEffect.shader;
    _syncShaderLifecycle(wantsShader: wantsShader);

    final bool canUseShader = wantsShader &&
        MorphLiquidGlassShader.isSupported &&
        MorphLiquidGlassShader.isLoaded;

    final effectiveSigma = widget.blurSigma ?? morphTheme.blurSigma;
    final effectiveRadius =
        widget.borderRadius ?? BorderRadius.circular(morphTheme.pillRadius);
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
                    const Color(0xFF2C2C2E).withValues(alpha: 0.42),
                    const Color(0xFF1C1C1E).withValues(alpha: 0.28),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.36),
                    Colors.white.withValues(alpha: 0.22),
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

    // Border stroke is rendered by MorphGlassRimPainter *after* the gradient
    // fill so tinted orbs never display a washed-out inner halo.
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
      foregroundPainter: MorphGlassRimPainter(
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
          (widget.shaderRefraction ?? morphTheme.shaderRefraction) * dpr;
      final bevelPx =
          (widget.shaderBevelWidth ?? morphTheme.shaderBevelWidth) * dpr;
      final blurPx =
          (widget.shaderBlurRadius ?? morphTheme.shaderBlurRadius) * dpr;
      final dispersionPx =
          (widget.shaderDispersion ?? morphTheme.shaderDispersion) * dpr;
      final saturation =
          widget.shaderSaturation ?? morphTheme.shaderSaturation;
      final rimIntensity = widget.suppressShaderRim
          ? 0.0
          : (widget.shaderRimIntensity ?? morphTheme.shaderRimIntensity);
      final physicalRect = Rect.fromLTWH(
        _globalLogicalRect.left * dpr,
        _globalLogicalRect.top * dpr,
        _globalLogicalRect.width * dpr,
        _globalLogicalRect.height * dpr,
      );
      final shader =
          _shader ??= MorphLiquidGlassShader.program!.fragmentShader();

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
        isDark: isDark,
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
      painter: MorphHollowShadowPainter(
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
