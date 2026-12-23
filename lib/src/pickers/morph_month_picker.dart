import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_pressable_scale.dart';
import '../foundation/morph_theme.dart';
import '../overlays/morph_dialog.dart';

const List<String> _kDefaultShortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Immutable year/month value object used by [showMorphMonthPicker] and
/// [MorphMonthPickerDialog].
@immutable
class MorphMonth implements Comparable<MorphMonth> {
  const MorphMonth(this.year, this.month)
      : assert(month >= 1 && month <= 12, 'month must be in 1..12');

  /// Extracts year and month from [date].
  factory MorphMonth.fromDateTime(DateTime date) =>
      MorphMonth(date.year, date.month);

  /// Calendar year.
  final int year;

  /// Calendar month (`1..12`).
  final int month;

  /// Parses an ISO `'YYYY-MM'` string, returning `null` if invalid.
  static MorphMonth? tryParse(String value) {
    final trimmed = value.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(trimmed);
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    if (y == null || m == null || m < 1 || m > 12) return null;
    return MorphMonth(y, m);
  }

  /// Formats this value as `'YYYY-MM'`.
  String formatIso() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  /// Converts to the first day of this month in local time.
  DateTime toDateTime() => DateTime(year, month);

  @override
  int compareTo(MorphMonth other) {
    final yearDiff = year.compareTo(other.year);
    return yearDiff != 0 ? yearDiff : month.compareTo(other.month);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MorphMonth && other.year == year && other.month == month);

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => formatIso();
}

/// Presents a dual-style 3×4 year/month grid picker dialog built on
/// [showMorphDialog] and [MorphAlertDialog].
Future<MorphMonth?> showMorphMonthPicker({
  required BuildContext context,
  MorphMonth? initialMonth,
  int firstYear = 2000,
  int lastYear = 2100,
  MorphMonth? currentMonth,
  bool Function(MorphMonth month)? hasDataIndicator,
  String Function(int month)? monthLabelBuilder,
  String Function(int year)? yearLabelBuilder,
  String? title,
  String? todayActionLabel,
  String? cancelActionLabel,
  bool showTodayAction = true,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  MorphUiStyle? style,
  bool? useGlass,
  bool? useSuperellipse,
  bool? enableHaptics,
}) {
  assert(firstYear <= lastYear, 'firstYear must be <= lastYear');
  return showMorphDialog<MorphMonth>(
    context: context,
    barrierDismissible: barrierDismissible,
    useRootNavigator: useRootNavigator,
    style: style,
    builder: (_) => MorphMonthPickerDialog(
      initialMonth: initialMonth,
      firstYear: firstYear,
      lastYear: lastYear,
      currentMonth: currentMonth,
      hasDataIndicator: hasDataIndicator,
      monthLabelBuilder: monthLabelBuilder,
      yearLabelBuilder: yearLabelBuilder,
      title: title,
      todayActionLabel: todayActionLabel,
      cancelActionLabel: cancelActionLabel,
      showTodayAction: showTodayAction,
      style: style,
      useGlass: useGlass ?? false,
      useSuperellipse: useSuperellipse,
      enableHaptics: enableHaptics,
    ),
  );
}

/// Dual-style 3×4 year/month calendar grid dialog with inline [YearPicker]
/// switching, current-month outline, and optional data indicator dots.
class MorphMonthPickerDialog extends StatefulWidget {
  const MorphMonthPickerDialog({
    super.key,
    this.initialMonth,
    this.firstYear = 2000,
    this.lastYear = 2100,
    this.currentMonth,
    this.hasDataIndicator,
    this.monthLabelBuilder,
    this.yearLabelBuilder,
    this.title,
    this.todayActionLabel,
    this.cancelActionLabel,
    this.showTodayAction = true,
    this.style,
    this.useGlass = false,
    this.useSuperellipse,
    this.enableHaptics,
  }) : assert(firstYear <= lastYear, 'firstYear must be <= lastYear');

  /// Initially highlighted month (defaults to [currentMonth] or today).
  final MorphMonth? initialMonth;

  /// Lowest selectable year (inclusive).
  final int firstYear;

  /// Highest selectable year (inclusive).
  final int lastYear;

  /// Month highlighted with a primary outline (defaults to current calendar
  /// month).
  final MorphMonth? currentMonth;

  /// Optional callback returning `true` for months that should show a small
  /// dot indicator beneath the label when unselected.
  final bool Function(MorphMonth month)? hasDataIndicator;

  /// Optional label formatter for month index `1..12` (defaults to `Jan..Dec`).
  final String Function(int month)? monthLabelBuilder;

  /// Optional label formatter for the header year (defaults to `'$year'`).
  final String Function(int year)? yearLabelBuilder;

  /// Dialog title (defaults to `'Select Month'`).
  final String? title;

  /// Label for the quick-jump action button (defaults to `'This Month'`).
  final String? todayActionLabel;

  /// Label for the cancel action button (defaults to localized Cancel label).
  final String? cancelActionLabel;

  /// Whether to include the quick-jump current-month button when inside
  /// `[firstYear, lastYear]`.
  final bool showTodayAction;

  /// Optional style override taking precedence over [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Uses [MorphGlassSurface] in Cupertino mode. Ignored in Material mode.
  final bool useGlass;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Optional haptic feedback override taking precedence over
  /// [MorphThemeData.enableHaptics].
  final bool? enableHaptics;

  @override
  State<MorphMonthPickerDialog> createState() => _MorphMonthPickerDialogState();
}

class _MorphMonthPickerDialogState extends State<MorphMonthPickerDialog> {
  late final MorphMonth _currentMonth;
  late final MorphMonth _initialMonth;
  late int _displayYear;
  bool _pickingYear = false;

  @override
  void initState() {
    super.initState();
    final now = MorphMonth.fromDateTime(DateTime.now());
    _currentMonth = widget.currentMonth ?? now;
    _initialMonth = widget.initialMonth ?? _currentMonth;
    _displayYear = _initialMonth.year.clamp(widget.firstYear, widget.lastYear);
  }

  void _selectMonth(MorphMonth month, bool hapticsEnabled) {
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    Navigator.of(context).pop(month);
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final effectiveSuperellipse =
        widget.useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;

    final canGoPrev = !_pickingYear && _displayYear > widget.firstYear;
    final canGoNext = !_pickingYear && _displayYear < widget.lastYear;
    final yearText = widget.yearLabelBuilder?.call(_displayYear) ??
        '$_displayYear';
    final todayInRange = _currentMonth.year >= widget.firstYear &&
        _currentMonth.year <= widget.lastYear;

    final cancelLabel = widget.cancelActionLabel ??
        MaterialLocalizations.of(context).cancelButtonLabel;
    final todayLabel = widget.todayActionLabel ?? 'This Month';

    final actions = <MorphDialogAction>[
      MorphDialogAction(
        label: cancelLabel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      if (widget.showTodayAction && todayInRange)
        MorphDialogAction(
          label: todayLabel,
          isDefault: true,
          onPressed: () => _selectMonth(_currentMonth, hapticsEnabled),
        ),
    ];

    Widget buildMonthCell(int month) {
      final cell = MorphMonth(_displayYear, month);
      final isSelected = cell == _initialMonth;
      final isToday = cell == _currentMonth;
      final hasDot = widget.hasDataIndicator?.call(cell) == true && !isSelected;
      final label = widget.monthLabelBuilder?.call(month) ??
          _kDefaultShortMonths[month - 1];

      final radius = BorderRadius.circular(isCupertino ? 10 : 12);
      final bg = isSelected
          ? cs.primary
          : cs.surfaceContainerHighest.withValues(alpha: 0.65);
      final fg = isSelected ? cs.onPrimary : cs.onSurface;
      final side = isToday && !isSelected
          ? BorderSide(color: cs.primary, width: 1.2)
          : BorderSide.none;

      final cellContent = Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: fg,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          if (hasDot)
            Positioned(
              bottom: 5,
              child: Container(
                key: ValueKey<String>('morph_month_dot_${cell.formatIso()}'),
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      );

      if (isCupertino) {
        final decorated = DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: side == BorderSide.none ? null : Border.fromBorderSide(side),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: cellContent,
          ),
        );
        final clipped = effectiveSuperellipse
            ? ClipRSuperellipse(borderRadius: radius, child: decorated)
            : ClipRRect(borderRadius: radius, child: decorated);
        return Semantics(
          button: true,
          selected: isSelected,
          label: cell.formatIso(),
          child: MorphPressableScale(
            enableHaptics: false,
            onPressed: () => _selectMonth(cell, hapticsEnabled),
            child: clipped,
          ),
        );
      }

      return Semantics(
        button: true,
        selected: isSelected,
        label: cell.formatIso(),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: radius, side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: () => _selectMonth(cell, hapticsEnabled),
            child: cellContent,
          ),
        ),
      );
    }

    return MorphAlertDialog(
      title: widget.title ?? 'Select Month',
      style: widget.style,
      useGlass: widget.useGlass,
      useSuperellipse: widget.useSuperellipse,
      enableHaptics: widget.enableHaptics,
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous year',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                    size: 20,
                  ),
                  onPressed: canGoPrev
                      ? () => setState(() => _displayYear -= 1)
                      : null,
                ),
                Expanded(
                  child: Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                      onPressed: () =>
                          setState(() => _pickingYear = !_pickingYear),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            yearText,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFeatures: <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            _pickingYear
                                ? Icons.arrow_drop_up_rounded
                                : Icons.arrow_drop_down_rounded,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    size: 20,
                  ),
                  onPressed: canGoNext
                      ? () => setState(() => _displayYear += 1)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_pickingYear)
              SizedBox(
                height: 216,
                child: YearPicker(
                  firstDate: DateTime(widget.firstYear),
                  lastDate: DateTime(widget.lastYear, 12, 31),
                  selectedDate: DateTime(_displayYear),
                  onChanged: (DateTime picked) {
                    setState(() {
                      _displayYear = picked.year;
                      _pickingYear = false;
                    });
                  },
                ),
              )
            else
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.85,
                children: List<Widget>.generate(
                  12,
                  (idx) => buildMonthCell(idx + 1),
                ),
              ),
          ],
        ),
      ),
      actions: actions,
    );
  }
}
