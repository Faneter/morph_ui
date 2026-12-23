import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';

/// Dual-style section header row used above grouped lists and cards.
///
/// - In [MorphUiStyle.material], renders a bold `titleMedium` heading with an
///   optional primary-tinted leading icon.
/// - In [MorphUiStyle.cupertino], renders a compact muted inset-grouped header
///   matching iOS grouped table styling.
class MorphSectionHeader extends StatelessWidget {
  const MorphSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.padding,
    this.style,
  });

  /// Primary section title.
  final String title;

  /// Optional supporting description rendered beneath [title].
  final String? subtitle;

  /// Optional leading icon rendered at the logical start of [title].
  final IconData? icon;

  /// Optional trailing action or badge widget.
  final Widget? trailing;

  /// Optional outer padding overriding the style default.
  final EdgeInsetsGeometry? padding;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tt = theme.textTheme;
    final isCupertino = isMorphCupertino(context, override: style);

    final effectivePadding = padding ??
        (isCupertino
            ? const EdgeInsets.fromLTRB(12, 0, 12, 6)
            : const EdgeInsets.only(bottom: 8));

    final titleStyle = isCupertino
        ? tt.labelMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: cs.onSurfaceVariant,
            letterSpacing: 0.2,
          )
        : tt.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: cs.onSurface,
          );

    final iconColor = isCupertino ? cs.onSurfaceVariant : cs.primary;
    final iconSize = isCupertino ? 15.0 : 18.0;

    return Semantics(
      header: true,
      child: Padding(
        padding: effectivePadding,
        child: Row(
          crossAxisAlignment: subtitle != null
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Padding(
                padding: EdgeInsets.only(top: subtitle != null ? 2 : 0),
                child: Icon(icon, size: iconSize, color: iconColor),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: titleStyle),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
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
          ],
        ),
      ),
    );
  }
}
