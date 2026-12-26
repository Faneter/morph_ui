import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';

/// Inline validation or error banner rendered inside [MorphAlertDialog].
///
/// Automatically collapses to [SizedBox.shrink] when [message] is `null` or
/// blank.
class MorphDialogErrorBanner extends StatelessWidget {
  const MorphDialogErrorBanner({
    super.key,
    this.message,
    this.topSpacing = 12.0,
    this.icon = Icons.error_outline_rounded,
  });

  /// Error text to display; hidden when `null` or whitespace-only.
  final String? message;

  /// Vertical space inserted above the banner when visible.
  final double topSpacing;

  /// Leading icon displayed alongside [message].
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final text = message?.trim();
    if (text == null || text.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: topSpacing),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: cs.errorContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 16, color: cs.onErrorContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Descriptor for a single action button inside [MorphAlertDialog].
@immutable
class MorphDialogAction {
  const MorphDialogAction({
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
    this.isDefault = false,
    this.loading = false,
    this.enabled = true,
    this.semanticLabel,
  });

  /// Visible button label.
  final String label;

  /// Tap callback. Passing `null` disables the action.
  final VoidCallback? onPressed;

  /// Highlights the action in error/destructive colors when `true`.
  final bool isDestructive;

  /// Emphasizes the action as the default confirmation choice.
  final bool isDefault;

  /// Displays a compact spinner and blocks taps when `true`.
  final bool loading;

  /// Whether the action can be tapped.
  final bool enabled;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  /// Whether this action is currently interactive.
  bool get isInteractive => enabled && !loading && onPressed != null;
}

/// Displays a dual-style modal dialog with soft keyboard `viewInsets`
/// avoidance in both styles.
///
/// - In [MorphUiStyle.material], delegates directly to [showDialog].
/// - In [MorphUiStyle.cupertino], uses [showGeneralDialog] with a crisp scale
///   and fade transition (`Duration.zero` when `disableAnimations` is active),
///   keyboard `viewInsets` padding via [AnimatedPadding], and a guaranteed
///   non-null `barrierLabel`.
Future<T?> showMorphDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  MorphUiStyle? style,
}) {
  final isCupertino = isMorphCupertino(context, override: style);
  if (!isCupertino) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useRootNavigator: useRootNavigator,
      routeSettings: routeSettings,
      builder: builder,
    );
  }

  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final resolvedBarrierLabel = barrierLabel ??
      MaterialLocalizations.of(context).modalBarrierDismissLabel;
  final resolvedBarrierColor =
      barrierColor ?? Colors.black.withValues(alpha: 0.42);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: resolvedBarrierLabel,
    barrierColor: resolvedBarrierColor,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    transitionDuration:
        disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      final viewInsets = MediaQuery.viewInsetsOf(dialogContext);
      final reducedMotion = MediaQuery.disableAnimationsOf(dialogContext);
      return AnimatedPadding(
        padding: viewInsets,
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: Curves.decelerate,
        child: MediaQuery.removeViewInsets(
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          context: dialogContext,
          child: SafeArea(
            child: Center(
              child: Builder(
                builder: (innerContext) => builder(innerContext),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, _, child) {
      if (disableAnimations) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.08, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Dual-style alert dialog supporting optional header icon, title, message,
/// custom scrollable content, inline [MorphDialogErrorBanner], and adaptive
/// action layout.
class MorphAlertDialog extends StatelessWidget {
  const MorphAlertDialog({
    super.key,
    this.icon,
    this.title,
    this.message,
    this.content,
    this.errorMessage,
    this.actions = const <MorphDialogAction>[],
    this.useGlass = false,
    this.style,
    this.glassEffect,
    this.useSuperellipse,
    this.enableHaptics,
  });

  /// Optional icon rendered above [title].
  final Widget? icon;

  /// Optional dialog headline.
  final String? title;

  /// Optional body message text.
  final String? message;

  /// Optional custom content widget (e.g., form fields) displayed below [message].
  final Widget? content;

  /// Optional inline validation error rendered via [MorphDialogErrorBanner].
  final String? errorMessage;

  /// Action buttons laid out at the bottom of the dialog.
  final List<MorphDialogAction> actions;

  /// Uses [MorphGlassSurface] in [MorphUiStyle.cupertino]. Ignored in Material mode.
  final bool useGlass;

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

  void _invokeAction(MorphDialogAction action, bool hapticsEnabled) {
    if (!action.isInteractive) return;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    action.onPressed?.call();
  }

  Widget _buildCupertinoActionButton(
    BuildContext context,
    MorphDialogAction action, {
    required ColorScheme cs,
    required bool hapticsEnabled,
  }) {
    final interactive = action.isInteractive;
    final baseColor = action.isDestructive ? cs.error : cs.primary;
    final effectiveColor =
        interactive ? baseColor : baseColor.withValues(alpha: 0.38);

    return Semantics(
      button: true,
      enabled: interactive,
      label: action.semanticLabel ?? action.label,
      child: MorphPressableScale(
        pressedScale: 0.96,
        enabled: interactive,
        enableHaptics: hapticsEnabled,
        onPressed: action.onPressed,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: action.loading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: baseColor,
                      ),
                    )
                  : Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily:
                            Theme.of(context).textTheme.labelLarge?.fontFamily,
                        fontSize: 16,
                        fontWeight: action.isDefault || action.isDestructive
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: effectiveColor,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tt = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: style);
    final effectiveSuperellipse =
        useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;
    final dialogRadius = BorderRadius.circular(morphTheme.dialogRadius);
    final hasError = errorMessage != null && errorMessage!.trim().isNotEmpty;

    if (!isCupertino) {
      final hasBody = message != null || content != null || hasError;
      return Dialog(
        backgroundColor: cs.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: dialogRadius),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Center(child: icon!),
                  const SizedBox(height: 12),
                ],
                if (title != null) ...<Widget>[
                  Text(
                    title!,
                    textAlign: icon != null ? TextAlign.center : TextAlign.start,
                    style: tt.headlineSmall?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (hasBody) const SizedBox(height: 12),
                ],
                if (hasBody)
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (message != null)
                            Text(
                              message!,
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          if (content != null) ...<Widget>[
                            if (message != null) const SizedBox(height: 12),
                            content!,
                          ],
                          MorphDialogErrorBanner(message: errorMessage),
                        ],
                      ),
                    ),
                  ),
                if (actions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final action in actions)
                        if (action.isDestructive || action.isDefault)
                          Semantics(
                            button: true,
                            enabled: action.isInteractive,
                            label: action.semanticLabel ?? action.label,
                            child: FilledButton(
                              style: action.isDestructive
                                  ? FilledButton.styleFrom(
                                      backgroundColor: cs.error,
                                      foregroundColor: cs.onError,
                                    )
                                  : null,
                              onPressed: action.isInteractive
                                  ? () => _invokeAction(action, hapticsEnabled)
                                  : null,
                              child: action.loading
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                        color: action.isDestructive
                                            ? cs.onError
                                            : cs.onPrimary,
                                      ),
                                    )
                                  : Text(action.label),
                            ),
                          )
                        else
                          Semantics(
                            button: true,
                            enabled: action.isInteractive,
                            label: action.semanticLabel ?? action.label,
                            child: TextButton(
                              onPressed: action.isInteractive
                                  ? () => _invokeAction(action, hapticsEnabled)
                                  : null,
                              child: action.loading
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                        color: cs.primary,
                                      ),
                                    )
                                  : Text(action.label),
                            ),
                          ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // Cupertino alert dialog with hairline-divided action bar.
    final maxDialogWidth = content != null ? 340.0 : 300.0;
    final dividerColor = cs.outlineVariant.withValues(alpha: 0.65);
    final surfaceColor =
        isDark ? const Color(0xF02C2C2E) : const Color(0xF5F8F8FA);

    final Widget? actionSection;
    if (actions.isEmpty) {
      actionSection = null;
    } else if (actions.length == 2) {
      actionSection = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Divider(height: 0.5, thickness: 0.5, color: dividerColor),
          SizedBox(
            height: 44,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _buildCupertinoActionButton(
                    context,
                    actions[0],
                    cs: cs,
                    hapticsEnabled: hapticsEnabled,
                  ),
                ),
                VerticalDivider(width: 0.5, thickness: 0.5, color: dividerColor),
                Expanded(
                  child: _buildCupertinoActionButton(
                    context,
                    actions[1],
                    cs: cs,
                    hapticsEnabled: hapticsEnabled,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      actionSection = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final action in actions) ...<Widget>[
            Divider(height: 0.5, thickness: 0.5, color: dividerColor),
            _buildCupertinoActionButton(
              context,
              action,
              cs: cs,
              hapticsEnabled: hapticsEnabled,
            ),
          ],
        ],
      );
    }

    final bodyColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Center(child: icon!),
                  const SizedBox(height: 10),
                ],
                if (title != null)
                  Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: tt.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (message != null) ...<Widget>[
                  if (title != null) const SizedBox(height: 6),
                  Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: tt.bodySmall?.copyWith(
                      fontSize: 13.5,
                      color: cs.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
                if (content != null) ...<Widget>[
                  if (title != null || message != null)
                    const SizedBox(height: 12),
                  content!,
                ],
                MorphDialogErrorBanner(message: errorMessage),
              ],
            ),
          ),
        ),
        ?actionSection,
      ],
    );

    final Widget dialogContent = Material(
      type: MaterialType.transparency,
      child: bodyColumn,
    );

    final Widget surface;
    if (useGlass) {
      surface = MorphGlassSurface(
        style: MorphUiStyle.cupertino,
        glassEffect: glassEffect,
        useSuperellipse: effectiveSuperellipse,
        borderRadius: dialogRadius,
        cupertinoGradientColors: <Color>[
          surfaceColor.withValues(alpha: isDark ? 0.78 : 0.84),
          surfaceColor.withValues(alpha: isDark ? 0.68 : 0.74),
        ],
        cupertinoBorderColor:
            Colors.white.withValues(alpha: isDark ? 0.22 : 0.65),
        cupertinoBorderWidth: morphTheme.hairlineWidth,
        cupertinoShadows: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
        child: dialogContent,
      );
    } else {
      final inner = DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: effectiveSuperellipse ? null : dialogRadius,
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.65),
            width: morphTheme.hairlineWidth,
          ),
        ),
        child: dialogContent,
      );
      final clipped = effectiveSuperellipse
          ? ClipRSuperellipse(borderRadius: dialogRadius, child: inner)
          : ClipRRect(borderRadius: dialogRadius, child: inner);
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: dialogRadius,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: clipped,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxDialogWidth),
        child: surface,
      ),
    );
  }
}
