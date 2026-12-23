import 'package:flutter_test/flutter_test.dart';
import 'package:morph_ui/foundation.dart';

void main() {
  test('collapses past threshold, resets on reversal, and expands on scroll up',
      () {
    final tracker = MorphScrollDirectionTracker(threshold: 28.0);
    expect(tracker.isCollapsed, isFalse);

    // Below threshold stays expanded.
    expect(
      tracker.handleScrollUpdate(
        pixels: 100.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: 20.0,
      ),
      isFalse,
    );
    expect(tracker.isCollapsed, isFalse);

    // Reversing direction clears positive accumulator so next +20 does not collapse.
    expect(
      tracker.handleScrollUpdate(
        pixels: 95.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: -5.0,
      ),
      isFalse,
    );
    expect(
      tracker.handleScrollUpdate(
        pixels: 115.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: 20.0,
      ),
      isFalse,
    );
    expect(tracker.isCollapsed, isFalse);

    // Exceeding threshold collapses.
    expect(
      tracker.handleScrollUpdate(
        pixels: 125.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: 10.0,
      ),
      isTrue,
    );
    expect(tracker.isCollapsed, isTrue);

    // Scrolling up past threshold expands.
    expect(
      tracker.handleScrollUpdate(
        pixels: 90.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: -30.0,
      ),
      isTrue,
    );
    expect(tracker.isCollapsed, isFalse);
  });

  test('auto-expands near top, ignores bottom overscroll, and reset expands',
      () {
    final tracker = MorphScrollDirectionTracker(threshold: 20.0);

    // Ignore bottom overscroll.
    expect(
      tracker.handleScrollUpdate(
        pixels: 1000.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: 50.0,
      ),
      isFalse,
    );
    expect(tracker.isCollapsed, isFalse);

    // Collapse mid-scroll.
    expect(
      tracker.handleScrollUpdate(
        pixels: 300.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: 25.0,
      ),
      isTrue,
    );
    expect(tracker.isCollapsed, isTrue);

    // Returning within top tolerance automatically expands.
    expect(
      tracker.handleScrollUpdate(
        pixels: 2.0,
        minScrollExtent: 0.0,
        maxScrollExtent: 1000.0,
        delta: -1.0,
      ),
      isTrue,
    );
    expect(tracker.isCollapsed, isFalse);

    // Reset expands when collapsed and returns false when already expanded.
    expect(tracker.reset(), isFalse);
    tracker.handleScrollUpdate(
      pixels: 300.0,
      minScrollExtent: 0.0,
      maxScrollExtent: 1000.0,
      delta: 25.0,
    );
    expect(tracker.isCollapsed, isTrue);
    expect(tracker.reset(), isTrue);
    expect(tracker.isCollapsed, isFalse);
  });
}
