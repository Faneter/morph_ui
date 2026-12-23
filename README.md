# morph_ui

Dual-style (**Material 3** + **Cupertino**) adaptive Flutter UI component library, designed with zero static assets and minimal dependencies for clean tree-shaking.

## Usage in Private Projects

### 1. Git dependency (`pubspec.yaml`)

```yaml
dependencies:
  morph_ui:
    git:
      url: git@github.com:<your-user>/morph_ui.git
      ref: v0.2.0
```

### 2. Local development override (`pubspec_overrides.yaml`, gitignored)

```yaml
dependency_overrides:
  morph_ui:
    path: ../morph_ui
```

## Foundation Layer (`package:morph_ui/foundation.dart`)

Configure the global visual language, optical parameters, and semantic radius/hairline tokens once with `MorphThemeData` (or the `MorphThemePresets.buildTheme` / `applyCupertinoDefaults` helpers):

```dart
ThemeData theme = MorphThemePresets.buildTheme(
  seedColor: const Color(0xFF007AFF),
  brightness: Brightness.light,
  morphTheme: const MorphThemeData(
    style: MorphUiStyle.cupertino,
    glassEffect: MorphGlassEffect.blur,
    useSuperellipse: true,
  ),
  extensions: const [
    MorphNavThemeData(scrollBehavior: MorphNavScrollBehavior.compact),
  ],
);
```

Global style and optical fields follow strict resolution precedence for backwards compatibility with `v0.1.x` consumers:

```text
component explicit override > MorphNavThemeData override > MorphThemeData > library defaults
```

- `MorphThemeData` / `MorphUiStyle` / `MorphGlassEffect` / `MorphThemePresets` / `isMorphCupertino`: Root `ThemeExtension` carrying style, glass backend, optical shader settings, `enableHaptics`, `defaultSpring`, and semantic tokens (`cardRadius`, `sheetRadius`, `dialogRadius`, `pillRadius`, `hairlineWidth`).
- `MorphSurfaceGeometry` / `MorphHollowShadowPainter` / `MorphGlassRimPainter`: Shared pill, circle, rounded-rect, and superellipse path builder, even-odd hollow cutout shadow painter, and directional hairline rim painter.
- `MorphLiquidGlassShader`: Lazy loader and uniform helper for the lightweight optical refraction shader (`lib/shaders/liquid_glass.frag`, slots `2..16`). Call `MorphLiquidGlassShader.prewarm()` early when opting into `MorphGlassEffect.shader`; on Skia, Web, or while loading, `MorphGlassSurface` automatically falls back to grouped Gaussian blur.
- `MorphGlassSurface`: Pluggable dual-style surface chrome (`Material` tonal surface vs Cupertino frosted blur or liquid glass shader).
- `stepSpring` / `rubberBand` / `projectReleaseIndex`: Pure Dart damped spring, symmetric hyperbolic overscroll, and velocity projection helpers.
- `MorphSlidingPillController` / `MorphSlidingGestureLayer`: Coupled 4-state spring controller and RTL-aware pointer/drag gesture layer with `PointerCancelEvent` protection.
- `MorphPressableScale` / `MorphActionOrb`: Cupertino press-scale feedback wrapper and dual-style circular action orb primitive with shared `buildAnimatedGlyph` transitions.
- `MorphScrollDirectionTracker` / `MorphChromeInsetsScope`: Vertical scroll collapse/expand state machine and lightweight inherited inset contract enabling decoupled components to avoid floating chrome.
- `MorphLazyIndexedStack`: Instantiates tabs lazily on first visit and optionally gates hidden tab rebuilds driven by a `Listenable`.

## Navigation Suite (`package:morph_ui/navigation.dart`)

`navigation.dart` re-exports compatible foundation symbols (`MorphUiStyle`, `MorphGlassEffect`, `MorphGlassSurface`, `MorphLiquidGlassShader`, `MorphLazyIndexedStack`, `isMorphCupertino`) alongside navigation APIs:

```dart
AdaptiveMorphNavScaffold(
  selectedIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
  onDestinationReselected: _scrollToTop,
  destinations: const [
    MorphNavDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    MorphNavDestination(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ],
  action: MorphNavAction(
    icon: Icons.add,
    tooltip: 'Create',
    prominence: MorphNavActionProminence.primary,
    onPressed: _create,
  ),
  body: MorphLazyIndexedStack(
    index: _index,
    itemCount: 2,
    itemBuilder: (context, i) => ...,
  ),
)
```

- `MorphNavThemeData` / `MorphNavScrollBehavior`: Navigation-specific `ThemeExtension` (scroll behavior, expanded/compact dimensions, margins, droplet lens toggle, rail breakpoint) with optional overrides for global `MorphThemeData` fields.
- `MorphFloatingNavBar`: Dual-island floating dock built on `MorphGlassSurface`, `MorphSlidingPillController`, `MorphSlidingGestureLayer`, and `MorphActionOrb`, supporting Route A/B overflowing liquid droplets, `BackdropGroup` shared blur, RTL mirroring, and compact icon-only mode.
- `AdaptiveMorphNavScaffold`: Responsive shell switching between `MorphFloatingNavBar` and `NavigationRail` at `railBreakpoint` (default `600dp`) while preserving body widget state and scroll positions, publishing insets to both `MorphChromeInsetsScope` and `MorphNavScope`.
