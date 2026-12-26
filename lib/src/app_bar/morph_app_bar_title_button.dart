import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';
import 'morph_app_bar_chrome.dart';

/// Visual layout variant for [MorphAppBarTitleButton].
enum MorphAppBarTitleButtonVariant {
  /// Compact pill trigger suited for dropdown selectors (e.g. month picker).
  capsule,

  /// Lightweight unboxed trigger suited for primary app bar titles with an
  /// optional subtitle (e.g. week picker).
  inline,
}

/// Dual-style dropdown title trigger designed for [MorphAppBar.title].
///
/// Supports optional leading icon/widget, subtitle, trailing chevron, tabular
/// numerals, Cupertino glass capsule mode, RTL mirroring, ellipsis overflow
/// protection, and clean accessibility semantics.
class MorphAppBarTitleButton extends StatelessWidget
    implements MorphAppBarChromeItem {
  const MorphAppBarTitleButton({
    super.key,
    required this.label,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailingIcon,
    this.showChevron = true,
    this.onTap,
    this.variant = MorphAppBarTitleButtonVariant.capsule,
    this.useGlass,
    this.tabularFigures = false,
    this.maxWidth,
    this.tooltip,
    this.semanticLabel,
    this.backgroundColor,
    this.foregroundColor,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Primary text displayed inside the title button.
  final String label;

  /// Optional secondary line displayed beneath [label].
  final String? subtitle;

  /// Optional leading icon rendered when [leading] is `null`.
  final IconData? icon;

  /// Optional custom leading widget taking precedence over [icon].
  final Widget? leading;

  /// Optional trailing chevron icon overriding the default dropdown chevron.
  final IconData? trailingIcon;

  /// Whether to render the trailing dropdown chevron.
  final bool showChevron;

  /// Callback invoked on tap. Passing `null` renders a non-interactive button.
  final VoidCallback? onTap;

  /// Layout variant (`capsule` or `inline`).
  final MorphAppBarTitleButtonVariant variant;

  /// Whether to render the Cupertino capsule using [MorphGlassSurface].
  /// Defaults to `true` inside a Cupertino `MorphAppBarVariant.floating` bar
  /// and `false` elsewhere. Ignored in Material mode.
  final bool? useGlass;

  /// Enables `FontFeature.tabularFigures` for numeric labels/subtitles.
  final bool tabularFigures;

  /// Optional maximum width triggering single-line ellipsis truncation.
  final double? maxWidth;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [tooltip] and [label].
  final String? semanticLabel;

  /// Optional fill color override for [MorphAppBarTitleButtonVariant.capsule].
  final Color? backgroundColor;

  /// Optional foreground color override for text and icons.
  final Color? foregroundColor;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect override forwarded to [MorphGlassSurface] when
  /// [useGlass] is `true`.
  final MorphGlassEffect? glassEffect;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  void _handleMaterialTap(bool hapticsEnabled) {
    final callback = onTap;
    if (callback == null) return;
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final chromeScope = MorphAppBarChromeScope.maybeOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final inFloatingCupertino = chromeScope?.isFloatingCupertino ?? false;
    final effectiveUseGlass = useGlass ?? inFloatingCupertino;
    final effectiveSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final isCapsule = variant == MorphAppBarTitleButtonVariant.capsule;
    final interactive = onTap != null;
    final fg = foregroundColor ?? cs.onSurface;
    final subtitleColor = foregroundColor?.withValues(alpha: 0.78) ??
        cs.onSurfaceVariant;
    final fontFeatures =
        tabularFigures ? const <FontFeature>[FontFeature.tabularFigures()] : null;

    final Widget? leadingWidget;
    if (leading != null) {
      leadingWidget = Padding(
        padding: const EdgeInsetsDirectional.only(end: 5),
        child: leading,
      );
    } else if (icon != null) {
      leadingWidget = Padding(
        padding: const EdgeInsetsDirectional.only(end: 5),
        child: Icon(icon, size: isCapsule ? 15 : 17, color: fg),
      );
    } else {
      leadingWidget = null;
    }

    final Widget? chevronWidget = showChevron
        ? Padding(
            padding: const EdgeInsetsDirectional.only(start: 2),
            child: Icon(
              trailingIcon ??
                  (isCupertino
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.arrow_drop_down),
              size: isCapsule ? 16 : 18,
              color: fg.withValues(alpha: 0.80),
            ),
          )
        : null;

    final labelStyle = (isCapsule
            ? TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: fg,
                fontFeatures: fontFeatures,
              )
            : (theme.textTheme.titleMedium ??
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))
                .copyWith(
                fontWeight: FontWeight.w700,
                color: fg,
                fontFeatures: fontFeatures,
              ));

    final primaryRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ?leadingWidget,
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: labelStyle,
          ),
        ),
        ?chevronWidget,
      ],
    );

    final Widget visualContent = subtitle == null
        ? primaryRow
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              primaryRow,
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: (theme.textTheme.labelSmall ??
                        const TextStyle(fontSize: 11))
                    .copyWith(
                  color: subtitleColor,
                  fontFeatures: fontFeatures,
                ),
              ),
            ],
          );

    final overrideLabel = semanticLabel ?? tooltip;
    final body = overrideLabel != null
        ? ExcludeSemantics(child: visualContent)
        : visualContent;

    final EdgeInsetsGeometry padding = isCapsule
        ? EdgeInsets.symmetric(
            horizontal: 11,
            vertical: subtitle != null ? 4 : 6,
          )
        : const EdgeInsets.symmetric(horizontal: 6, vertical: 4);

    Widget result;
    if (isCapsule) {
      if (isCupertino) {
        final pillRadius = BorderRadius.circular(morphTheme.pillRadius);
        final cupertinoFill = backgroundColor ??
            cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.65 : 0.78);
        final borderColor =
            Colors.white.withValues(alpha: isDark ? 0.22 : 0.70);

        final Widget capsule;
        if (effectiveUseGlass && inFloatingCupertino) {
          capsule = ConstrainedBox(
            constraints: BoxConstraints(minHeight: chromeScope!.islandSize),
            child: buildMorphAppBarGlassSurface(
              context: context,
              isCircle: false,
              backgroundColor: backgroundColor,
              style: MorphUiStyle.cupertino,
              glassEffect: glassEffect,
              useSuperellipse: effectiveSuperellipse,
              child: Material(
                type: MaterialType.transparency,
                child: Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: subtitle != null ? 4 : 6,
                    ),
                    child: body,
                  ),
                ),
              ),
            ),
          );
        } else if (effectiveUseGlass) {
          capsule = MorphGlassSurface(
            style: MorphUiStyle.cupertino,
            glassEffect: glassEffect,
            useSuperellipse: effectiveSuperellipse,
            borderRadius: pillRadius,
            cupertinoGradientColors: <Color>[
              cupertinoFill,
              cupertinoFill.withValues(alpha: (cupertinoFill.a * 0.82).clamp(0.0, 1.0)),
            ],
            cupertinoBorderColor: borderColor,
            cupertinoShadows: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
            child: Material(
              type: MaterialType.transparency,
              child: Padding(padding: padding, child: body),
            ),
          );
        } else {
          final inner = DecoratedBox(
            decoration: BoxDecoration(
              color: cupertinoFill,
              borderRadius: pillRadius,
              border: Border.all(
                color: borderColor,
                width: morphTheme.hairlineWidth,
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(padding: padding, child: body),
            ),
          );
          capsule = effectiveSuperellipse
              ? ClipRSuperellipse(borderRadius: pillRadius, child: inner)
              : ClipRRect(borderRadius: pillRadius, child: inner);
        }

        result = MorphPressableScale(
          enabled: interactive,
          enableHaptics: hapticsEnabled,
          onPressed: onTap,
          child: capsule,
        );
      } else {
        final materialBg = backgroundColor ?? cs.surfaceContainerHighest;
        result = Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              color: materialBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: interactive
                  ? () => _handleMaterialTap(hapticsEnabled)
                  : null,
              child: Padding(padding: padding, child: body),
            ),
          ),
        );
      }
    } else {
      if (isCupertino) {
        result = MorphPressableScale(
          enabled: interactive,
          enableHaptics: hapticsEnabled,
          onPressed: onTap,
          child: Padding(padding: padding, child: body),
        );
      } else {
        result = Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: interactive ? () => _handleMaterialTap(hapticsEnabled) : null,
            child: Padding(padding: padding, child: body),
          ),
        );
      }
    }

    if (maxWidth != null) {
      result = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: result,
      );
    }

    result = Semantics(
      button: interactive,
      enabled: interactive,
      label: overrideLabel,
      child: result,
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      result = Tooltip(message: tooltip!, child: result);
    }

    return result;
  }
}
