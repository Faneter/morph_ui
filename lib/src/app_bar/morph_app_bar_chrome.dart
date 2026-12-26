import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_liquid_glass_shader.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Default outer height/diameter for floating `MorphAppBar` glass islands.
const double kMorphAppBarIslandSize = 44.0;

/// Default horizontal gap between adjacent floating `MorphAppBar` islands.
const double kMorphAppBarIslandGap = 8.0;

/// Default horizontal safe margin for floating `MorphAppBar` rows.
const double kMorphAppBarEdgePadding = 16.0;

/// Calibrated 44dp optical defaults derived in `tool/floating_app_bar_lab.html`.
const double kMorphAppBarShaderBevelWidth = 9.0;
const double kMorphAppBarShaderRefraction = 5.5;
const double kMorphAppBarShaderBlurRadius = 2.5;
const double kMorphAppBarShaderDispersion = 0.50;
const double kMorphAppBarShaderRimIntensity = 0.40;
const double kMorphAppBarShaderSaturation = 1.20;

/// Marker interface for widgets that render their own floating chrome surface
/// inside `MorphAppBar`, preventing double-glass wrapping.
abstract interface class MorphAppBarChromeItem implements Widget {}

/// Internal inherited scope distributing floating AppBar optical parameters and
/// grouping context to [MorphAppBarButton], [MorphAppBarGroup],
/// [MorphAppBarIsland], and `MorphAppBarTitleButton`.
class MorphAppBarChromeScope extends InheritedWidget {
  const MorphAppBarChromeScope({
    super.key,
    required this.isFloatingCupertino,
    this.inGroup = false,
    this.islandSize = kMorphAppBarIslandSize,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.shaderRefraction = kMorphAppBarShaderRefraction,
    this.shaderBevelWidth = kMorphAppBarShaderBevelWidth,
    this.shaderBlurRadius = kMorphAppBarShaderBlurRadius,
    this.shaderDispersion = kMorphAppBarShaderDispersion,
    this.shaderRimIntensity = kMorphAppBarShaderRimIntensity,
    this.shaderSaturation = kMorphAppBarShaderSaturation,
    this.foregroundColor,
    required super.child,
  });

  final bool isFloatingCupertino;
  final bool inGroup;
  final double islandSize;
  final MorphUiStyle? style;
  final MorphGlassEffect? glassEffect;
  final double? blurSigma;
  final bool? useSuperellipse;
  final double shaderRefraction;
  final double shaderBevelWidth;
  final double shaderBlurRadius;
  final double shaderDispersion;
  final double shaderRimIntensity;
  final double shaderSaturation;
  final Color? foregroundColor;

  static MorphAppBarChromeScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MorphAppBarChromeScope>();
  }

  @override
  bool updateShouldNotify(covariant MorphAppBarChromeScope oldWidget) {
    return oldWidget.isFloatingCupertino != isFloatingCupertino ||
        oldWidget.inGroup != inGroup ||
        oldWidget.islandSize != islandSize ||
        oldWidget.style != style ||
        oldWidget.glassEffect != glassEffect ||
        oldWidget.blurSigma != blurSigma ||
        oldWidget.useSuperellipse != useSuperellipse ||
        oldWidget.shaderRefraction != shaderRefraction ||
        oldWidget.shaderBevelWidth != shaderBevelWidth ||
        oldWidget.shaderBlurRadius != shaderBlurRadius ||
        oldWidget.shaderDispersion != shaderDispersion ||
        oldWidget.shaderRimIntensity != shaderRimIntensity ||
        oldWidget.shaderSaturation != shaderSaturation ||
        oldWidget.foregroundColor != foregroundColor;
  }
}

/// Builds a neutral frosted/refractive [MorphGlassSurface] tuned for 44dp
/// floating top-bar chrome.
Widget buildMorphAppBarGlassSurface({
  required BuildContext context,
  required Widget child,
  bool isCircle = false,
  Color? backgroundColor,
  MorphUiStyle? style,
  MorphGlassEffect? glassEffect,
  double? blurSigma,
  bool? useSuperellipse,
  double? shaderRefraction,
  double? shaderBevelWidth,
  double? shaderBlurRadius,
  double? shaderDispersion,
  double? shaderRimIntensity,
  double? shaderSaturation,
}) {
  final scope = MorphAppBarChromeScope.maybeOf(context);
  final morphTheme = MorphThemeData.of(context);
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final effectiveStyle = style ?? scope?.style;
  final effectiveEffect =
      glassEffect ?? scope?.glassEffect ?? morphTheme.glassEffect;
  final effectiveUseSuperellipse =
      useSuperellipse ?? scope?.useSuperellipse ?? morphTheme.useSuperellipse;
  final usingLiquidShader = effectiveEffect == MorphGlassEffect.shader &&
      MorphLiquidGlassShader.isSupported &&
      MorphLiquidGlassShader.isLoaded;

  final List<Color> gradientColors;
  if (backgroundColor != null) {
    gradientColors = <Color>[
      backgroundColor,
      backgroundColor.withValues(
        alpha: (backgroundColor.a * 0.78).clamp(0.0, 1.0),
      ),
    ];
  } else if (usingLiquidShader) {
    gradientColors = isDark
        ? <Color>[
            const Color(0xFF2C2C2E).withValues(alpha: 0.38),
            const Color(0xFF1C1C1E).withValues(alpha: 0.26),
          ]
        : <Color>[
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.16),
          ];
  } else {
    gradientColors = isDark
        ? <Color>[
            const Color(0xFF2C2C2E).withValues(alpha: 0.50),
            const Color(0xFF1C1C1E).withValues(alpha: 0.34),
          ]
        : <Color>[
            Colors.white.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0.26),
          ];
  }

  final borderColor = Colors.white.withValues(alpha: isDark ? 0.22 : 0.78);
  final shadows = <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
      blurRadius: isCircle ? 16 : 18,
      offset: Offset(0, isCircle ? 5 : 6),
    ),
  ];

  return MorphGlassSurface(
    style: effectiveStyle ?? MorphUiStyle.cupertino,
    glassEffect: effectiveEffect,
    isCircle: isCircle,
    blurSigma: blurSigma ?? scope?.blurSigma,
    useSuperellipse: isCircle ? false : effectiveUseSuperellipse,
    borderRadius: isCircle ? null : BorderRadius.circular(morphTheme.pillRadius),
    shaderRefraction:
        shaderRefraction ?? scope?.shaderRefraction ?? kMorphAppBarShaderRefraction,
    shaderBevelWidth:
        shaderBevelWidth ?? scope?.shaderBevelWidth ?? kMorphAppBarShaderBevelWidth,
    shaderBlurRadius:
        shaderBlurRadius ?? scope?.shaderBlurRadius ?? kMorphAppBarShaderBlurRadius,
    shaderDispersion:
        shaderDispersion ?? scope?.shaderDispersion ?? kMorphAppBarShaderDispersion,
    shaderRimIntensity: shaderRimIntensity ??
        scope?.shaderRimIntensity ??
        kMorphAppBarShaderRimIntensity,
    shaderSaturation:
        shaderSaturation ?? scope?.shaderSaturation ?? kMorphAppBarShaderSaturation,
    cupertinoGradientColors: gradientColors,
    cupertinoBorderColor: borderColor,
    cupertinoBorderWidth: 0.85,
    cupertinoShadows: shadows,
    child: child,
  );
}

/// Wraps an arbitrary widget in a floating 44dp liquid-glass island in
/// Cupertino floating `MorphAppBar` mode, or renders it cleanly without blur
/// in Material 3 and classic Cupertino bars.
class MorphAppBarIsland extends StatelessWidget implements MorphAppBarChromeItem {
  const MorphAppBarIsland({
    super.key,
    required this.child,
    this.isCircle = false,
    this.height,
    this.minWidth,
    this.padding,
    this.onTap,
    this.tooltip,
    this.semanticLabel,
    this.backgroundColor,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Content displayed inside the island.
  final Widget child;

  /// Renders a circular `height × height` glass orb instead of a capsule.
  final bool isCircle;

  /// Outer height (and diameter when [isCircle] is `true`). Defaults to
  /// `kMorphAppBarIslandSize` (`44.0`).
  final double? height;

  /// Optional minimum width for capsule islands.
  final double? minWidth;

  /// Inner padding around [child].
  final EdgeInsetsGeometry? padding;

  /// Optional tap callback making the whole island interactive.
  final VoidCallback? onTap;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip].
  final String? semanticLabel;

  /// Optional tint/fill color override.
  final Color? backgroundColor;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface].
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma override forwarded to [MorphGlassSurface].
  final double? blurSigma;

  /// Optional superellipse corner override forwarded to [MorphGlassSurface].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  void _handleMaterialTap(bool hapticsEnabled) {
    final cb = onTap;
    if (cb == null) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    cb();
  }

  @override
  Widget build(BuildContext context) {
    final scope = MorphAppBarChromeScope.maybeOf(context);
    final morphTheme = MorphThemeData.of(context);
    final effectiveStyle = style ?? scope?.style;
    final isCupertino = isMorphCupertino(context, override: effectiveStyle);
    final inClassicBar = scope != null && !scope.isFloatingCupertino;
    final useFloatingGlass = isCupertino && !inClassicBar;
    final effectiveHeight = height ?? scope?.islandSize ?? kMorphAppBarIslandSize;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final effectivePadding = padding ??
        (isCircle
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 10));

    final Widget padded = Padding(padding: effectivePadding, child: child);

    Widget result;
    if (useFloatingGlass) {
      final sized = SizedBox(
        width: isCircle ? effectiveHeight : null,
        height: effectiveHeight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: isCircle ? effectiveHeight : (minWidth ?? effectiveHeight),
            minHeight: effectiveHeight,
          ),
          child: buildMorphAppBarGlassSurface(
            context: context,
            isCircle: isCircle,
            backgroundColor: backgroundColor,
            style: effectiveStyle,
            glassEffect: glassEffect,
            blurSigma: blurSigma,
            useSuperellipse: useSuperellipse,
            child: Material(
              type: MaterialType.transparency,
              child: Center(widthFactor: isCircle ? null : 1.0, child: padded),
            ),
          ),
        ),
      );
      result = onTap != null
          ? MorphPressableScale(
              enabled: true,
              enableHaptics: hapticsEnabled,
              onPressed: onTap,
              child: sized,
            )
          : sized;
    } else {
      final shape = isCircle ? const CircleBorder() : const StadiumBorder();
      final body = Material(
        type: backgroundColor == null
            ? MaterialType.transparency
            : MaterialType.canvas,
        color: backgroundColor ?? Colors.transparent,
        shape: shape,
        clipBehavior: backgroundColor == null ? Clip.none : Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                customBorder: shape,
                onTap: () => _handleMaterialTap(hapticsEnabled),
                child: Center(
                  widthFactor: isCircle ? null : 1.0,
                  heightFactor: isCircle ? null : 1.0,
                  child: padded,
                ),
              )
            : Center(
                widthFactor: isCircle ? null : 1.0,
                heightFactor: isCircle ? null : 1.0,
                child: padded,
              ),
      );
      result = isCircle
          ? SizedBox.square(dimension: effectiveHeight, child: body)
          : ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: minWidth ?? 0.0,
                minHeight: effectiveHeight,
              ),
              child: body,
            );
    }

    if (onTap != null || semanticLabel != null) {
      result = Semantics(
        button: onTap != null,
        enabled: onTap != null,
        label: semanticLabel ?? tooltip,
        child: result,
      );
    }
    if (tooltip != null && tooltip!.isNotEmpty) {
      result = Tooltip(message: tooltip!, child: result);
    }
    return result;
  }
}

/// Dual-style action button tailored for `MorphAppBar`.
///
/// - In Cupertino floating mode: renders a 44dp circular liquid-glass orb for
///   icon-only buttons, a 44dp capsule glass island for icon+label pills, or an
///   unboxed item when nested inside [MorphAppBarGroup].
/// - In Material 3 or classic Cupertino mode: renders a standard `IconButton`
///   or compact tonal capsule with zero `BackdropFilter`.
class MorphAppBarButton extends StatelessWidget implements MorphAppBarChromeItem {
  const MorphAppBarButton({
    super.key,
    this.icon,
    this.label,
    this.child,
    required this.onPressed,
    this.foregroundColor,
    this.backgroundColor,
    this.iconSize,
    this.tooltip,
    this.semanticLabel,
    this.enabled = true,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.enableHaptics,
  }) : assert(
          icon != null || label != null || child != null,
          'At least one of icon, label, or child must be provided.',
        );

  /// Creates an icon-only button rendered as a 44dp circular glass orb in
  /// Cupertino floating mode.
  const MorphAppBarButton.icon({
    super.key,
    required IconData this.icon,
    required this.onPressed,
    this.foregroundColor,
    this.backgroundColor,
    this.iconSize,
    this.tooltip,
    this.semanticLabel,
    this.enabled = true,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.enableHaptics,
  })  : label = null,
        child = null;

  /// Creates a pill button (such as `✦ 升级`) rendered as a 44dp capsule glass
  /// island in Cupertino floating mode.
  const MorphAppBarButton.pill({
    super.key,
    this.icon,
    required String this.label,
    required this.onPressed,
    this.foregroundColor,
    this.backgroundColor,
    this.iconSize,
    this.tooltip,
    this.semanticLabel,
    this.enabled = true,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.enableHaptics,
  }) : child = null;

  /// Optional icon glyph.
  final IconData? icon;

  /// Optional text label. When non-null, renders as a capsule pill button.
  final String? label;

  /// Optional custom widget replacing [icon].
  final Widget? child;

  /// Callback invoked on tap. Passing `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional foreground color for icon and label.
  final Color? foregroundColor;

  /// Optional background tint/fill override.
  final Color? backgroundColor;

  /// Optional icon size override.
  final double? iconSize;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip] and [label].
  final String? semanticLabel;

  /// Whether interaction is enabled.
  final bool enabled;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface].
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma override forwarded to [MorphGlassSurface].
  final double? blurSigma;

  /// Optional superellipse corner override forwarded to [MorphGlassSurface].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  /// Whether the button can currently be activated.
  bool get isInteractive => enabled && onPressed != null;

  void _handleMaterialTap(bool hapticsEnabled) {
    if (!isInteractive) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scope = MorphAppBarChromeScope.maybeOf(context);
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final effectiveStyle = style ?? scope?.style;
    final isCupertino = isMorphCupertino(context, override: effectiveStyle);
    final inClassicBar = scope != null && !scope.isFloatingCupertino;
    final inGroup = scope?.inGroup ?? false;
    final islandSize = scope?.islandSize ?? kMorphAppBarIslandSize;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final interactive = isInteractive;
    final isPill = label != null;

    final baseFg = foregroundColor ??
        scope?.foregroundColor ??
        IconTheme.of(context).color ??
        cs.onSurface;
    final effectiveFg =
        interactive ? baseFg : baseFg.withValues(alpha: 0.38);
    final effectiveIconSize = iconSize ?? (isPill ? 18.0 : 21.0);

    final Widget? glyph = child ??
        (icon != null
            ? Icon(icon, size: effectiveIconSize, color: effectiveFg)
            : null);

    Widget buildContent({required EdgeInsetsGeometry pillPadding}) {
      if (!isPill) {
        return Center(child: glyph ?? const SizedBox.shrink());
      }
      final labelWidget = Text(
        label!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        style: TextStyle(
          fontFamily: theme.textTheme.labelLarge?.fontFamily,
          fontSize: 15.0,
          fontWeight: FontWeight.w600,
          color: effectiveFg,
        ),
      );
      final hideLabelSemantics =
          semanticLabel != null || (tooltip != null && tooltip!.isNotEmpty);
      return Padding(
        padding: pillPadding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (glyph != null) ...<Widget>[
              glyph,
              const SizedBox(width: 6),
            ],
            Flexible(
              child: hideLabelSemantics
                  ? ExcludeSemantics(child: labelWidget)
                  : labelWidget,
            ),
          ],
        ),
      );
    }

    final effectiveLabel = semanticLabel ?? tooltip ?? label;

    // Nested inside a shared Cupertino MorphAppBarGroup capsule: unboxed.
    if (isCupertino && !inClassicBar && inGroup) {
      final inner = SizedBox(
        width: isPill ? null : 40.0,
        height: islandSize,
        child: buildContent(
          pillPadding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      );
      Widget result = MorphPressableScale(
        pressedScale: 0.90,
        enabled: interactive,
        enableHaptics: hapticsEnabled,
        onPressed: onPressed,
        child: inner,
      );
      result = Semantics(
        button: true,
        enabled: interactive,
        label: effectiveLabel,
        child: result,
      );
      if (tooltip != null && tooltip!.isNotEmpty) {
        result = Tooltip(message: tooltip!, child: result);
      }
      return result;
    }

    // Floating Cupertino island (circular orb or standalone capsule pill).
    if (isCupertino && !inClassicBar) {
      final surface = SizedBox(
        width: isPill ? null : islandSize,
        height: islandSize,
        child: buildMorphAppBarGlassSurface(
          context: context,
          isCircle: !isPill,
          backgroundColor: backgroundColor,
          style: effectiveStyle,
          glassEffect: glassEffect,
          blurSigma: blurSigma,
          useSuperellipse: useSuperellipse,
          child: Material(
            type: MaterialType.transparency,
            child: buildContent(
              pillPadding: const EdgeInsets.symmetric(horizontal: 14),
            ),
          ),
        ),
      );
      Widget result = MorphPressableScale(
        enabled: interactive,
        enableHaptics: hapticsEnabled,
        onPressed: onPressed,
        child: surface,
      );
      result = Semantics(
        button: true,
        enabled: interactive,
        label: effectiveLabel,
        child: result,
      );
      if (tooltip != null && tooltip!.isNotEmpty) {
        result = Tooltip(message: tooltip!, child: result);
      }
      return result;
    }

    // Material 3 or classic Cupertino mode: zero BackdropFilter.
    if (!isPill) {
      final button = IconButton(
        tooltip: tooltip,
        onPressed: interactive ? () => _handleMaterialTap(hapticsEnabled) : null,
        icon: glyph ?? const SizedBox.shrink(),
        color: effectiveFg,
        iconSize: effectiveIconSize,
      );
      if (semanticLabel != null) {
        return Semantics(
          button: true,
          enabled: interactive,
          label: semanticLabel,
          excludeSemantics: true,
          child: button,
        );
      }
      return button;
    }

    final pillBg = backgroundColor ?? cs.surfaceContainerHighest;
    final pillWidget = Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: BorderRadius.circular(morphTheme.pillRadius),
        ),
        child: isCupertino
            ? buildContent(
                pillPadding: const EdgeInsets.symmetric(horizontal: 12),
              )
            : InkWell(
                customBorder: const StadiumBorder(),
                onTap: interactive
                    ? () => _handleMaterialTap(hapticsEnabled)
                    : null,
                child: buildContent(
                  pillPadding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
      ),
    );
    final sizedPill = SizedBox(height: 38.0, child: pillWidget);
    Widget result = isCupertino
        ? MorphPressableScale(
            enabled: interactive,
            enableHaptics: hapticsEnabled,
            onPressed: onPressed,
            child: sizedPill,
          )
        : sizedPill;
    result = Semantics(
      button: true,
      enabled: interactive,
      label: effectiveLabel,
      child: result,
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      result = Tooltip(message: tooltip!, child: result);
    }
    return result;
  }
}

/// Groups multiple `MorphAppBar` action items inside a single shared 44dp
/// liquid-glass capsule in Cupertino floating mode, or a compact horizontal row
/// in Material 3 and classic Cupertino bars.
class MorphAppBarGroup extends StatelessWidget implements MorphAppBarChromeItem {
  const MorphAppBarGroup({
    super.key,
    required this.children,
    this.height,
    this.spacing = 0.0,
    this.padding,
    this.backgroundColor,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
  });

  /// Action items placed inside the shared capsule.
  final List<Widget> children;

  /// Outer height of the shared capsule. Defaults to `kMorphAppBarIslandSize`.
  final double? height;

  /// Horizontal gap inserted between adjacent [children].
  final double spacing;

  /// Inner padding around the row of [children].
  final EdgeInsetsGeometry? padding;

  /// Optional tint/fill color override.
  final Color? backgroundColor;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface].
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma override forwarded to [MorphGlassSurface].
  final double? blurSigma;

  /// Optional superellipse corner override forwarded to [MorphGlassSurface].
  final bool? useSuperellipse;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final scope = MorphAppBarChromeScope.maybeOf(context);
    final effectiveStyle = style ?? scope?.style;
    final isCupertino = isMorphCupertino(context, override: effectiveStyle);
    final inClassicBar = scope != null && !scope.isFloatingCupertino;
    final effectiveHeight = height ?? scope?.islandSize ?? kMorphAppBarIslandSize;

    final spacedChildren = <Widget>[
      for (var i = 0; i < children.length; i++) ...<Widget>[
        children[i],
        if (spacing > 0 && i < children.length - 1) SizedBox(width: spacing),
      ],
    ];

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: spacedChildren,
    );

    if (!isCupertino || inClassicBar) {
      return row;
    }

    final compactIconTheme = IconButtonThemeData(
      style: IconButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: Size(40.0, effectiveHeight),
        fixedSize: Size(40.0, effectiveHeight),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );

    return SizedBox(
      height: effectiveHeight,
      child: buildMorphAppBarGlassSurface(
        context: context,
        isCircle: false,
        backgroundColor: backgroundColor,
        style: effectiveStyle,
        glassEffect: glassEffect,
        blurSigma: blurSigma,
        useSuperellipse: useSuperellipse,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 4),
            child: MorphAppBarChromeScope(
              isFloatingCupertino: true,
              inGroup: true,
              islandSize: effectiveHeight,
              style: effectiveStyle,
              glassEffect: glassEffect ?? scope?.glassEffect,
              blurSigma: blurSigma ?? scope?.blurSigma,
              useSuperellipse: useSuperellipse ?? scope?.useSuperellipse,
              shaderRefraction:
                  scope?.shaderRefraction ?? kMorphAppBarShaderRefraction,
              shaderBevelWidth:
                  scope?.shaderBevelWidth ?? kMorphAppBarShaderBevelWidth,
              shaderBlurRadius:
                  scope?.shaderBlurRadius ?? kMorphAppBarShaderBlurRadius,
              shaderDispersion:
                  scope?.shaderDispersion ?? kMorphAppBarShaderDispersion,
              shaderRimIntensity:
                  scope?.shaderRimIntensity ?? kMorphAppBarShaderRimIntensity,
              shaderSaturation:
                  scope?.shaderSaturation ?? kMorphAppBarShaderSaturation,
              foregroundColor: scope?.foregroundColor,
              child: IconButtonTheme(
                data: compactIconTheme,
                child: row,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
