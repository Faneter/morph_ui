import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';
import 'morph_bottom_sheet.dart';

/// Descriptor for a single selectable row inside [showMorphOptionSheet].
@immutable
class MorphOptionItem<T extends Object> {
  const MorphOptionItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.section,
    this.destructive = false,
    this.enabled = true,
    this.semanticLabel,
  });

  /// Value returned by [showMorphOptionSheet] when this item is selected.
  final T value;

  /// Primary label shown for the option.
  final String label;

  /// Optional supporting subtitle rendered beneath [label].
  final String? subtitle;

  /// Optional leading icon used when [leading] is `null`.
  final IconData? icon;

  /// Optional custom leading widget taking precedence over [icon].
  final Widget? leading;

  /// Optional trailing widget overriding the default selection checkmark.
  final Widget? trailing;

  /// Optional section header label. Contiguous items with identical [section]
  /// values are grouped together.
  final String? section;

  /// Highlights the option with error/destructive colors when `true`.
  final bool destructive;

  /// Whether the option can be tapped.
  final bool enabled;

  /// Optional accessibility label overriding [label].
  final String? semanticLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorphOptionItem<T> &&
        other.value == value &&
        other.label == label &&
        other.subtitle == subtitle &&
        other.icon == icon &&
        other.section == section &&
        other.destructive == destructive &&
        other.enabled == enabled &&
        other.semanticLabel == semanticLabel;
  }

  @override
  int get hashCode => Object.hash(
        value,
        label,
        subtitle,
        icon,
        section,
        destructive,
        enabled,
        semanticLabel,
      );
}

class _OptionSection<T extends Object> {
  const _OptionSection({
    required this.title,
    required this.items,
  });

  final String? title;
  final List<MorphOptionItem<T>> items;
}

List<_OptionSection<T>> _groupContiguousSections<T extends Object>(
  List<MorphOptionItem<T>> options,
) {
  final sections = <_OptionSection<T>>[];
  for (final option in options) {
    if (sections.isEmpty || sections.last.title != option.section) {
      sections.add(
        _OptionSection<T>(
          title: option.section,
          items: <MorphOptionItem<T>>[option],
        ),
      );
    } else {
      sections.last.items.add(option);
    }
  }
  return sections;
}

/// Displays a dual-style single-selection bottom sheet built on
/// [showMorphBottomSheet] and [MorphSheetScaffold].
///
/// - In [MorphUiStyle.material], renders rounded tonal rows with native ink
///   ripples and zero backdrop blur.
/// - In [MorphUiStyle.cupertino], renders inset-grouped continuous superellipse
///   sections with hairline dividers and press-scale feedback.
Future<T?> showMorphOptionSheet<T extends Object>({
  required BuildContext context,
  required String title,
  required List<MorphOptionItem<T>> options,
  T? selectedValue,
  String? headerNote,
  Widget? header,
  Widget? emptyState,
  bool showHeaderWhenEmpty = true,
  bool showDragHandle = true,
  bool? showCloseButton,
  double maxHeightFactor = 0.78,
  MorphUiStyle? style,
  bool? useSuperellipse,
  bool? enableHaptics,
}) {
  return showMorphBottomSheet<T>(
    context: context,
    showDragHandle: showDragHandle,
    maxHeightFactor: maxHeightFactor,
    style: style,
    useSuperellipse: useSuperellipse,
    builder: (ctx) {
      final morphTheme = MorphThemeData.of(ctx);
      final theme = Theme.of(ctx);
      final cs = theme.colorScheme;
      final tt = theme.textTheme;
      final isDark = theme.brightness == Brightness.dark;
      final isCupertino = isMorphCupertino(ctx, override: style);
      final effectiveSuperellipse =
          useSuperellipse ?? morphTheme.useSuperellipse;
      final hapticsEnabled = enableHaptics ?? morphTheme.enableHaptics;

      final sections = _groupContiguousSections(options);

      Widget buildOptionRow(
        MorphOptionItem<T> option, {
        required bool isCupertinoRow,
      }) {
        final isSelected =
            selectedValue != null && option.value == selectedValue;
        final baseColor = option.destructive
            ? cs.error
            : (isSelected ? cs.primary : cs.onSurface);
        final effectiveColor = option.enabled
            ? baseColor
            : baseColor.withValues(alpha: 0.38);
        final subtitleColor = option.enabled
            ? cs.onSurfaceVariant
            : cs.onSurfaceVariant.withValues(alpha: 0.38);

        final Widget? leadingWidget = option.leading ??
            (option.icon != null
                ? Icon(
                    option.icon,
                    size: 20,
                    color: option.destructive || isSelected
                        ? effectiveColor
                        : (option.enabled
                            ? cs.onSurfaceVariant
                            : cs.onSurfaceVariant.withValues(alpha: 0.38)),
                  )
                : null);

        final Widget? trailingWidget = option.trailing ??
            (isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: option.destructive ? effectiveColor : cs.primary,
                  )
                : null);

        final rowBody = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCupertinoRow ? 14 : 12,
            vertical: option.subtitle != null ? 10 : 12,
          ),
          child: Row(
            children: <Widget>[
              if (leadingWidget != null) ...<Widget>[
                leadingWidget,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      option.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodyLarge?.copyWith(
                        fontSize: isCupertinoRow ? 15.5 : 15.0,
                        fontWeight: isSelected || option.destructive
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: effectiveColor,
                      ),
                    ),
                    if (option.subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        option.subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(color: subtitleColor),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailingWidget != null) ...<Widget>[
                const SizedBox(width: 10),
                trailingWidget,
              ],
            ],
          ),
        );

        void handleTap() {
          if (!option.enabled) return;
          if (hapticsEnabled) {
            HapticFeedback.selectionClick();
          }
          Navigator.of(ctx).pop(option.value);
        }

        final Widget interactiveRow;
        if (isCupertinoRow) {
          interactiveRow = MorphPressableScale(
            pressedScale: 0.985,
            enabled: option.enabled,
            enableHaptics: false,
            onPressed: handleTap,
            child: ColoredBox(
              color: Colors.transparent,
              child: rowBody,
            ),
          );
        } else {
          final radius = BorderRadius.circular(12);
          interactiveRow = Material(
            color: isSelected
                ? (option.destructive
                    ? cs.errorContainer.withValues(alpha: 0.45)
                    : cs.primaryContainer.withValues(alpha: 0.45))
                : Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: option.enabled ? handleTap : null,
              child: rowBody,
            ),
          );
        }

        return Semantics(
          button: true,
          selected: isSelected,
          enabled: option.enabled,
          label: option.semanticLabel ?? option.label,
          child: interactiveRow,
        );
      }

      final Widget listContent;
      if (options.isEmpty) {
        final Widget emptyBody = emptyState ??
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  '暂无可选项',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            );
        if (showHeaderWhenEmpty && header != null) {
          listContent = ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: <Widget>[
              header,
              const SizedBox(height: 12),
              emptyBody,
            ],
          );
        } else {
          listContent = emptyBody;
        }
      } else {
        final entries = <Widget>[
          if (header != null) ...<Widget>[
            header,
            const SizedBox(height: 12),
          ],
          for (var s = 0; s < sections.length; s++) ...<Widget>[
            if (s > 0) SizedBox(height: isCupertino ? 16 : 12),
            if (sections[s].title != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isCupertino ? 12 : 4,
                  0,
                  4,
                  6,
                ),
                child: Text(
                  sections[s].title!,
                  style: tt.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (isCupertino)
              Builder(
                builder: (_) {
                  final groupRadius = BorderRadius.circular(12);
                  final groupBg =
                      isDark ? const Color(0xFF2C2C2E) : Colors.white;
                  final items = sections[s].items;
                  final groupColumn = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (var i = 0; i < items.length; i++) ...<Widget>[
                        buildOptionRow(items[i], isCupertinoRow: true),
                        if (i < items.length - 1)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: items[i].leading != null ||
                                    items[i].icon != null
                                ? 46
                                : 14,
                            color: cs.outlineVariant.withValues(alpha: 0.55),
                          ),
                      ],
                    ],
                  );
                  final container = Material(
                    color: groupBg,
                    child: groupColumn,
                  );
                  return effectiveSuperellipse
                      ? ClipRSuperellipse(
                          borderRadius: groupRadius,
                          child: container,
                        )
                      : ClipRRect(
                          borderRadius: groupRadius,
                          child: container,
                        );
                },
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var i = 0; i < sections[s].items.length; i++) ...<Widget>[
                    buildOptionRow(sections[s].items[i], isCupertinoRow: false),
                    if (i < sections[s].items.length - 1)
                      const SizedBox(height: 2),
                  ],
                ],
              ),
          ],
        ];

        listContent = ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: entries,
        );
      }

      return MorphSheetScaffold(
        title: title,
        subtitle: headerNote,
        scrollable: false,
        showCloseButton: showCloseButton,
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
        style: style,
        body: listContent,
      );
    },
  );
}
