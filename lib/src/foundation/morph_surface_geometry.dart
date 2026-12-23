import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

/// Shared geometry helpers for pill, circular, rounded-rectangle, and
/// continuous superellipse contours.
abstract final class MorphSurfaceGeometry {
  /// Builds the outer [Path] for [rect] matching either a circle, a continuous
  /// superellipse, or a standard rounded rectangle.
  static Path buildPath(
    Rect rect, {
    required bool isCircle,
    required bool useSuperellipse,
    required BorderRadius borderRadius,
    required TextDirection textDirection,
  }) {
    if (isCircle) {
      return Path()..addOval(rect);
    }
    if (useSuperellipse) {
      return RoundedSuperellipseBorder(borderRadius: borderRadius)
          .getOuterPath(rect, textDirection: textDirection);
    }
    return Path()..addRRect(borderRadius.toRRect(rect));
  }
}

/// Paints drop shadows strictly outside the surface contour using an even-odd
/// cutout so `BackdropFilter` never samples its own shadow into the glass.
class MorphHollowShadowPainter extends CustomPainter {
  const MorphHollowShadowPainter({
    required this.shadows,
    required this.isCircle,
    required this.useSuperellipse,
    required this.borderRadius,
    required this.textDirection,
  });

  final List<BoxShadow> shadows;
  final bool isCircle;
  final bool useSuperellipse;
  final BorderRadius borderRadius;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty || size.isEmpty) return;
    final rect = Offset.zero & size;
    final shapePath = MorphSurfaceGeometry.buildPath(
      rect,
      isCircle: isCircle,
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );

    double maxMargin = 0.0;
    for (final s in shadows) {
      final margin =
          s.blurRadius * 2.5 + s.spreadRadius.abs() + s.offset.distance + 4.0;
      if (margin > maxMargin) maxMargin = margin;
    }

    final cutout = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(maxMargin))
      ..addPath(shapePath, Offset.zero);

    canvas.save();
    canvas.clipPath(cutout);
    for (final s in shadows) {
      final paint = s.toPaint();
      final shadowRect = rect.shift(s.offset).inflate(s.spreadRadius);
      final shadowPath = MorphSurfaceGeometry.buildPath(
        shadowRect,
        isCircle: isCircle,
        useSuperellipse: useSuperellipse,
        borderRadius: borderRadius,
        textDirection: textDirection,
      );
      canvas.drawPath(shadowPath, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MorphHollowShadowPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection ||
        !listEquals(oldDelegate.shadows, shadows);
  }
}

/// Paints a smooth directional hairline specular rim *above* a glass tint
/// gradient, plus a subtle outer contour on light backgrounds.
class MorphGlassRimPainter extends CustomPainter {
  const MorphGlassRimPainter({
    required this.isCircle,
    required this.useSuperellipse,
    required this.borderRadius,
    required this.textDirection,
    required this.isRtl,
    required this.isDark,
    required this.drawOuterContour,
    required this.rimColor,
    required this.rimWidth,
    this.rimColors,
    this.outerContourColor,
    this.outerContourWidth = 0.75,
    this.rimInsetExtra = 0.35,
  });

  final bool isCircle;
  final bool useSuperellipse;
  final BorderRadius borderRadius;
  final TextDirection textDirection;
  final bool isRtl;
  final bool isDark;
  final bool drawOuterContour;
  final Color rimColor;
  final double rimWidth;
  final List<Color>? rimColors;
  final Color? outerContourColor;
  final double outerContourWidth;
  final double rimInsetExtra;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    final insetRect = rect.deflate(rimWidth * 0.5 + rimInsetExtra);
    final rimPath = MorphSurfaceGeometry.buildPath(
      insetRect,
      isCircle: isCircle,
      useSuperellipse: useSuperellipse,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );

    final start = isRtl ? Alignment.topRight : Alignment.topLeft;
    final end = isRtl ? Alignment.bottomLeft : Alignment.bottomRight;
    final baseAlpha = rimColor.a;
    final effectiveColors = rimColors ??
        <Color>[
          rimColor.withValues(alpha: (baseAlpha * 1.05).clamp(0.0, 1.0)),
          rimColor.withValues(alpha: (baseAlpha * 0.36).clamp(0.0, 1.0)),
          rimColor.withValues(alpha: (baseAlpha * 0.72).clamp(0.0, 1.0)),
        ];
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimWidth
      ..shader = LinearGradient(
        begin: start,
        end: end,
        colors: effectiveColors,
        stops: const <double>[0.0, 0.50, 1.0],
      ).createShader(rect);
    canvas.drawPath(rimPath, rimPaint);

    if (drawOuterContour) {
      final outerPath = MorphSurfaceGeometry.buildPath(
        rect.deflate(0.35),
        isCircle: isCircle,
        useSuperellipse: useSuperellipse,
        borderRadius: borderRadius,
        textDirection: textDirection,
      );
      final contourPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerContourWidth
        ..color = outerContourColor ??
            const Color(0xFF1E2942).withValues(alpha: 0.075);
      canvas.drawPath(outerPath, contourPaint);
    }
  }

  @override
  bool shouldRepaint(covariant MorphGlassRimPainter oldDelegate) {
    return oldDelegate.isCircle != isCircle ||
        oldDelegate.useSuperellipse != useSuperellipse ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.isDark != isDark ||
        oldDelegate.drawOuterContour != drawOuterContour ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.rimWidth != rimWidth ||
        !listEquals(oldDelegate.rimColors, rimColors) ||
        oldDelegate.outerContourColor != outerContourColor ||
        oldDelegate.outerContourWidth != outerContourWidth ||
        oldDelegate.rimInsetExtra != rimInsetExtra;
  }
}
