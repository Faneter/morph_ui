import 'package:material_ui/material_ui.dart';

/// Descriptor for a single segment inside [MorphSegmentedControl].
@immutable
class MorphSegmentOption<T extends Object> {
  const MorphSegmentOption({
    required this.value,
    required this.label,
    this.icon,
    this.tooltip,
    this.semanticLabel,
    this.enabled = true,
  });

  /// Value emitted when this segment is selected.
  final T value;

  /// Visible label displayed inside the segment.
  final String label;

  /// Optional leading icon rendered alongside [label].
  final IconData? icon;

  /// Optional tooltip displayed on hover or long-press.
  final String? tooltip;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  /// Whether this segment can be selected by user interaction.
  final bool enabled;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorphSegmentOption<T> &&
        other.value == value &&
        other.label == label &&
        other.icon == icon &&
        other.tooltip == tooltip &&
        other.semanticLabel == semanticLabel &&
        other.enabled == enabled;
  }

  @override
  int get hashCode => Object.hash(
        value,
        label,
        icon,
        tooltip,
        semanticLabel,
        enabled,
      );
}
