import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_surface_geometry.dart';
import '../foundation/morph_theme.dart';

/// Calibrated optical defaults for compact floating composer trays.
const double _kTrayShaderBevelWidth = 10.0;
const double _kTrayShaderRefraction = 5.0;
const double _kTrayShaderBlurRadius = 3.0;
const double _kTrayShaderDispersion = 0.45;
const double _kTrayShaderRimIntensity = 0.36;
const double _kTrayShaderSaturation = 1.18;

/// Bottom-anchored floating tray container designed to sit directly above
/// [MorphFloatingComposer] and grow upward without shifting the composer.
///
/// Supports a scrollable upper [child] area (for live previews, suggestions,
/// or error banners) paired with an optional bottom-pinned [footer] toolbar
/// (for quick operators, tag toggles, or date pills).
///
/// Wraps its contents in [ExcludeFocus] (when [preventFocusSteal] is `true`)
/// and a shared [TapRegion] (using [tapRegionGroupId]) so interacting with
/// tray buttons never drops focus from the paired input field.
class MorphComposerTray extends StatelessWidget {
  const MorphComposerTray({
    super.key,
    this.child,
    this.footer,
    this.visible = true,
    this.maxHeight,
    this.maxHeightFactor = 0.55,
    this.scrollable = true,
    this.padding,
    this.footerPadding,
    this.showFooterDivider = true,
    this.borderRadius,
    this.backgroundColor,
    this.tapRegionGroupId,
    this.preventFocusSteal = true,
    this.animateSize = true,
    this.useGlass = false,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.useBackdropGroup = true,
    this.semanticLabel,
  }) : assert(
          maxHeightFactor > 0 && maxHeightFactor <= 1.0,
          'maxHeightFactor must be in (0.0, 1.0].',
        );

  /// Optional upper dynamic area that grows upward and scrolls when bounded.
  final Widget? child;

  /// Optional toolbar pinned at the bottom of the tray directly above the
  /// composer capsule.
  final Widget? footer;

  /// Whether the tray is currently shown (drives standalone slide/fade
  /// transitions when used outside `AdaptiveMorphNavScaffold`).
  final bool visible;

  /// Explicit maximum height in logical pixels overriding [maxHeightFactor].
  final double? maxHeight;

  /// Fraction of the available non-keyboard viewport height allocated to the
  /// tray when [maxHeight] is `null`. Defaults to `0.55`.
  final double maxHeightFactor;

  /// Whether [child] is wrapped in a vertical [SingleChildScrollView].
  final bool scrollable;

  /// Optional padding applied inside the upper [child] area.
  final EdgeInsetsGeometry? padding;

  /// Optional padding applied around [footer].
  final EdgeInsetsGeometry? footerPadding;

  /// Whether to render a subtle hairline divider between [child] and [footer].
  final bool showFooterDivider;

  /// Optional corner radius override. Defaults to `20.0` in Cupertino mode
  /// and `20.0` in Material 3 mode.
  final BorderRadius? borderRadius;

  /// Optional surface background tint/fill override.
  final Color? backgroundColor;

  /// Shared [TapRegion] group identifier matching the paired
  /// [MorphFloatingComposer]. Defaults to [EditableText].
  final Object? tapRegionGroupId;

  /// Prevents interactive widgets inside the tray from stealing keyboard focus
  /// away from the paired composer. Defaults to `true`.
  final bool preventFocusSteal;

  /// Smoothly animates height changes upward from the bottom edge.
  final bool animateSize;

  /// Whether Cupertino mode renders a frosted/refractive [MorphGlassSurface].
  /// Defaults to `false` (matching `MorphAlertDialog` and `MorphBottomSheet`)
  /// so content-heavy trays render as crisp opaque Cupertino superellipse cards
  /// with a hairline rim, soft drop shadow, and zero [BackdropFilter].
  final bool useGlass;

  /// Optional design style overriding [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect used when [useGlass] is `true`.
  /// Defaults to [MorphGlassEffect.blur] (frosted blur, `blurSigma ?? 14.0`,
  /// with vibrancy boost) rather than inheriting [MorphThemeData.glassEffect]
  /// so dense text stays legible unless [MorphGlassEffect.shader] is explicitly
  /// requested.
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma overriding [MorphThemeData.blurSigma].
  final double? blurSigma;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Whether Cupertino glass mode joins an ancestor [BackdropGroup].
  final bool useBackdropGroup;

  /// Optional accessibility label for the tray container.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (child == null && footer == null) {
      return const SizedBox.shrink();
    }

    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveUseSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveRadius = borderRadius ?? BorderRadius.circular(20.0);
    final effectiveGroupId = tapRegionGroupId ?? EditableText;
    final mq = MediaQuery.of(context);
    final screenHeight = mq.size.height;
    final availableHeight =
        (screenHeight - mq.viewInsets.bottom - mq.viewPadding.top)
            .clamp(120.0, screenHeight);
    final targetMax =
        maxHeight ?? (availableHeight * maxHeightFactor.clamp(0.15, 0.90));

    final hairline = morphTheme.hairlineWidth;
    final dividerColor = isCupertino
        ? (isDark
            ? MorphThemePresets.cupertinoDarkSeparator.withValues(alpha: 0.70)
            : MorphThemePresets.cupertinoLightSeparator.withValues(alpha: 0.70))
        : cs.outlineVariant.withValues(alpha: 0.55);

    Widget buildColumn(double effectiveMaxHeight) {
      final Widget? bodySection;
      if (child == null) {
        bodySection = null;
      } else if (scrollable) {
        bodySection = Flexible(
          child: SingleChildScrollView(
            padding: padding,
            child: child,
          ),
        );
      } else {
        bodySection = Flexible(
          child: padding != null ? Padding(padding: padding!, child: child) : child!,
        );
      }

      final Widget? footerSection = footer == null
          ? null
          : (footerPadding != null
              ? Padding(padding: footerPadding!, child: footer)
              : footer!);

      final column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ?bodySection,
          if (bodySection != null && footerSection != null && showFooterDivider)
            Divider(
              height: hairline,
              thickness: hairline,
              color: dividerColor,
            ),
          ?footerSection,
        ],
      );

      final Widget sized = animateSize && !disableAnimations
          ? AnimatedSize(
              alignment: Alignment.bottomCenter,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: column,
            )
          : column;

      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: effectiveMaxHeight),
        child: sized,
      );
    }

    Widget wrapSurface(Widget content) {
      final transparentContent = Material(
        type: MaterialType.transparency,
        child: content,
      );

      if (!isCupertino) {
        return Material(
          color: backgroundColor ?? cs.surfaceContainerHigh,
          elevation: 3.0,
          shadowColor: cs.shadow.withValues(alpha: isDark ? 0.36 : 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: effectiveRadius,
            side: BorderSide(
              color: cs.outlineVariant.withValues(alpha: 0.55),
              width: hairline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: transparentContent,
        );
      }

      final shadows = <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.10),
          blurRadius: 20.0,
          offset: const Offset(0, 6),
        ),
      ];

      if (!useGlass) {
        final textDirection = Directionality.of(context);
        final isRtl = textDirection == TextDirection.rtl;
        final solidColor = backgroundColor ??
            (isDark
                ? MorphThemePresets.cupertinoDarkSurface
                : MorphThemePresets.cupertinoLightSurface);
        final rimColor = Colors.white.withValues(alpha: isDark ? 0.14 : 0.72);
        final Widget filled = DecoratedBox(
          decoration: effectiveUseSuperellipse
              ? ShapeDecoration(
                  color: solidColor,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: effectiveRadius,
                  ),
                )
              : BoxDecoration(
                  color: solidColor,
                  borderRadius: effectiveRadius,
                ),
          child: CustomPaint(
            foregroundPainter: MorphGlassRimPainter(
              isCircle: false,
              useSuperellipse: effectiveUseSuperellipse,
              borderRadius: effectiveRadius,
              textDirection: textDirection,
              isRtl: isRtl,
              isDark: isDark,
              drawOuterContour: !isDark,
              rimColor: rimColor,
              rimWidth: hairline,
            ),
            child: transparentContent,
          ),
        );

        final clipped = effectiveUseSuperellipse
            ? ClipRSuperellipse(borderRadius: effectiveRadius, child: filled)
            : ClipRRect(borderRadius: effectiveRadius, child: filled);

        return CustomPaint(
          painter: MorphHollowShadowPainter(
            shadows: shadows,
            isCircle: false,
            useSuperellipse: effectiveUseSuperellipse,
            borderRadius: effectiveRadius,
            textDirection: textDirection,
          ),
          child: clipped,
        );
      }

      final effectiveEffect = glassEffect ?? MorphGlassEffect.blur;
      final isShader = effectiveEffect == MorphGlassEffect.shader;
      final List<Color> gradientColors;
      if (backgroundColor != null) {
        final bg = backgroundColor!;
        gradientColors = <Color>[
          bg,
          bg.withValues(alpha: (bg.a * 0.86).clamp(0.0, 1.0)),
        ];
      } else if (isShader) {
        gradientColors = isDark
            ? <Color>[
                const Color(0xFF2C2C2E).withValues(alpha: 0.74),
                const Color(0xFF1C1C1E).withValues(alpha: 0.62),
              ]
            : <Color>[
                Colors.white.withValues(alpha: 0.72),
                Colors.white.withValues(alpha: 0.60),
              ];
      } else {
        gradientColors = isDark
            ? <Color>[
                const Color(0xFF2C2C2E).withValues(alpha: 0.64),
                const Color(0xFF1C1C1E).withValues(alpha: 0.52),
              ]
            : <Color>[
                Colors.white.withValues(alpha: 0.62),
                Colors.white.withValues(alpha: 0.50),
              ];
      }

      return MorphGlassSurface(
        style: style,
        glassEffect: effectiveEffect,
        blurSigma: blurSigma ?? 14.0,
        useSuperellipse: effectiveUseSuperellipse,
        useBackdropGroup: useBackdropGroup,
        borderRadius: effectiveRadius,
        shaderBevelWidth: _kTrayShaderBevelWidth,
        shaderRefraction: _kTrayShaderRefraction,
        shaderBlurRadius: _kTrayShaderBlurRadius,
        shaderDispersion: _kTrayShaderDispersion,
        shaderRimIntensity: _kTrayShaderRimIntensity,
        shaderSaturation: _kTrayShaderSaturation,
        cupertinoGradientColors: gradientColors,
        cupertinoBorderColor:
            Colors.white.withValues(alpha: isDark ? 0.20 : 0.78),
        cupertinoBorderWidth: 0.85,
        cupertinoShadows: shadows,
        child: transparentContent,
      );
    }

    Widget result = LayoutBuilder(
      builder: (context, constraints) {
        final effectiveMaxHeight = constraints.maxHeight.isFinite
            ? math.min(targetMax, constraints.maxHeight)
            : targetMax;
        return wrapSurface(buildColumn(effectiveMaxHeight));
      },
    );

    if (semanticLabel != null) {
      result = Semantics(
        label: semanticLabel,
        container: true,
        child: result,
      );
    }

    result = TapRegion(
      groupId: effectiveGroupId,
      child: ExcludeFocus(
        excluding: preventFocusSteal,
        child: result,
      ),
    );

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.08),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: result,
        ),
      ),
    );
  }
}
