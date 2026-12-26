import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_action_orb.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Internal scope informing [MorphSheetScaffold] whether its enclosing
/// [showMorphBottomSheet] route already painted a top drag handle.
class _MorphSheetHostScope extends InheritedWidget {
  const _MorphSheetHostScope({
    required this.hasHostDragHandle,
    required super.child,
  });

  final bool hasHostDragHandle;

  static bool hasDragHandleOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_MorphSheetHostScope>()
            ?.hasHostDragHandle ??
        false;
  }

  @override
  bool updateShouldNotify(covariant _MorphSheetHostScope oldWidget) {
    return oldWidget.hasHostDragHandle != hasHostDragHandle;
  }
}

/// Shared visual drag handle rendered at the top of bottom sheets.
class _MorphSheetDragHandle extends StatelessWidget {
  const _MorphSheetDragHandle({required this.isCupertino});

  final bool isCupertino;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = isCupertino ? 36.0 : 32.0;
    final height = isCupertino ? 4.5 : 4.0;
    final alpha = isCupertino ? 0.32 : 0.40;
    return Center(
      child: Padding(
        padding: EdgeInsets.only(
          top: isCupertino ? 9.0 : 12.0,
          bottom: isCupertino ? 6.0 : 10.0,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: cs.onSurfaceVariant.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(999),
          ),
          child: SizedBox(width: width, height: height),
        ),
      ),
    );
  }
}

/// Displays a dual-style modal bottom sheet with keyboard inset deduplication,
/// continuous superellipse top corners in Cupertino mode, and zero backdrop
/// blur in Material mode.
///
/// On viewports with width `>= 600dp`, [maxWidth] defaults to `560.0` so sheets
/// remain ergonomically readable on tablets and desktops. Pass
/// `double.infinity` to opt out and span the full viewport width.
Future<T?> showMorphBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool showDragHandle = true,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
  double maxHeightFactor = 0.90,
  double? maxWidth,
  MorphUiStyle? style,
  bool? useSuperellipse,
  Color? backgroundColor,
  Color? barrierColor,
  RouteSettings? routeSettings,
}) {
  final effectiveMaxHeightFactor = maxHeightFactor.clamp(0.2, 1.0);

  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    showDragHandle: false,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useRootNavigator: useRootNavigator,
    barrierColor: barrierColor,
    routeSettings: routeSettings,
    constraints: maxWidth == null
        ? null
        : BoxConstraints(maxWidth: maxWidth),
    builder: (ctx) {
      final morphTheme = MorphThemeData.of(ctx);
      final theme = Theme.of(ctx);
      final cs = theme.colorScheme;
      final isDark = theme.brightness == Brightness.dark;
      final isCupertino = isMorphCupertino(ctx, override: style);
      final effectiveSuperellipse =
          useSuperellipse ?? morphTheme.useSuperellipse;
      final topRadius = BorderRadius.vertical(
        top: Radius.circular(morphTheme.sheetRadius),
      );

      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      final screenSize = MediaQuery.sizeOf(ctx);
      final screenHeight = screenSize.height;
      final effectiveMaxWidth =
          maxWidth ?? (screenSize.width >= 600.0 ? 560.0 : double.infinity);

      // Consume keyboard bottom inset once at the host wrapper so nested
      // MorphSheetScaffold widgets never double-pad above the soft keyboard.
      final Widget scopedChild = _MorphSheetHostScope(
        hasHostDragHandle: showDragHandle,
        child: builder(ctx),
      );

      final normalizedData = MediaQuery.of(ctx)
          .removeViewInsets(removeBottom: true)
          .removePadding(removeBottom: bottomInset > 0);
      final Widget normalizedChild = MediaQuery(
        data: normalizedData,
        child: scopedChild,
      );

      final sheetColumn = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showDragHandle) _MorphSheetDragHandle(isCupertino: isCupertino),
          Flexible(child: normalizedChild),
        ],
      );

      final sheetContent = Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: screenHeight * effectiveMaxHeightFactor,
          ),
          child: sheetColumn,
        ),
      );

      final Widget surface;
      if (!isCupertino) {
        surface = Material(
          color: backgroundColor ?? cs.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: topRadius),
          clipBehavior: Clip.antiAlias,
          child: sheetContent,
        );
      } else {
        final cupertinoBg = backgroundColor ??
            (isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7));
        final inner = DecoratedBox(
          decoration: BoxDecoration(
            color: cupertinoBg,
            borderRadius: effectiveSuperellipse ? null : topRadius,
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.65),
                width: morphTheme.hairlineWidth,
              ),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: sheetContent,
          ),
        );
        surface = effectiveSuperellipse
            ? ClipRSuperellipse(borderRadius: topRadius, child: inner)
            : ClipRRect(borderRadius: topRadius, child: inner);
      }

      return Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: effectiveMaxWidth,
          ),
          child: surface,
        ),
      );
    },
  );
}

/// Reusable dual-style bottom sheet layout scaffold with optional drag handle,
/// title/subtitle/close header, scrollable body, keyboard inset avoidance, and
/// pinned footer (such as [MorphSheetActionBar]).
class MorphSheetScaffold extends StatelessWidget {
  const MorphSheetScaffold({
    super.key,
    required this.body,
    this.title,
    this.subtitle,
    this.header,
    this.leading,
    this.trailing,
    this.footer,
    this.showCloseButton,
    this.onClose,
    this.showDragHandle,
    this.scrollable = true,
    this.avoidKeyboard = true,
    this.useSafeArea = true,
    this.contentPadding,
    this.style,
  });

  /// Main sheet content.
  final Widget body;

  /// Optional headline displayed in the header row.
  final String? title;

  /// Optional supporting text rendered directly beneath [title].
  final String? subtitle;

  /// Optional custom header widget replacing [title] and [subtitle].
  final Widget? header;

  /// Optional widget rendered at the logical start of the header row.
  final Widget? leading;

  /// Optional widget rendered before the close button at the logical end of
  /// the header row.
  final Widget? trailing;

  /// Optional pinned widget rendered below [body] with a subtle top divider.
  final Widget? footer;

  /// Whether a close button is displayed. Defaults to `true` in Cupertino mode
  /// when [title] or [header] is provided, and `false` otherwise.
  final bool? showCloseButton;

  /// Callback invoked when the close button is tapped. Defaults to
  /// `Navigator.of(context).maybePop()`.
  final VoidCallback? onClose;

  /// Whether to render a top drag handle. Automatically defaults to `false`
  /// when hosted inside [showMorphBottomSheet] with `showDragHandle: true`.
  final bool? showDragHandle;

  /// Wraps [body] in a [SingleChildScrollView] when `true`.
  final bool scrollable;

  /// Applies bottom padding matching `MediaQuery.viewInsetsOf(context).bottom`
  /// when `true` (automatically `0.0` inside [showMorphBottomSheet] to avoid
  /// double-padding).
  final bool avoidKeyboard;

  /// Wraps content in `SafeArea(top: false)` when `true`.
  final bool useSafeArea;

  /// Optional padding around [body].
  final EdgeInsetsGeometry? contentPadding;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tt = theme.textTheme;
    final isCupertino = isMorphCupertino(context, override: style);
    final hostHasHandle = _MorphSheetHostScope.hasDragHandleOf(context);
    final effectiveShowHandle = showDragHandle ?? !hostHasHandle;
    final hasHeaderContent =
        header != null || title != null || subtitle != null || leading != null;
    final effectiveShowClose = showCloseButton ??
        (isCupertino && (title != null || header != null));
    final hasHeaderRow =
        hasHeaderContent || trailing != null || effectiveShowClose;

    final effectivePadding = contentPadding ??
        EdgeInsets.fromLTRB(
          20,
          hasHeaderRow ? 8 : 4,
          20,
          footer != null ? 12 : 20,
        );

    final bottomInset =
        avoidKeyboard ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

    final Widget? closeButton;
    if (!effectiveShowClose) {
      closeButton = null;
    } else {
      final closeTooltip = MaterialLocalizations.of(context).closeButtonTooltip;
      final closeHandler = onClose ?? () => Navigator.of(context).maybePop();
      closeButton = isCupertino
          ? MorphActionOrb(
              icon: Icons.close_rounded,
              tooltip: closeTooltip,
              prominence: MorphActionOrbProminence.tonal,
              size: 32,
              iconSize: 18,
              style: MorphUiStyle.cupertino,
              onPressed: closeHandler,
            )
          : IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: closeTooltip,
              onPressed: closeHandler,
            );
    }

    final Widget bodyContent = scrollable
        ? SingleChildScrollView(
            padding: effectivePadding,
            child: body,
          )
        : Padding(
            padding: effectivePadding,
            child: body,
          );

    Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (effectiveShowHandle)
          _MorphSheetDragHandle(isCupertino: isCupertino),
        if (hasHeaderRow)
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              effectiveShowHandle ? 4 : 8,
              effectiveShowClose ? 16 : 20,
              subtitle != null ? 8 : 6,
            ),
            child: Row(
              crossAxisAlignment: subtitle != null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: header ??
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (title != null)
                            Text(
                              title!,
                              style: (isCupertino
                                      ? tt.titleMedium
                                      : tt.titleLarge)
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          if (subtitle != null) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              subtitle!,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing!,
                ],
                if (closeButton != null) ...<Widget>[
                  const SizedBox(width: 8),
                  closeButton,
                ],
              ],
            ),
          ),
        Flexible(child: bodyContent),
        if (footer != null) ...<Widget>[
          Divider(
            height: morphTheme.hairlineWidth,
            thickness: morphTheme.hairlineWidth,
            color: cs.outlineVariant.withValues(alpha: isCupertino ? 0.55 : 0.7),
          ),
          footer!,
        ],
      ],
    );

    if (useSafeArea) {
      column = SafeArea(
        top: false,
        child: column,
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: column,
    );
  }
}

/// Bottom action bar tailored for [MorphSheetScaffold.footer].
///
/// Places the secondary button at the logical start and the primary button at
/// the logical end (automatically mirrored in RTL layouts), or renders a
/// full-width primary button when [secondaryLabel] is omitted.
class MorphSheetActionBar extends StatelessWidget {
  const MorphSheetActionBar({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.primaryIcon,
    this.secondaryIcon,
    this.primaryDestructive = false,
    this.secondaryDestructive = false,
    this.primaryLoading = false,
    this.primaryEnabled = true,
    this.secondaryEnabled = true,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 16),
    this.style,
    this.enableHaptics,
  });

  /// Label for the primary confirmation action.
  final String primaryLabel;

  /// Callback for the primary action. Passing `null` disables it.
  final VoidCallback? onPrimary;

  /// Optional label for the secondary/cancel action.
  final String? secondaryLabel;

  /// Optional callback for the secondary action.
  final VoidCallback? onSecondary;

  /// Optional leading icon inside the primary button.
  final IconData? primaryIcon;

  /// Optional leading icon inside the secondary button.
  final IconData? secondaryIcon;

  /// Styles the primary button with destructive error colors when `true`.
  final bool primaryDestructive;

  /// Styles the secondary button with destructive error colors when `true`.
  final bool secondaryDestructive;

  /// Displays a loading indicator inside the primary button and blocks taps.
  final bool primaryLoading;

  /// Whether the primary button is enabled.
  final bool primaryEnabled;

  /// Whether the secondary button is enabled.
  final bool secondaryEnabled;

  /// Outer padding around the button row.
  final EdgeInsetsGeometry padding;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  void _triggerTap(VoidCallback? callback, bool hapticsEnabled) {
    if (callback == null) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    callback();
  }

  Widget _buildCupertinoPillButton({
    required BuildContext context,
    required String label,
    required IconData? icon,
    required Color backgroundColor,
    required Color foregroundColor,
    required Color? borderColor,
    required bool interactive,
    required bool loading,
    required bool useSuperellipse,
    required bool hapticsEnabled,
    required VoidCallback? onPressed,
  }) {
    final radius = BorderRadius.circular(14.0);
    final inner = DecoratedBox(
      decoration: BoxDecoration(
        color: interactive
            ? backgroundColor
            : backgroundColor.withValues(alpha: 0.45),
        borderRadius: useSuperellipse ? null : radius,
        border: borderColor != null
            ? Border.all(color: borderColor, width: 0.5)
            : null,
      ),
      child: SizedBox(
        height: 46,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (loading) ...<Widget>[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: foregroundColor,
                  ),
                ),
                const SizedBox(width: 8),
              ] else if (icon != null) ...<Widget>[
                Icon(
                  icon,
                  size: 18,
                  color: interactive
                      ? foregroundColor
                      : foregroundColor.withValues(alpha: 0.50),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily:
                        Theme.of(context).textTheme.labelLarge?.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: interactive
                        ? foregroundColor
                        : foregroundColor.withValues(alpha: 0.50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final clipped = useSuperellipse
        ? ClipRSuperellipse(borderRadius: radius, child: inner)
        : ClipRRect(borderRadius: radius, child: inner);

    return Semantics(
      button: true,
      enabled: interactive,
      child: MorphPressableScale(
        pressedScale: 0.96,
        enabled: interactive,
        enableHaptics: hapticsEnabled,
        onPressed: onPressed,
        child: clipped,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;

    final primaryInteractive =
        primaryEnabled && !primaryLoading && onPrimary != null;
    final secondaryInteractive = secondaryEnabled && onSecondary != null;
    final hasSecondary = secondaryLabel != null;

    if (!isCupertino) {
      final primaryBg = primaryDestructive ? cs.error : cs.primary;
      final primaryFg = primaryDestructive ? cs.onError : cs.onPrimary;
      final Widget primaryChild = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (primaryLoading) ...<Widget>[
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                color: primaryFg,
              ),
            ),
            const SizedBox(width: 8),
          ] else if (primaryIcon != null) ...<Widget>[
            Icon(primaryIcon, size: 18),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              primaryLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );

      final primaryBtn = FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: primaryBg,
          foregroundColor: primaryFg,
          minimumSize: const Size(0, 44),
        ),
        onPressed: primaryInteractive
            ? () => _triggerTap(onPrimary, hapticsEnabled)
            : null,
        child: primaryChild,
      );

      if (!hasSecondary) {
        return Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: primaryBtn),
        );
      }

      final secondaryBtn = OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: secondaryDestructive ? cs.error : null,
          side: secondaryDestructive
              ? BorderSide(
                  color: secondaryInteractive
                      ? cs.error.withValues(alpha: 0.55)
                      : cs.onSurface.withValues(alpha: 0.12),
                )
              : null,
        ),
        onPressed: secondaryInteractive
            ? () => _triggerTap(onSecondary, hapticsEnabled)
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (secondaryIcon != null) ...<Widget>[
              Icon(secondaryIcon, size: 18),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                secondaryLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );

      return Padding(
        padding: padding,
        child: Row(
          children: <Widget>[
            Expanded(child: secondaryBtn),
            const SizedBox(width: 12),
            Expanded(child: primaryBtn),
          ],
        ),
      );
    }

    final useSuperellipse = morphTheme.useSuperellipse;
    final primaryBtn = _buildCupertinoPillButton(
      context: context,
      label: primaryLabel,
      icon: primaryIcon,
      backgroundColor: primaryDestructive ? cs.error : cs.primary,
      foregroundColor: primaryDestructive ? cs.onError : cs.onPrimary,
      borderColor: null,
      interactive: primaryInteractive,
      loading: primaryLoading,
      useSuperellipse: useSuperellipse,
      hapticsEnabled: hapticsEnabled,
      onPressed: onPrimary,
    );

    if (!hasSecondary) {
      return Padding(padding: padding, child: primaryBtn);
    }

    final secondaryBg = secondaryDestructive
        ? cs.error.withValues(alpha: isDark ? 0.18 : 0.11)
        : (isDark
            ? const Color(0xFF2C2C2E)
            : Colors.white.withValues(alpha: 0.90));
    final secondaryFg = secondaryDestructive ? cs.error : cs.onSurface;
    final secondaryBorder = secondaryDestructive
        ? cs.error.withValues(alpha: isDark ? 0.36 : 0.28)
        : cs.outlineVariant.withValues(alpha: 0.55);
    final secondaryBtn = _buildCupertinoPillButton(
      context: context,
      label: secondaryLabel!,
      icon: secondaryIcon,
      backgroundColor: secondaryBg,
      foregroundColor: secondaryFg,
      borderColor: secondaryBorder,
      interactive: secondaryInteractive,
      loading: false,
      useSuperellipse: useSuperellipse,
      hapticsEnabled: hapticsEnabled,
      onPressed: onSecondary,
    );

    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Expanded(child: secondaryBtn),
          const SizedBox(width: 12),
          Expanded(child: primaryBtn),
        ],
      ),
    );
  }
}
