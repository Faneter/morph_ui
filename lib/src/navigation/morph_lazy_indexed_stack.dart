import 'package:material_ui/material_ui.dart';

/// An [IndexedStack] that lazily constructs each tab the first time it is
/// visited, keeps visited tabs mounted to preserve state and scroll position,
/// and optionally defers hidden-tab rebuilds driven by a [Listenable].
class MorphLazyIndexedStack extends StatefulWidget {
  const MorphLazyIndexedStack({
    super.key,
    required this.index,
    required this.itemCount,
    required this.itemBuilder,
    this.alignment = AlignmentDirectional.topStart,
    this.textDirection,
    this.sizing = StackFit.loose,
    this.preloadAll = false,
    this.rebuildListenable,
    this.gateHiddenRebuilds = true,
  }) : assert(itemCount >= 0, 'itemCount must be non-negative.');

  /// Index of the currently visible child.
  final int index;

  /// Total number of destination tabs.
  final int itemCount;

  /// Builder invoked lazily to create the widget for each tab index.
  final IndexedWidgetBuilder itemBuilder;

  /// How to align the non-positioned children in the stack.
  final AlignmentGeometry alignment;

  /// The text direction with which to resolve [alignment].
  final TextDirection? textDirection;

  /// How to size the non-positioned children in the stack.
  final StackFit sizing;

  /// When true, instantiates all tabs on first build instead of lazily.
  final bool preloadAll;

  /// Optional [Listenable] (e.g. a store or engine notifier) that triggers
  /// tab rebuilds. Combined with [gateHiddenRebuilds], hidden tabs only mark
  /// themselves dirty and rebuild when next shown.
  final Listenable? rebuildListenable;

  /// When true and [rebuildListenable] is non-null, offscreen tabs skip
  /// rebuilding until they become active again.
  final bool gateHiddenRebuilds;

  @override
  State<MorphLazyIndexedStack> createState() => _MorphLazyIndexedStackState();
}

class _MorphLazyIndexedStackState extends State<MorphLazyIndexedStack> {
  late List<bool> _activated;

  int get _clampedIndex =>
      widget.itemCount == 0 ? 0 : widget.index.clamp(0, widget.itemCount - 1);

  @override
  void initState() {
    super.initState();
    _activated = List<bool>.generate(
      widget.itemCount,
      (i) => widget.preloadAll || i == _clampedIndex,
    );
  }

  @override
  void didUpdateWidget(covariant MorphLazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount != oldWidget.itemCount) {
      final next = List<bool>.generate(
        widget.itemCount,
        (i) =>
            widget.preloadAll ||
            (i < _activated.length && _activated[i]),
      );
      _activated = next;
    }
    if (widget.itemCount > 0) {
      final active = _clampedIndex;
      if (widget.preloadAll) {
        for (int i = 0; i < _activated.length; i++) {
          _activated[i] = true;
        }
      } else {
        _activated[active] = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) {
      return const SizedBox.shrink();
    }
    final activeIndex = _clampedIndex;
    final listenable = widget.rebuildListenable;
    final useGate = listenable != null && widget.gateHiddenRebuilds;

    return IndexedStack(
      index: activeIndex,
      alignment: widget.alignment,
      textDirection: widget.textDirection,
      sizing: widget.sizing,
      children: List<Widget>.generate(widget.itemCount, (i) {
        if (!_activated[i]) {
          return const SizedBox.shrink();
        }
        if (useGate) {
          return _VisibilityGatedSlot(
            listenable: listenable,
            isVisible: i == activeIndex,
            itemIndex: i,
            itemBuilder: widget.itemBuilder,
          );
        }
        return widget.itemBuilder(context, i);
      }),
    );
  }
}

class _VisibilityGatedSlot extends StatefulWidget {
  const _VisibilityGatedSlot({
    required this.listenable,
    required this.isVisible,
    required this.itemIndex,
    required this.itemBuilder,
  });

  final Listenable listenable;
  final bool isVisible;
  final int itemIndex;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_VisibilityGatedSlot> createState() => _VisibilityGatedSlotState();
}

class _VisibilityGatedSlotState extends State<_VisibilityGatedSlot> {
  bool _dirty = false;
  Widget? _cached;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_handleNotify);
  }

  @override
  void didUpdateWidget(covariant _VisibilityGatedSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_handleNotify);
      widget.listenable.addListener(_handleNotify);
    }
    if (oldWidget.itemBuilder != widget.itemBuilder ||
        oldWidget.itemIndex != widget.itemIndex) {
      if (widget.isVisible) {
        _dirty = false;
        _cached = null;
      } else {
        _dirty = true;
      }
    }
    if (!oldWidget.isVisible && widget.isVisible && _dirty) {
      _dirty = false;
      _cached = null;
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_handleNotify);
    super.dispose();
  }

  void _handleNotify() {
    if (!mounted) return;
    if (widget.isVisible) {
      _dirty = false;
      _cached = null;
      setState(() {});
    } else {
      _dirty = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cached != null && (!widget.isVisible || !_dirty)) {
      return _cached!;
    }
    _cached = widget.itemBuilder(context, widget.itemIndex);
    return _cached!;
  }
}
