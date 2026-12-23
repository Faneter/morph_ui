import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morph_ui/foundation.dart';

class _TestTickerProvider implements TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

void main() {
  test('stepSpring converges smoothly toward target', () {
    double value = 0.0;
    double velocity = 0.0;
    for (var i = 0; i < 120; i++) {
      final (nextVal, nextVel) = stepSpring(
        value,
        velocity,
        1.0,
        420.0,
        32.0,
        0.016,
      );
      value = nextVal;
      velocity = nextVel;
    }
    expect(value, closeTo(1.0, 0.005));
    expect(velocity.abs(), lessThan(0.05));
  });

  test('rubberBand is symmetric, bounded, and handles degenerate inputs', () {
    expect(rubberBand(0.0, 0.16, 0.35), 0.0);
    expect(rubberBand(1.0, 0.0, 0.35), 0.0);
    expect(rubberBand(1.0, 0.16, 0.0), 0.0);

    final pos = rubberBand(0.5, 0.16, 0.35);
    final neg = rubberBand(-0.5, 0.16, 0.35);
    expect(pos, closeTo(-neg, 1e-12));
    expect(pos, greaterThan(0.0));
    expect(pos, lessThan(0.16));

    final huge = rubberBand(1000.0, 0.16, 0.35);
    expect(huge, lessThan(0.16));
    expect(huge, closeTo(0.16, 1e-3));
  });

  test('projectReleaseIndex projects velocity and clamps to bounds', () {
    expect(
      projectReleaseIndex(currentPos: 0.4, velocityInItems: 0.0, maxIndex: 2),
      0,
    );
    expect(
      projectReleaseIndex(currentPos: 0.4, velocityInItems: 5.0, maxIndex: 2),
      1,
    );
    expect(
      projectReleaseIndex(currentPos: 1.9, velocityInItems: 15.0, maxIndex: 2),
      2,
    );
    expect(
      projectReleaseIndex(currentPos: 0.1, velocityInItems: -15.0, maxIndex: 2),
      0,
    );
    expect(
      projectReleaseIndex(currentPos: 1.0, velocityInItems: 3.0, maxIndex: 0),
      0,
    );
  });

  test('rawFractionFromLocalDx mirrors accurately between LTR and RTL', () {
    final ltrFirst = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      50.0,
      300.0,
      3,
      isRtl: false,
    );
    final ltrLast = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      250.0,
      300.0,
      3,
      isRtl: false,
    );
    final rtlFirst = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      250.0,
      300.0,
      3,
      isRtl: true,
    );
    final rtlLast = MorphSlidingGestureLayer.rawFractionFromLocalDx(
      50.0,
      300.0,
      3,
      isRtl: true,
    );

    expect(ltrFirst, closeTo(0.0, 1e-9));
    expect(ltrLast, closeTo(2.0, 1e-9));
    expect(rtlFirst, closeTo(0.0, 1e-9));
    expect(rtlLast, closeTo(2.0, 1e-9));
    expect(
      MorphSlidingGestureLayer.rawFractionFromLocalDx(
        50.0,
        0.0,
        3,
        isRtl: false,
      ),
      0.0,
    );
  });

  test('MorphSlidingPillController handles sub-stepping, clamping, and lift',
      () {
    final controller = MorphSlidingPillController(
      vsync: _TestTickerProvider(),
      initialIndex: 0,
      itemCount: 3,
    );
    addTearDown(controller.dispose);

    controller.applyPointerTarget(2.8);
    expect(controller.targetPosition, 2.0);
    expect(controller.targetOverscroll, greaterThan(0.0));
    expect(controller.targetOverscroll, lessThan(0.16));

    // Sub-stepped integration at max dt remains finite and converges.
    controller.setTargetLift(1.0);
    for (var i = 0; i < 40; i++) {
      controller.step(0.064);
    }
    expect(controller.position.isFinite, isTrue);
    expect(controller.position, closeTo(2.0, 0.01));
    expect(controller.lift, closeTo(1.0, 0.01));

    final geo = controller.geometryForItem(
      itemWidth: 100.0,
      trackHeight: 60.0,
    );
    expect(geo.width, greaterThan(80.0));
    expect(geo.height, greaterThan(52.0));

    // disableAnimations snaps immediately.
    controller.animateToIndex(1, disableAnimations: true);
    expect(controller.position, 1.0);
    expect(controller.trailPosition, 1.0);
    expect(controller.lift, 0.0);
    expect(controller.overscroll, 0.0);

    // updateConfig clamps position when itemCount shrinks.
    controller.animateToIndex(2, disableAnimations: true);
    controller.updateConfig(itemCount: 2);
    expect(controller.position, 1.0);
    expect(controller.targetPosition, 1.0);

    // enableLift: false keeps lift permanently at 0.
    final flat = MorphSlidingPillController(
      vsync: _TestTickerProvider(),
      initialIndex: 0,
      itemCount: 3,
      enableLift: false,
    );
    addTearDown(flat.dispose);
    flat.setTargetLift(1.0);
    expect(flat.targetLift, 0.0);
    flat.step(0.016);
    expect(flat.lift, 0.0);
  });
}
