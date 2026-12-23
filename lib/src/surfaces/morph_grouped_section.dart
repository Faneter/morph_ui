import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';
import 'morph_section_header.dart';

/// Dual-style grouped surface container for settings and structured rows.
///
/// - In [MorphUiStyle.material], renders a tonal outlined card using
///   [MorphThemeData.cardRadius] (`16dp` default) with zero backdrop blur.
/// - In [MorphUiStyle.cupertino], renders an iOS Inset-Grouped card with
///   continuous superellipse corners (`12dp` default) and `0.5dp` inset
///   hairline dividers placed strictly between adjacent children.
///
/// Places [Material] directly inside the clipped surface container so child
/// `ListTile`, `SwitchListTile`, and `InkWell` widgets paint their fills and
/// ink effects correctly without Flutter assertions.
class MorphGroupedSection extends StatelessWidget {
  const MorphGroupedSection({
    super.key,
    required this.children,
    this.header,
    this.headerTitle,
    this.headerIcon,
    this.headerTrailing,
    this.footer,
    this.footerText,
    this.showDividers = true,
    this.dividerIndent,
    this.dividerEndIndent = 0.0,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.backgroundColor,
    this.borderRadius,
    this.style,
    this.useSuperellipse,
  });

  /// Rows or widgets displayed vertically inside the grouped card.
  final List<Widget> children;

  /// Optional custom header widget taking precedence over [headerTitle].
  final Widget? header;

  /// Optional convenience header title rendered via [MorphSectionHeader].
  final String? headerTitle;

  /// Optional leading icon forwarded to [MorphSectionHeader] when [headerTitle]
  /// is provided.
  final IconData? headerIcon;

  /// Optional trailing widget forwarded to [MorphSectionHeader] when
  /// [headerTitle] is provided.
  final Widget? headerTrailing;

  /// Optional custom footer widget taking precedence over [footerText].
  final Widget? footer;

  /// Optional muted caption displayed below the grouped card.
  final String? footerText;

  /// Inserts hairline dividers strictly between adjacent [children] when `true`.
  final bool showDividers;

  /// Leading divider inset. Defaults to `16.0` in Cupertino mode and `0.0` in
  /// Material mode.
  final double? dividerIndent;

  /// Trailing divider inset.
  final double dividerEndIndent;

  /// Inner padding applied around the column of [children].
  final EdgeInsetsGeometry padding;

  /// Outer margin around the whole section (including header and footer).
  final EdgeInsetsGeometry margin;

  /// Optional background color overriding the style default.
  final Color? backgroundColor;

  /// Optional corner radius overriding [MorphThemeData.cardRadius].
  final BorderRadius? borderRadius;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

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
    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(morphTheme.cardRadius);
    final effectiveIndent = dividerIndent ?? (isCupertino ? 16.0 : 0.0);
    final dividerColor =
        cs.outlineVariant.withValues(alpha: isCupertino ? 0.55 : 0.65);

    final contentChildren = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      contentChildren.add(children[i]);
      if (showDividers && i < children.length - 1) {
        contentChildren.add(
          Divider(
            height: morphTheme.hairlineWidth,
            thickness: morphTheme.hairlineWidth,
            indent: effectiveIndent,
            endIndent: dividerEndIndent,
            color: dividerColor,
          ),
        );
      }
    }

    final innerColumn = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: contentChildren,
      ),
    );

    final Widget card;
    if (!isCupertino) {
      card = Material(
        color: backgroundColor ?? cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: effectiveRadius,
          side: BorderSide(
            color: cs.outlineVariant.withValues(alpha: 0.65),
            width: morphTheme.hairlineWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: innerColumn,
      );
    } else {
      final cupertinoBg = backgroundColor ??
          (isDark ? const Color(0xFF1C1C1E) : Colors.white);
      final hairlineSide = BorderSide(
        color: cs.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.35),
        width: morphTheme.hairlineWidth,
      );
      final materialSurface = Material(
        color: cupertinoBg,
        shape: effectiveSuperellipse
            ? RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
                side: hairlineSide,
              )
            : RoundedRectangleBorder(
                borderRadius: effectiveRadius,
                side: hairlineSide,
              ),
        child: innerColumn,
      );
      card = effectiveSuperellipse
          ? ClipRSuperellipse(
              borderRadius: effectiveRadius,
              child: materialSurface,
            )
          : ClipRRect(
              borderRadius: effectiveRadius,
              child: materialSurface,
            );
    }

    final Widget? effectiveHeader = header ??
        (headerTitle != null
            ? MorphSectionHeader(
                title: headerTitle!,
                icon: headerIcon,
                trailing: headerTrailing,
                style: style,
              )
            : null);

    final Widget? effectiveFooter = footer ??
        (footerText != null
            ? Padding(
                padding: EdgeInsets.fromLTRB(
                  isCupertino ? 12 : 4,
                  6,
                  isCupertino ? 12 : 4,
                  0,
                ),
                child: Text(
                  footerText!,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: isCupertino ? 12.0 : null,
                  ),
                ),
              )
            : null);

    final section = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ?effectiveHeader,
        card,
        ?effectiveFooter,
      ],
    );

    if (margin == EdgeInsets.zero) {
      return section;
    }
    return Padding(padding: margin, child: section);
  }
}
