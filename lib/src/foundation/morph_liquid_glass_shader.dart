import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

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
    _program = null;
    _pending = null;
    _loadFailed = false;
  }
}

class _ShaderReadyNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
