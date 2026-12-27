import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart'
    show
        BackdropFilterLayer,
        ContainerLayer,
        ImageFilterConfig,
        ImageFilterContext,
        Layer,
        RenderProxyBox;
import 'package:material_ui/material_ui.dart';

/// Lightweight inherited signal allowing layout containers (such as
/// `AdaptiveMorphNavScaffold`) to invalidate paint-time liquid-glass shader
/// rects through ancestor [RepaintBoundary] / [AnimatedOpacity] layers whenever
/// the container repositions a child without rebuilding it.
class MorphGlassPositionScope extends InheritedWidget {
  const MorphGlassPositionScope({
    super.key,
    required this.positionToken,
    required super.child,
  });

  /// Changing numeric token representing the container's vertical/layout anchor.
  final double positionToken;

  @override
  bool updateShouldNotify(covariant MorphGlassPositionScope oldWidget) {
    return oldWidget.positionToken != positionToken;
  }
}

/// Lazy loader and uniform helper for `morph_ui`'s lightweight optical
/// refraction fragment shader (`lib/shaders/liquid_glass.frag`).
///
/// The shader is only compiled and executed when running on Impeller
/// ([isSupported] == `true`). On Skia, Web, or test environments without shader
/// filter support, [MorphGlassSurface] automatically falls back to grouped
/// Gaussian blur with zero errors.
class MorphLiquidGlassShader {
  MorphLiquidGlassShader._();

  /// Package asset key declared in `pubspec.yaml`.
  static const String assetKey = 'packages/morph_ui/shaders/liquid_glass.frag';

  /// Optional test hook overriding [ui.ImageFilter.isShaderFilterSupported].
  @visibleForTesting
  static bool? debugIsSupportedOverride;

  /// Optional test hook overriding [ui.ImageFilter.shader] creation when
  /// running widget tests on backends without Impeller (such as Skia).
  @visibleForTesting
  static ui.ImageFilter Function(ui.FragmentShader shader)?
      debugFilterBuilderOverride;

  /// Optional test hook invoked whenever [configureShader] writes a physical
  /// pixel widget bounding rectangle into uniform slots `11..14`.
  @visibleForTesting
  static void Function(Rect physicalRect)? debugOnConfigureWidgetRect;

  static final _ShaderReadyNotifier _notifier = _ShaderReadyNotifier();
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram?>? _pending;
  static bool _loadFailed = false;

  /// Whether `ui.ImageFilter.shader` is supported on the current backend.
  static bool get isSupported =>
      debugIsSupportedOverride ?? ui.ImageFilter.isShaderFilterSupported;

  /// Cached compiled [ui.FragmentProgram], or `null` if not yet loaded.
  static ui.FragmentProgram? get program => _program;

  /// Whether [program] has finished loading and is ready for rendering.
  static bool get isLoaded => _program != null;

  /// Whether the most recent load attempt failed.
  static bool get hasFailed => _loadFailed;

  /// Notifies listeners once shader prewarming succeeds or fails.
  static Listenable get listenable => _notifier;

  /// Idempotently loads and caches [assetKey].
  ///
  /// Safe to call multiple times or concurrently; subsequent calls return the
  /// cached program or in-flight future.
  static Future<ui.FragmentProgram?> prewarm() {
    if (_program != null) {
      return Future<ui.FragmentProgram?>.value(_program);
    }
    if (_loadFailed) {
      return Future<ui.FragmentProgram?>.value(null);
    }
    return _pending ??= _load();
  }

  static Future<ui.FragmentProgram?> _load() async {
    try {
      final loaded = await ui.FragmentProgram.fromAsset(assetKey);
      _program = loaded;
      _loadFailed = false;
      _notifier.notify();
      return loaded;
    } catch (_) {
      _loadFailed = true;
      _pending = null;
      _notifier.notify();
      return null;
    }
  }

  /// Writes physical-pixel optical parameters and widget bounds into float
  /// uniform slots `2..16` (slots `0, 1` are reserved for `u_size`, populated
  /// automatically by Impeller when used with [ui.ImageFilter.shader]).
  static void configureShader(
    ui.FragmentShader shader, {
    required double cornerRatio,
    required double refraction,
    required double dispersion,
    required double rimIntensity,
    required bool isRtl,
    required bool isDark,
    required bool useSuperellipse,
    double blurRadius = 6.0,
    double bevelWidth = 28.0,
    Rect widgetRect = Rect.zero,
    double saturation = 1.24,
    double magnification = 0.0,
  }) {
    shader
      ..setFloat(2, cornerRatio.clamp(0.0, 0.5))
      ..setFloat(3, refraction.clamp(0.0, 64.0))
      ..setFloat(4, dispersion.clamp(0.0, 16.0))
      ..setFloat(5, rimIntensity.clamp(0.0, 1.0))
      ..setFloat(6, isRtl ? 1.0 : -1.0)
      ..setFloat(7, isDark ? 1.0 : 0.0)
      ..setFloat(8, useSuperellipse ? 4.0 : 2.0)
      ..setFloat(9, blurRadius.clamp(0.0, 32.0))
      ..setFloat(10, bevelWidth.clamp(1.0, 128.0))
      ..setFloat(11, widgetRect.left)
      ..setFloat(12, widgetRect.top)
      ..setFloat(13, widgetRect.width)
      ..setFloat(14, widgetRect.height)
      ..setFloat(15, saturation.clamp(0.0, 2.0))
      ..setFloat(16, magnification.clamp(0.0, 0.25));
    debugOnConfigureWidgetRect?.call(widgetRect);
  }

  /// Creates an [ImageFilterConfig] that resolves [targetKey]'s exact global
  /// physical-pixel bounds at **paint time** inside `RenderBackdropFilter.paint`.
  ///
  /// Eliminates stale `u_rect` coordinates when an ancestor repositions a
  /// glass surface during layout or keyboard animations without rebuilding it.
  /// Passing [viewInsets], [viewportSize], and [positionToken] ensures
  /// `RenderBackdropFilter.filterConfig` invalidates even through ancestor
  /// [RepaintBoundary] / [AnimatedOpacity] layers.
  static double positionTokenOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<MorphGlassPositionScope>()
            ?.positionToken ??
        0.0;
  }

  static ImageFilterConfig buildFilterConfig({
    required ui.FragmentShader shader,
    required GlobalKey targetKey,
    required double devicePixelRatio,
    required bool isCircle,
    required double borderRadiusLogical,
    required double refraction,
    required double dispersion,
    required double rimIntensity,
    required bool isRtl,
    required bool isDark,
    required bool useSuperellipse,
    double blurRadius = 6.0,
    double bevelWidth = 28.0,
    double saturation = 1.24,
    double magnification = 0.0,
    EdgeInsets viewInsets = EdgeInsets.zero,
    Size viewportSize = Size.zero,
    double positionToken = 0.0,
  }) {
    return _MorphLiquidGlassFilterConfig(
      shader: shader,
      targetKey: targetKey,
      devicePixelRatio: devicePixelRatio,
      isCircle: isCircle,
      borderRadiusLogical: borderRadiusLogical,
      refraction: refraction,
      dispersion: dispersion,
      rimIntensity: rimIntensity,
      isRtl: isRtl,
      isDark: isDark,
      useSuperellipse: useSuperellipse,
      blurRadius: blurRadius,
      bevelWidth: bevelWidth,
      saturation: saturation,
      magnification: magnification,
      viewInsets: viewInsets,
      viewportSize: viewportSize,
      positionToken: positionToken,
    );
  }

  /// Creates the single-pass liquid glass [ui.ImageFilter] without wrapping it
  /// in an outer blur composition so `u_size` matches the exact widget bounds.
  static ui.ImageFilter buildFilter({
    required ui.FragmentShader shader,
  }) {
    final override = debugFilterBuilderOverride;
    if (override != null) {
      return override(shader);
    }
    return ui.ImageFilter.shader(
      shader,
      filterQuality: FilterQuality.medium,
    );
  }

  /// Backwards-compatible alias delegating to [buildFilter].
  ///
  /// The internal soft frost now runs inside `liquid_glass.frag` to avoid
  /// Impeller coverage expansion hiding the refractive bevel outside the clip.
  static ui.ImageFilter buildComposedFilter({
    required ui.FragmentShader shader,
    required double blurSigma,
  }) {
    return buildFilter(shader: shader);
  }

  /// Resets cached shader state for deterministic unit/widget tests.
  @visibleForTesting
  static void debugReset() {
    debugIsSupportedOverride = null;
    debugFilterBuilderOverride = null;
    debugOnConfigureWidgetRect = null;
    _program = null;
    _pending = null;
    _loadFailed = false;
  }
}

class _MorphLiquidGlassFilterConfig implements ImageFilterConfig {
  const _MorphLiquidGlassFilterConfig({
    required this.shader,
    required this.targetKey,
    required this.devicePixelRatio,
    required this.isCircle,
    required this.borderRadiusLogical,
    required this.refraction,
    required this.dispersion,
    required this.rimIntensity,
    required this.isRtl,
    required this.isDark,
    required this.useSuperellipse,
    required this.blurRadius,
    required this.bevelWidth,
    required this.saturation,
    required this.magnification,
    required this.viewInsets,
    required this.viewportSize,
    required this.positionToken,
  });

  final ui.FragmentShader shader;
  final GlobalKey targetKey;
  final double devicePixelRatio;
  final bool isCircle;
  final double borderRadiusLogical;
  final double refraction;
  final double dispersion;
  final double rimIntensity;
  final bool isRtl;
  final bool isDark;
  final bool useSuperellipse;
  final double blurRadius;
  final double bevelWidth;
  final double saturation;
  final double magnification;
  final EdgeInsets viewInsets;
  final Size viewportSize;
  final double positionToken;

  @override
  ui.ImageFilter? get filter => null;

  @override
  String get debugShortDescription => 'morphLiquidGlassShader';

  ui.ImageFilter resolveForPhysicalRect(Rect physicalRect, Size localSize) {
    final double cornerRatio;
    if (isCircle) {
      cornerRatio = 0.5;
    } else {
      final minSide = math.min(localSize.width, localSize.height);
      cornerRatio = minSide > 0
          ? (borderRadiusLogical / minSide).clamp(0.0, 0.5)
          : 0.5;
    }

    MorphLiquidGlassShader.configureShader(
      shader,
      cornerRatio: cornerRatio,
      refraction: refraction,
      dispersion: dispersion,
      rimIntensity: rimIntensity,
      isRtl: isRtl,
      isDark: isDark,
      useSuperellipse: useSuperellipse,
      blurRadius: blurRadius,
      bevelWidth: bevelWidth,
      widgetRect: physicalRect,
      saturation: saturation,
      magnification: magnification,
    );
    return MorphLiquidGlassShader.buildFilter(shader: shader);
  }

  @override
  ui.ImageFilter resolve(ImageFilterContext context) {
    final ro = targetKey.currentContext?.findRenderObject();
    final Rect logicalRect;
    if (ro is RenderBox && ro.hasSize && ro.attached) {
      logicalRect = MatrixUtils.transformRect(
        ro.getTransformTo(null),
        Offset.zero & ro.size,
      );
    } else {
      logicalRect = context.bounds;
    }

    final physicalRect = Rect.fromLTWH(
      logicalRect.left * devicePixelRatio,
      logicalRect.top * devicePixelRatio,
      logicalRect.width * devicePixelRatio,
      logicalRect.height * devicePixelRatio,
    );

    return resolveForPhysicalRect(physicalRect, context.bounds.size);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _MorphLiquidGlassFilterConfig &&
        other.shader == shader &&
        other.targetKey == targetKey &&
        other.devicePixelRatio == devicePixelRatio &&
        other.isCircle == isCircle &&
        other.borderRadiusLogical == borderRadiusLogical &&
        other.refraction == refraction &&
        other.dispersion == dispersion &&
        other.rimIntensity == rimIntensity &&
        other.isRtl == isRtl &&
        other.isDark == isDark &&
        other.useSuperellipse == useSuperellipse &&
        other.blurRadius == blurRadius &&
        other.bevelWidth == bevelWidth &&
        other.saturation == saturation &&
        other.magnification == magnification &&
        other.viewInsets == viewInsets &&
        other.viewportSize == viewportSize &&
        other.positionToken == positionToken;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        shader,
        targetKey,
        devicePixelRatio,
        isCircle,
        borderRadiusLogical,
        refraction,
        dispersion,
        rimIntensity,
        isRtl,
        isDark,
        useSuperellipse,
        blurRadius,
        bevelWidth,
        saturation,
        magnification,
        viewInsets,
        viewportSize,
        positionToken,
      ]);
}

/// Keeps a child [BackdropFilter]'s liquid-glass shader `u_rect` uniform
/// synchronized at **compositor (`addToScene`) time** across ancestor
/// compositor-only transforms such as route parallax transitions,
/// [AnimatedSlide], [SlideTransition], and scroll offsets beneath cached
/// [RepaintBoundary] layers.
class MorphLiquidGlassLayerSync extends SingleChildRenderObjectWidget {
  const MorphLiquidGlassLayerSync({
    super.key,
    required this.enabled,
    required this.filterConfig,
    required super.child,
  });

  final bool enabled;
  final ImageFilterConfig? filterConfig;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderMorphLiquidGlassLayerSync(
      enabled: enabled,
      filterConfig: filterConfig,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    final ro = renderObject as _RenderMorphLiquidGlassLayerSync;
    ro
      ..enabled = enabled
      ..filterConfig = filterConfig;
  }
}

class _RenderMorphLiquidGlassLayerSync extends RenderProxyBox {
  _RenderMorphLiquidGlassLayerSync({
    required this._enabled,
    required ImageFilterConfig? filterConfig,
  }) : _filterConfig = filterConfig is _MorphLiquidGlassFilterConfig
            ? filterConfig
            : null;

  bool _enabled;
  set enabled(bool value) {
    if (_enabled == value) {
      return;
    }
    _enabled = value;
    if (!_enabled) {
      layer?.clearConfig();
    }
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  _MorphLiquidGlassFilterConfig? _filterConfig;
  set filterConfig(ImageFilterConfig? value) {
    final next = value is _MorphLiquidGlassFilterConfig ? value : null;
    if (_filterConfig == next) {
      return;
    }
    _filterConfig = next;
    if (_filterConfig == null) {
      layer?.clearConfig();
    }
    markNeedsPaint();
  }

  @override
  _MorphLiquidGlassSyncLayer? get layer =>
      super.layer as _MorphLiquidGlassSyncLayer?;

  @override
  bool get alwaysNeedsCompositing =>
      _enabled && _filterConfig != null && child != null;

  @override
  void detach() {
    layer?.clearConfig();
    super.detach();
  }

  @override
  void dispose() {
    layer?.clearConfig();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final config = _filterConfig;
    if (!_enabled || config == null || child == null) {
      layer?.clearConfig();
      layer = null;
      super.paint(context, offset);
      return;
    }

    final syncLayer = layer ??= _MorphLiquidGlassSyncLayer();
    final localBounds = offset & size;
    final logicalGlobalRect = MatrixUtils.transformRect(
      getTransformTo(null),
      Offset.zero & size,
    );
    final dpr = config.devicePixelRatio;
    final paintedPhysicalRect = Rect.fromLTWH(
      logicalGlobalRect.left * dpr,
      logicalGlobalRect.top * dpr,
      logicalGlobalRect.width * dpr,
      logicalGlobalRect.height * dpr,
    );
    syncLayer.updateFromPaint(
      localBounds: localBounds,
      config: config,
      paintedPhysicalRect: paintedPhysicalRect,
    );
    context.pushLayer(syncLayer, super.paint, offset);
  }
}

class _MorphLiquidGlassSyncLayer extends ContainerLayer {
  Rect? _localBounds;
  _MorphLiquidGlassFilterConfig? _config;
  Rect? _syncedPhysicalRect;

  void updateFromPaint({
    required Rect localBounds,
    required _MorphLiquidGlassFilterConfig config,
    required Rect paintedPhysicalRect,
  }) {
    _localBounds = localBounds;
    _config = config;
    _syncedPhysicalRect = paintedPhysicalRect;
  }

  void clearConfig() {
    _localBounds = null;
    _config = null;
    _syncedPhysicalRect = null;
  }

  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final config = _config;
    final localBounds = _localBounds;
    if (attached &&
        parent != null &&
        config != null &&
        localBounds != null &&
        !localBounds.isEmpty) {
      Layer? childLayer = firstChild;
      BackdropFilterLayer? backdropLayer;
      while (childLayer != null) {
        if (childLayer is BackdropFilterLayer) {
          backdropLayer = childLayer;
          break;
        }
        childLayer = childLayer.nextSibling;
      }

      if (backdropLayer != null) {
        final layers = <ContainerLayer>[this];
        ContainerLayer? ancestor = parent;
        while (ancestor != null) {
          layers.add(ancestor);
          ancestor = ancestor.parent;
        }
        final transform = Matrix4.identity();
        for (int i = layers.length - 1; i > 0; i -= 1) {
          layers[i].applyTransform(layers[i - 1], transform);
        }
        final physicalRect = MatrixUtils.transformRect(transform, localBounds);
        if (physicalRect.isFinite &&
            !_rectsClose(physicalRect, _syncedPhysicalRect)) {
          backdropLayer.filter =
              config.resolveForPhysicalRect(physicalRect, localBounds.size);
          _syncedPhysicalRect = physicalRect;
        }
      }
    }
    addChildrenToScene(builder);
  }

  static bool _rectsClose(Rect a, Rect? b) {
    if (b == null) {
      return false;
    }
    const eps = 0.05;
    return (a.left - b.left).abs() <= eps &&
        (a.top - b.top).abs() <= eps &&
        (a.width - b.width).abs() <= eps &&
        (a.height - b.height).abs() <= eps;
  }
}

class _ShaderReadyNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
