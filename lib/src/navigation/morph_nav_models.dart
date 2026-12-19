import 'package:material_ui/material_ui.dart';

/// Descriptor for a top-level navigation destination inside
/// [MorphFloatingNavBar] and [AdaptiveMorphNavScaffold].
@immutable
class MorphNavDestination {
  const MorphNavDestination({
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.tooltip,
    this.semanticLabel,
    this.badge,
  });

  /// Short label displayed beneath the icon.
  final String label;

  /// Icon displayed when this destination is unselected (and fallback when
  /// [selectedIcon] is null).
  final IconData icon;

  /// Optional icon displayed when this destination is selected.
  final IconData? selectedIcon;

  /// Optional tooltip text used on hover or long-press in rail mode.
  final String? tooltip;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  /// Optional badge widget rendered at the top-end corner of the icon.
  final Widget? badge;

  /// Effective icon for the given selection state.
  IconData iconFor({required bool selected}) =>
      selected ? (selectedIcon ?? icon) : icon;
}

/// Visual emphasis level for the circular action orb in [MorphFloatingNavBar].
enum MorphNavActionProminence {
  /// High-emphasis primary CTA orb:
  /// - Cupertino: saturated `colorScheme.primary` gradient orb with
  ///   `colorScheme.onPrimary` icon and soft colored glow.
  /// - Material: `colorScheme.primaryContainer` surface with
  ///   `colorScheme.onPrimaryContainer` icon and elevation 3.
  primary,

  /// Contextual tonal orb matching the floating dock chrome:
  /// - Cupertino: frosted white glass in light mode and tinted primary glass
  ///   in dark mode.
  /// - Material: `colorScheme.secondaryContainer` surface with subtle outline
  ///   and lower elevation.
  tonal,
}

/// Configuration for the optional circular action island beside the floating
/// navigation pill (and the leading FAB in wide [NavigationRail] mode).
@immutable
class MorphNavAction {
  const MorphNavAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.semanticLabel,
    this.loading = false,
    this.enabled = true,
    this.prominence = MorphNavActionProminence.tonal,
    this.child,
  });

  /// Icon displayed inside the action island when [loading] is false and
  /// [child] is null.
  final IconData icon;

  /// Tooltip displayed on hover or long-press (also used as the default
  /// accessibility label).
  final String tooltip;

  /// Callback invoked when tapped. Passing `null` disables interaction.
  final VoidCallback? onPressed;

  /// Optional accessibility label overriding [tooltip].
  final String? semanticLabel;

  /// When true, displays a progress indicator and blocks taps.
  final bool loading;

  /// When false, renders the disabled appearance and blocks taps.
  final bool enabled;

  /// Visual weight of the action orb.
  final MorphNavActionProminence prominence;

  /// Optional custom widget replacing [icon] when [loading] is false.
  final Widget? child;

  /// Whether the action can currently be activated by the user.
  bool get isInteractive => enabled && !loading && onPressed != null;
}
