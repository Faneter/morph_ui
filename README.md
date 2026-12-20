# morph_ui

Dual-style (**Material 3** + **Cupertino**) adaptive Flutter UI component library, designed with zero static assets and minimal dependencies for clean tree-shaking.

## Usage in Private Projects

### 1. Git dependency (`pubspec.yaml`)

```yaml
dependencies:
  morph_ui:
    git:
      url: git@github.com:<your-user>/morph_ui.git
      ref: v0.1.6
```

### 2. Local development override (`pubspec_overrides.yaml`, gitignored)

```yaml
dependency_overrides:
  morph_ui:
    path: ../morph_ui
```

## Navigation Suite

Configure the active visual language once via `MorphNavThemeData`:

```dart
ThemeData(
  extensions: const [
    MorphNavThemeData(style: MorphUiStyle.cupertino),
  ],
)
```

Wrap top-level destinations with `AdaptiveMorphNavScaffold`:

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

### Components

- `MorphNavThemeData` / `MorphUiStyle` / `MorphGlassEffect` / `MorphNavScrollBehavior`: `ThemeExtension` controlling Material vs Cupertino style, glass backend (`blur` / `shader`), optical shader parameters (`shaderRefraction`, `shaderBevelWidth`, `shaderBlurRadius`, `shaderDispersion`, `shaderRimIntensity`, `shaderSaturation`), Route B overflowing refractive droplet lens (`enableDropletLens`, default `true`), superellipse corners (`useSuperellipse`, default `true`), scroll-linked dock behavior (`none` / `compact` / `hide`), expanded & compact dimensions (`barHeight`, `compactBarHeight`, `actionButtonSize`, `compactActionButtonSize`), spring physics, haptics, and rail breakpoint.
- `MorphLiquidGlassShader`: Lazy loader and uniform helper for the lightweight optical refraction shader (`lib/shaders/liquid_glass.frag`, slots `2..16`: 3D quarter-ellipse Snell refraction, continuous disc frost, Rec.709 vibrancy boost, ring-free Blinn-Phong/Fresnel + chroma-gated caustics, and optional central lens magnification for the active droplet). Call `MorphLiquidGlassShader.prewarm()` early when opting into `MorphGlassEffect.shader`; on Skia, Web, or while loading, `MorphGlassSurface` automatically falls back to grouped Gaussian blur.
- `MorphFloatingNavBar`: Dual-island floating dock with decoupled 3-layer Cupertino architecture, coupled 2nd-order spring physics (press-lift overflow, asymmetric trailing jelly, hyperbolic edge rubber-banding, zero edge jitter), on-demand Route B sibling-layer overflowing refractive droplet (falls back to pure-widget Route A when disabled or unsupported), `PointerCancelEvent` protection, `HapticFeedback`, `BackdropGroup` shared blur sampling, RTL lighting & drag mirroring, compact icon-only mode (`compact`), and optional action orb.
- `AdaptiveMorphNavScaffold`: Responsive shell switching between `MorphFloatingNavBar` and `NavigationRail` at `railBreakpoint` (default `600dp`) while preserving body widget state and scroll positions. In narrow mode, handles vertical scroll minimization (`scrollBehavior`, `scrollMinimizeThreshold`) and surfaces layout/inset state via `MorphNavScope` (`isUsingRailOf`, `isMinimizedOf`, `bottomPaddingOf`, `contentPaddingOf`).
- `MorphLazyIndexedStack`: Instantiates tabs lazily on first visit and optionally gates hidden tab rebuilds driven by a `Listenable`.
