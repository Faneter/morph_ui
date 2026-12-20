import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

void main() {
  test('MorphNavThemeData defaults and totalDockHeight are consistent', () {
    const data = MorphNavThemeData();
    expect(data.style, MorphUiStyle.material);
    expect(data.glassEffect, MorphGlassEffect.blur);
    expect(data.blurSigma, 15.0);
    expect(data.shaderRefraction, 8.5);
    expect(data.shaderBevelWidth, 14.0);
    expect(data.shaderBlurRadius, 3.0);
    expect(data.shaderDispersion, 0.7);
    expect(data.shaderRimIntensity, 0.42);
    expect(data.shaderSaturation, 1.24);
    expect(data.enableDropletLens, isTrue);
    expect(data.useSuperellipse, isTrue);
    expect(data.scrollBehavior, MorphNavScrollBehavior.none);
    expect(data.barHeight, 60.0);
    expect(data.compactBarHeight, 48.0);
    expect(data.actionButtonSize, 56.0);
    expect(data.compactActionButtonSize, 48.0);
    expect(data.totalDockHeight, 78.0);

    const tallerAction = MorphNavThemeData(
      barHeight: 54.0,
      actionButtonSize: 64.0,
      topPadding: 6.0,
      bottomMargin: 10.0,
    );
    expect(tallerAction.totalDockHeight, 80.0);
  });

  test('copyWith, equality, and hashCode cover all P1 fields', () {
    const base = MorphNavThemeData();
    final updated = base.copyWith(
      style: MorphUiStyle.cupertino,
      glassEffect: MorphGlassEffect.shader,
      useSuperellipse: false,
      scrollBehavior: MorphNavScrollBehavior.hide,
      compactBarHeight: 44.0,
      compactActionButtonSize: 42.0,
      blurSigma: 24.0,
      shaderRefraction: 9.0,
      shaderBevelWidth: 14.0,
      shaderBlurRadius: 2.0,
      shaderDispersion: 1.1,
      shaderRimIntensity: 0.5,
      shaderSaturation: 1.32,
      enableDropletLens: false,
      enableHaptics: false,
      railBreakpoint: 720.0,
    );

    expect(updated, isNot(equals(base)));
    expect(updated.style, MorphUiStyle.cupertino);
    expect(updated.glassEffect, MorphGlassEffect.shader);
    expect(updated.useSuperellipse, isFalse);
    expect(updated.scrollBehavior, MorphNavScrollBehavior.hide);
    expect(updated.compactBarHeight, 44.0);
    expect(updated.compactActionButtonSize, 42.0);
    expect(updated.blurSigma, 24.0);
    expect(updated.shaderRefraction, 9.0);
    expect(updated.shaderBevelWidth, 14.0);
    expect(updated.shaderBlurRadius, 2.0);
    expect(updated.shaderDispersion, 1.1);
    expect(updated.shaderRimIntensity, 0.5);
    expect(updated.shaderSaturation, 1.32);
    expect(updated.enableDropletLens, isFalse);
    expect(updated.enableHaptics, isFalse);
    expect(updated.railBreakpoint, 720.0);

    final identicalCopy = updated.copyWith();
    expect(identicalCopy, equals(updated));
    expect(identicalCopy.hashCode, equals(updated.hashCode));
  });

  test('lerp interpolates continuous fields and switches enums at 0.5', () {
    const a = MorphNavThemeData(
      style: MorphUiStyle.material,
      glassEffect: MorphGlassEffect.blur,
      useSuperellipse: true,
      scrollBehavior: MorphNavScrollBehavior.none,
      barHeight: 60.0,
      compactBarHeight: 48.0,
      actionButtonSize: 56.0,
      compactActionButtonSize: 48.0,
      blurSigma: 10.0,
      shaderRefraction: 4.0,
      shaderBevelWidth: 10.0,
      shaderBlurRadius: 2.0,
      shaderDispersion: 0.4,
      shaderRimIntensity: 0.20,
      shaderSaturation: 1.0,
      enableDropletLens: false,
      indicatorSpring: SpringDescription(
        mass: 1.0,
        stiffness: 400.0,
        damping: 30.0,
      ),
    );
    const b = MorphNavThemeData(
      style: MorphUiStyle.cupertino,
      glassEffect: MorphGlassEffect.shader,
      useSuperellipse: false,
      scrollBehavior: MorphNavScrollBehavior.compact,
      barHeight: 70.0,
      compactBarHeight: 40.0,
      actionButtonSize: 64.0,
      compactActionButtonSize: 40.0,
      blurSigma: 22.0,
      shaderRefraction: 8.0,
      shaderBevelWidth: 18.0,
      shaderBlurRadius: 6.0,
      shaderDispersion: 1.2,
      shaderRimIntensity: 0.60,
      shaderSaturation: 1.40,
      enableDropletLens: true,
      indicatorSpring: SpringDescription(
        mass: 2.0,
        stiffness: 600.0,
        damping: 50.0,
      ),
    );

    expect(a.lerp(b, 0.0), equals(a));
    expect(a.lerp(b, 1.0), equals(b));

    final early = a.lerp(b, 0.25);
    expect(early.style, MorphUiStyle.material);
    expect(early.glassEffect, MorphGlassEffect.blur);
    expect(early.useSuperellipse, isTrue);
    expect(early.scrollBehavior, MorphNavScrollBehavior.none);
    expect(early.barHeight, 62.5);
    expect(early.compactBarHeight, 46.0);
    expect(early.actionButtonSize, 58.0);
    expect(early.compactActionButtonSize, 46.0);
    expect(early.blurSigma, 13.0);
    expect(early.shaderRefraction, closeTo(5.0, 1e-6));
    expect(early.shaderBevelWidth, closeTo(12.0, 1e-6));
    expect(early.shaderBlurRadius, closeTo(3.0, 1e-6));
    expect(early.shaderDispersion, closeTo(0.6, 1e-6));
    expect(early.shaderRimIntensity, closeTo(0.30, 1e-6));
    expect(early.shaderSaturation, closeTo(1.10, 1e-6));
    expect(early.enableDropletLens, isFalse);
    expect(early.indicatorSpring.mass, 1.25);
    expect(early.indicatorSpring.stiffness, 450.0);
    expect(early.indicatorSpring.damping, 35.0);

    final late = a.lerp(b, 0.75);
    expect(late.style, MorphUiStyle.cupertino);
    expect(late.glassEffect, MorphGlassEffect.shader);
    expect(late.useSuperellipse, isFalse);
    expect(late.scrollBehavior, MorphNavScrollBehavior.compact);
    expect(late.barHeight, 67.5);
    expect(late.compactBarHeight, 42.0);
    expect(late.actionButtonSize, 62.0);
    expect(late.compactActionButtonSize, 42.0);
    expect(late.blurSigma, 19.0);
    expect(late.shaderRefraction, closeTo(7.0, 1e-6));
    expect(late.shaderBevelWidth, closeTo(16.0, 1e-6));
    expect(late.shaderBlurRadius, closeTo(5.0, 1e-6));
    expect(late.shaderDispersion, closeTo(1.0, 1e-6));
    expect(late.shaderRimIntensity, closeTo(0.50, 1e-6));
    expect(late.shaderSaturation, closeTo(1.30, 1e-6));
    expect(late.enableDropletLens, isTrue);
    expect(late.indicatorSpring.mass, 1.75);
    expect(late.indicatorSpring.stiffness, 550.0);
    expect(late.indicatorSpring.damping, 45.0);
  });
}
