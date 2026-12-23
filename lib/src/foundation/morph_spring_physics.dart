/// Pure Dart spring physics and projection helpers shared across sliding pill
/// controls and floating navigation indicators.
library;

/// Advances a damped harmonic oscillator by [dt] seconds using semi-implicit
/// Euler integration and returns `(nextValue, nextVelocity)`.
(double, double) stepSpring(
  double value,
  double velocity,
  double target,
  double stiffness,
  double damping,
  double dt,
) {
  final force = (target - value) * stiffness - velocity * damping;
  final nextVel = velocity + force * dt;
  final nextVal = value + nextVel * dt;
  return (nextVal, nextVel);
}

/// Applies symmetric hyperbolic rubber-banding to an overscroll [excess],
/// asymptotically approaching `±limit` controlled by [scale].
double rubberBand(double excess, double limit, double scale) {
  if (excess == 0.0 || limit <= 0.0 || scale <= 0.0) return 0.0;
  final a = excess.abs();
  return excess.sign * limit * (1.0 - 1.0 / (1.0 + a / scale));
}

/// Projects the release index from [currentPos] using [velocityInItems]
/// (items/second) across [projectionSeconds], clamped to `0..maxIndex`.
int projectReleaseIndex({
  required double currentPos,
  required double velocityInItems,
  required int maxIndex,
  double projectionSeconds = 0.06,
}) {
  if (maxIndex <= 0) return 0;
  final projected = (currentPos + velocityInItems * projectionSeconds)
      .clamp(0.0, maxIndex.toDouble());
  return projected.round().clamp(0, maxIndex);
}
