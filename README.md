# morph_ui

Dual-style (**Material 3** + **Cupertino**) adaptive Flutter UI component library, designed with zero static assets and minimal dependencies for clean tree-shaking.

## Usage in Private Projects

### 1. Git dependency (`pubspec.yaml`)

```yaml
dependencies:
  morph_ui:
    git:
      url: git@github.com:<your-user>/morph_ui.git
      ref: v0.1.0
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

- `MorphNavThemeData` / `MorphUiStyle` / `MorphGlassEffect`: `ThemeExtension` controlling Material vs Cupertino style, dimensions, spring physics, haptics, and rail breakpoint.
- `MorphFloatingNavBar`: Dual-island floating dock with continuous spring-driven drag snapping, `HapticFeedback`, `BackdropGroup` shared blur sampling, RTL support, and optional action orb.
- `AdaptiveMorphNavScaffold`: Responsive shell switching between `MorphFloatingNavBar` and `NavigationRail` at `railBreakpoint` (default `600dp`) while preserving body widget state and scroll positions, and surfacing bottom insets via `MorphNavScope`.
- `MorphLazyIndexedStack`: Instantiates tabs lazily on first visit and optionally gates hidden tab rebuilds driven by a `Listenable`.
