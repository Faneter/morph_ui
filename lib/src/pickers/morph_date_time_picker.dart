import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_theme.dart';
import '../overlays/morph_bottom_sheet.dart';

const double _kWheelItemExtent = 38.0;
const double _kWheelHeight = 216.0;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _clampDate(DateTime value, DateTime first, DateTime last) {
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}

/// Presents a dual-style date picker.
///
/// - In [MorphUiStyle.material], delegates directly to [showDatePicker].
/// - In [MorphUiStyle.cupertino], presents a [showMorphBottomSheet] hosting a
///   pure-Dart 3-wheel picker built with [ListWheelScrollView] (zero
///   `cupertino_ui` dependency), with automatic leap-year and boundary clamping.
Future<DateTime?> showMorphDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? currentDate,
  String? title,
  String? confirmLabel,
  String? cancelLabel,
  String Function(int year)? yearLabelBuilder,
  String Function(int month)? monthLabelBuilder,
  String Function(int day)? dayLabelBuilder,
  bool useRootNavigator = true,
  MorphUiStyle? style,
  bool? useSuperellipse,
  bool? enableHaptics,
}) {
  final first = _dateOnly(firstDate);
  final last = _dateOnly(lastDate);
  assert(!first.isAfter(last), 'firstDate must be on or before lastDate');
  final initial = _clampDate(_dateOnly(initialDate), first, last);
  final isCupertino = isMorphCupertino(context, override: style);

  if (!isCupertino) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      currentDate: currentDate,
      useRootNavigator: useRootNavigator,
    );
  }

  return showMorphBottomSheet<DateTime>(
    context: context,
    useRootNavigator: useRootNavigator,
    style: style,
    useSuperellipse: useSuperellipse,
    showDragHandle: true,
    builder: (_) => _CupertinoDateWheelSheet(
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      title: title,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      yearLabelBuilder: yearLabelBuilder,
      monthLabelBuilder: monthLabelBuilder,
      dayLabelBuilder: dayLabelBuilder,
      useSuperellipse: useSuperellipse,
      enableHaptics: enableHaptics,
    ),
  );
}

/// Presents a dual-style time picker.
///
/// - In [MorphUiStyle.material], delegates directly to [showTimePicker].
/// - In [MorphUiStyle.cupertino], presents a [showMorphBottomSheet] hosting a
///   pure-Dart wheel picker supporting both 24-hour and 12-hour (`AM`/`PM`)
///   formats and configurable [minuteInterval] (zero `cupertino_ui`
///   dependency).
Future<TimeOfDay?> showMorphTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  int minuteInterval = 1,
  bool? alwaysUse24HourFormat,
  String? title,
  String? confirmLabel,
  String? cancelLabel,
  bool useRootNavigator = true,
  MorphUiStyle? style,
  bool? useSuperellipse,
  bool? enableHaptics,
}) {
  assert(
    minuteInterval >= 1 && minuteInterval <= 30 && 60 % minuteInterval == 0,
    'minuteInterval must divide 60 evenly and be in 1..30',
  );
  final isCupertino = isMorphCupertino(context, override: style);
  final use24Hour =
      alwaysUse24HourFormat ?? MediaQuery.alwaysUse24HourFormatOf(context);

  if (!isCupertino) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      useRootNavigator: useRootNavigator,
      builder: alwaysUse24HourFormat == null
          ? null
          : (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  alwaysUse24HourFormat: alwaysUse24HourFormat,
                ),
                child: child!,
              ),
    );
  }

  return showMorphBottomSheet<TimeOfDay>(
    context: context,
    useRootNavigator: useRootNavigator,
    style: style,
    useSuperellipse: useSuperellipse,
    showDragHandle: true,
    builder: (_) => _CupertinoTimeWheelSheet(
      initialTime: initialTime,
      minuteInterval: minuteInterval,
      use24Hour: use24Hour,
      title: title,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      useSuperellipse: useSuperellipse,
      enableHaptics: enableHaptics,
    ),
  );
}

class _WheelToolbar extends StatelessWidget {
  const _WheelToolbar({
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.title,
  });

  final String cancelLabel;
  final String confirmLabel;
  final String? title;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hairline = cs.outlineVariant.withValues(alpha: 0.60);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: hairline, width: morphTheme.hairlineWidth),
        ),
      ),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: <Widget>[
              TextButton(
                onPressed: onCancel,
                child: Text(
                  cancelLabel,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
              Expanded(
                child: title == null
                    ? const SizedBox.shrink()
                    : Text(
                        title!,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              TextButton(
                onPressed: onConfirm,
                child: Text(
                  confirmLabel,
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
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

class _WheelHighlightBand extends StatelessWidget {
  const _WheelHighlightBand({
    required this.useSuperellipse,
  });

  final bool useSuperellipse;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fill = cs.onSurface.withValues(alpha: 0.08);
    final radius = BorderRadius.circular(10);

    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            height: _kWheelItemExtent,
            width: double.infinity,
            child: DecoratedBox(
              decoration: useSuperellipse
                  ? ShapeDecoration(
                      color: fill,
                      shape: RoundedSuperellipseBorder(borderRadius: radius),
                    )
                  : BoxDecoration(color: fill, borderRadius: radius),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _buildWheelColumn({
  required Key key,
  required FixedExtentScrollController controller,
  required int itemCount,
  required String Function(int index) labelBuilder,
  required ValueChanged<int> onSelectedItemChanged,
  required Color textColor,
}) {
  return ListWheelScrollView.useDelegate(
    key: key,
    controller: controller,
    itemExtent: _kWheelItemExtent,
    diameterRatio: 1.35,
    perspective: 0.004,
    useMagnifier: true,
    magnification: 1.08,
    physics: const FixedExtentScrollPhysics(),
    onSelectedItemChanged: onSelectedItemChanged,
    childDelegate: ListWheelChildBuilderDelegate(
      childCount: itemCount,
      builder: (context, index) {
        if (index < 0 || index >= itemCount) return null;
        return Center(
          child: Text(
            labelBuilder(index),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: textColor,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        );
      },
    ),
  );
}

class _CupertinoDateWheelSheet extends StatefulWidget {
  const _CupertinoDateWheelSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.title,
    this.confirmLabel,
    this.cancelLabel,
    this.yearLabelBuilder,
    this.monthLabelBuilder,
    this.dayLabelBuilder,
    this.useSuperellipse,
    this.enableHaptics,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? title;
  final String? confirmLabel;
  final String? cancelLabel;
  final String Function(int year)? yearLabelBuilder;
  final String Function(int month)? monthLabelBuilder;
  final String Function(int day)? dayLabelBuilder;
  final bool? useSuperellipse;
  final bool? enableHaptics;

  @override
  State<_CupertinoDateWheelSheet> createState() =>
      _CupertinoDateWheelSheetState();
}

class _CupertinoDateWheelSheetState extends State<_CupertinoDateWheelSheet> {
  late int _year;
  late int _month;
  late int _day;

  late final FixedExtentScrollController _yearController;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _dayController;
  bool _syncingControllers = false;

  int get _minMonth =>
      _year == widget.firstDate.year ? widget.firstDate.month : 1;

  int get _maxMonth =>
      _year == widget.lastDate.year ? widget.lastDate.month : 12;

  int get _minDay =>
      (_year == widget.firstDate.year && _month == widget.firstDate.month)
          ? widget.firstDate.day
          : 1;

  int get _maxDay {
    final daysInMonth = DateUtils.getDaysInMonth(_year, _month);
    if (_year == widget.lastDate.year && _month == widget.lastDate.month) {
      return math.min(widget.lastDate.day, daysInMonth);
    }
    return daysInMonth;
  }

  @override
  void initState() {
    super.initState();
    _year = widget.initialDate.year;
    _month = widget.initialDate.month;
    _day = widget.initialDate.day;

    _yearController = FixedExtentScrollController(
      initialItem: _year - widget.firstDate.year,
    );
    _monthController = FixedExtentScrollController(
      initialItem: _month - _minMonth,
    );
    _dayController = FixedExtentScrollController(
      initialItem: _day - _minDay,
    );
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  void _scheduleJump(FixedExtentScrollController controller, int targetIndex) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients) return;
      _syncingControllers = true;
      try {
        if (controller.selectedItem != targetIndex) {
          controller.jumpToItem(targetIndex);
        }
      } finally {
        _syncingControllers = false;
      }
    });
  }

  void _onYearChanged(int index, bool hapticsEnabled) {
    if (_syncingControllers) return;
    final nextYear = widget.firstDate.year + index;
    if (nextYear == _year) return;
    if (hapticsEnabled) HapticFeedback.selectionClick();

    setState(() {
      _year = nextYear;
      final clampedMonth = _month.clamp(_minMonth, _maxMonth);
      final monthNeedsJump = clampedMonth != _month;
      _month = clampedMonth;
      final clampedDay = _day.clamp(_minDay, _maxDay);
      final dayNeedsJump = clampedDay != _day;
      _day = clampedDay;

      if (monthNeedsJump) {
        _scheduleJump(_monthController, _month - _minMonth);
      }
      if (dayNeedsJump) {
        _scheduleJump(_dayController, _day - _minDay);
      }
    });
  }

  void _onMonthChanged(int index, bool hapticsEnabled) {
    if (_syncingControllers) return;
    final nextMonth = _minMonth + index;
    if (nextMonth == _month) return;
    if (hapticsEnabled) HapticFeedback.selectionClick();

    setState(() {
      _month = nextMonth.clamp(_minMonth, _maxMonth);
      final clampedDay = _day.clamp(_minDay, _maxDay);
      final dayNeedsJump = clampedDay != _day;
      _day = clampedDay;
      if (dayNeedsJump) {
        _scheduleJump(_dayController, _day - _minDay);
      }
    });
  }

  void _onDayChanged(int index, bool hapticsEnabled) {
    if (_syncingControllers) return;
    final nextDay = (_minDay + index).clamp(_minDay, _maxDay);
    if (nextDay == _day) return;
    if (hapticsEnabled) HapticFeedback.selectionClick();
    setState(() => _day = nextDay);
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final cs = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final effectiveSuperellipse =
        widget.useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;

    final yearCount = widget.lastDate.year - widget.firstDate.year + 1;
    final monthCount = _maxMonth - _minMonth + 1;
    final dayCount = _maxDay - _minDay + 1;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _WheelToolbar(
            title: widget.title,
            cancelLabel: widget.cancelLabel ?? localizations.cancelButtonLabel,
            confirmLabel: widget.confirmLabel ?? localizations.okButtonLabel,
            onCancel: () => Navigator.of(context).pop(),
            onConfirm: () =>
                Navigator.of(context).pop(DateTime(_year, _month, _day)),
          ),
          SizedBox(
            height: _kWheelHeight,
            child: Stack(
              children: <Widget>[
                _WheelHighlightBand(useSuperellipse: effectiveSuperellipse),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: _buildWheelColumn(
                          key: const ValueKey<String>(
                            'morph_date_picker_year_wheel',
                          ),
                          controller: _yearController,
                          itemCount: yearCount,
                          textColor: cs.onSurface,
                          labelBuilder: (i) {
                            final y = widget.firstDate.year + i;
                            return widget.yearLabelBuilder?.call(y) ?? '$y';
                          },
                          onSelectedItemChanged: (i) =>
                              _onYearChanged(i, hapticsEnabled),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: _buildWheelColumn(
                          key: const ValueKey<String>(
                            'morph_date_picker_month_wheel',
                          ),
                          controller: _monthController,
                          itemCount: monthCount,
                          textColor: cs.onSurface,
                          labelBuilder: (i) {
                            final m = _minMonth + i;
                            return widget.monthLabelBuilder?.call(m) ??
                                m.toString().padLeft(2, '0');
                          },
                          onSelectedItemChanged: (i) =>
                              _onMonthChanged(i, hapticsEnabled),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: _buildWheelColumn(
                          key: const ValueKey<String>(
                            'morph_date_picker_day_wheel',
                          ),
                          controller: _dayController,
                          itemCount: dayCount,
                          textColor: cs.onSurface,
                          labelBuilder: (i) {
                            final d = _minDay + i;
                            return widget.dayLabelBuilder?.call(d) ??
                                d.toString().padLeft(2, '0');
                          },
                          onSelectedItemChanged: (i) =>
                              _onDayChanged(i, hapticsEnabled),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _CupertinoTimeWheelSheet extends StatefulWidget {
  const _CupertinoTimeWheelSheet({
    required this.initialTime,
    required this.minuteInterval,
    required this.use24Hour,
    this.title,
    this.confirmLabel,
    this.cancelLabel,
    this.useSuperellipse,
    this.enableHaptics,
  });

  final TimeOfDay initialTime;
  final int minuteInterval;
  final bool use24Hour;
  final String? title;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool? useSuperellipse;
  final bool? enableHaptics;

  @override
  State<_CupertinoTimeWheelSheet> createState() =>
      _CupertinoTimeWheelSheetState();
}

class _CupertinoTimeWheelSheetState extends State<_CupertinoTimeWheelSheet> {
  late int _hourIndex;
  late int _minuteIndex;
  late int _periodIndex; // 0 = AM, 1 = PM

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _periodController;

  int get _minuteCount => 60 ~/ widget.minuteInterval;

  @override
  void initState() {
    super.initState();
    final snappedMinute =
        (widget.initialTime.minute ~/ widget.minuteInterval) *
            widget.minuteInterval;
    _minuteIndex = snappedMinute ~/ widget.minuteInterval;
    if (widget.use24Hour) {
      _hourIndex = widget.initialTime.hour;
      _periodIndex = 0;
    } else {
      _periodIndex = widget.initialTime.hour >= 12 ? 1 : 0;
      _hourIndex = widget.initialTime.hourOfPeriod; // 0..11 (displayed 12,1..11)
    }

    _hourController = FixedExtentScrollController(initialItem: _hourIndex);
    _minuteController = FixedExtentScrollController(initialItem: _minuteIndex);
    _periodController = FixedExtentScrollController(initialItem: _periodIndex);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  TimeOfDay _resolveTime() {
    final minute = _minuteIndex * widget.minuteInterval;
    if (widget.use24Hour) {
      return TimeOfDay(hour: _hourIndex, minute: minute);
    }
    final hour24 = (_periodIndex * 12) + _hourIndex;
    return TimeOfDay(hour: hour24, minute: minute);
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final cs = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final effectiveSuperellipse =
        widget.useSuperellipse ?? morphTheme.useSuperellipse;
    final hapticsEnabled = widget.enableHaptics ?? morphTheme.enableHaptics;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _WheelToolbar(
            title: widget.title,
            cancelLabel: widget.cancelLabel ?? localizations.cancelButtonLabel,
            confirmLabel: widget.confirmLabel ?? localizations.okButtonLabel,
            onCancel: () => Navigator.of(context).pop(),
            onConfirm: () => Navigator.of(context).pop(_resolveTime()),
          ),
          SizedBox(
            height: _kWheelHeight,
            child: Stack(
              children: <Widget>[
                _WheelHighlightBand(useSuperellipse: effectiveSuperellipse),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: _buildWheelColumn(
                          key: const ValueKey<String>(
                            'morph_time_picker_hour_wheel',
                          ),
                          controller: _hourController,
                          itemCount: widget.use24Hour ? 24 : 12,
                          textColor: cs.onSurface,
                          labelBuilder: (i) {
                            if (widget.use24Hour) {
                              return i.toString().padLeft(2, '0');
                            }
                            final h12 = i == 0 ? 12 : i;
                            return h12.toString().padLeft(2, '0');
                          },
                          onSelectedItemChanged: (i) {
                            if (hapticsEnabled) HapticFeedback.selectionClick();
                            setState(() => _hourIndex = i);
                          },
                        ),
                      ),
                      Text(
                        ':',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      Expanded(
                        child: _buildWheelColumn(
                          key: const ValueKey<String>(
                            'morph_time_picker_minute_wheel',
                          ),
                          controller: _minuteController,
                          itemCount: _minuteCount,
                          textColor: cs.onSurface,
                          labelBuilder: (i) =>
                              (i * widget.minuteInterval)
                                  .toString()
                                  .padLeft(2, '0'),
                          onSelectedItemChanged: (i) {
                            if (hapticsEnabled) HapticFeedback.selectionClick();
                            setState(() => _minuteIndex = i);
                          },
                        ),
                      ),
                      if (!widget.use24Hour)
                        Expanded(
                          child: _buildWheelColumn(
                            key: const ValueKey<String>(
                              'morph_time_picker_period_wheel',
                            ),
                            controller: _periodController,
                            itemCount: 2,
                            textColor: cs.onSurface,
                            labelBuilder: (i) => i == 0
                                ? localizations.anteMeridiemAbbreviation
                                : localizations.postMeridiemAbbreviation,
                            onSelectedItemChanged: (i) {
                              if (hapticsEnabled) {
                                HapticFeedback.selectionClick();
                              }
                              setState(() => _periodIndex = i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
