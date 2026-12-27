# morph_ui

Dual-style (**Material 3** + **Cupertino**) adaptive Flutter UI component library, designed with zero static assets and minimal dependencies for clean tree-shaking.

## Usage in Private Projects

### 1. Git dependency (`pubspec.yaml`)

```yaml
dependencies:
  morph_ui:
    git:
      url: git@github.com:<your-user>/morph_ui.git
      ref: v0.9.3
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

- `MorphThemeData` / `MorphUiStyle` / `MorphGlassEffect` / `MorphAppBarVariant` / `MorphThemePresets` / `isMorphCupertino`: Root `ThemeExtension` carrying style, glass backend, `appBarVariant` (defaults to `MorphAppBarVariant.floating` in Cupertino), optical shader settings, `enableHaptics`, `defaultSpring`, and semantic tokens (`cardRadius`, `sheetRadius`, `dialogRadius`, `pillRadius`, `hairlineWidth`).
- `MorphSurfaceGeometry` / `MorphHollowShadowPainter` / `MorphGlassRimPainter`: Shared pill, circle, rounded-rect, and superellipse path builder, even-odd hollow cutout shadow painter, and directional hairline rim painter.
- `MorphLiquidGlassShader`: Lazy loader and uniform helper for the lightweight optical refraction shader (`lib/shaders/liquid_glass.frag`, slots `2..16`). Call `MorphLiquidGlassShader.prewarm()` early when opting into `MorphGlassEffect.shader`; on Skia, Web, or while loading, `MorphGlassSurface` automatically falls back to grouped Gaussian blur.
- `MorphGlassSurface`: Pluggable dual-style surface chrome (`Material` tonal surface vs Cupertino frosted blur with Rec. 709 vibrancy saturation boost via `buildFrostedBlurFilter` and translucent `blurSigma = 12.0` default, or liquid glass shader).
- `stepSpring` / `rubberBand` / `projectReleaseIndex`: Pure Dart damped spring, symmetric hyperbolic overscroll, and velocity projection helpers.
- `MorphSlidingPillController` / `MorphSlidingGestureLayer`: Coupled 4-state spring controller and RTL-aware pointer/drag gesture layer with `PointerCancelEvent` protection.
- `MorphPressableScale` / `MorphActionOrb`: Cupertino press-scale feedback wrapper and dual-style circular action orb primitive with shared `buildAnimatedGlyph` transitions.
- `MorphScrollDirectionTracker` / `MorphChromeInsetsScope`: Vertical scroll collapse/expand state machine and lightweight inherited inset contract (`topPaddingOf`, `bottomPaddingOf`) enabling decoupled components to avoid floating top and bottom chrome.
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
- `AdaptiveMorphNavScaffold`: Responsive shell switching between `MorphFloatingNavBar` and `NavigationRail` at `railBreakpoint` (default `600dp`) while preserving body widget state and scroll positions, supporting `extendBodyBehindAppBar`, persistent `bottomAccessory` + `bottomAccessoryTray` slots (`isBottomAccessoryExpanded`, `onDismissBottomAccessory`, `hideAccessoryOnScroll`, `bottomAccessoryGap`, `bottomAccessoryMaxWidth`) with independent soft-keyboard avoidance (leaving the bottom dock stationary behind the keyboard), shared `BackdropGroup` blur, `PopScope`/Escape dismissal, and publishing combined insets to both `MorphChromeInsetsScope` and `MorphNavScope` (`topPaddingOf`, `bottomPaddingOf`, `contentPaddingOf`, `chromePaddingOf`).

## Controls Suite (`package:morph_ui/controls.dart`)

`controls.dart` provides dual-style interactive controls built directly on `foundation` primitives without any `cupertino_ui` dependency:

```dart
MorphSegmentedControl<String>(
  options: const [
    MorphSegmentOption(value: 'day', label: 'Day', icon: Icons.today_outlined),
    MorphSegmentOption(value: 'week', label: 'Week', icon: Icons.view_week_outlined),
  ],
  selectedValue: _range,
  onChanged: (value) => setState(() => _range = value),
)

MorphActionButton(
  icon: Icons.cloud_upload_outlined,
  label: 'Sync Now',
  prominence: MorphActionButtonProminence.primary,
  onPressed: _sync,
)

MorphStatusPill(
  label: 'Synced',
  tone: MorphPillTone.success,
  icon: Icons.cloud_done_outlined,
  onTap: _openSyncSettings,
)
```

- `MorphSegmentOption` / `MorphSegmentedControl`: Material 3 tonal outlined segmented bar (optional checkmark, zero blur, native ink ripples) vs Cupertino continuous superellipse sliding track (optional `useGlassTrack`, spring-driven lifted thumb, RTL mirroring, `PointerCancelEvent`-safe drag scrubbing).
- `MorphActionButton`: `primary`, `tonal`, and `subtle` action buttons in `circle` (delegating icon-only `primary`/`tonal` circles to `MorphActionOrb`) or `capsule` shapes across `small`, `medium`, and `large` presets with loading/disabled handling.
- `MorphPill` / `MorphStatusPill`: Semantic capsule badges (`neutral`, `primary`, `info`, `success`, `warning`, `error`) supporting status dots, icons, custom leading/trailing slots, tabular figures, `maxWidth` ellipsis, optional Cupertino glass surface, and tap feedback.

## Overlays Suite (`package:morph_ui/overlays.dart`)

`overlays.dart` delivers dual-style modal sheets, grouped single-select pickers, and alert dialogs with keyboard inset deduplication and zero backdrop blur in Material mode:

```dart
final picked = await showMorphOptionSheet<String>(
  context: context,
  title: 'Select Pool',
  selectedValue: _pool,
  options: const [
    MorphOptionItem(value: 'daily', label: 'Daily Essentials', section: 'Monthly'),
    MorphOptionItem(value: 'travel', label: 'Travel Fund', section: 'Projects'),
  ],
);

await showMorphDialog<bool>(
  context: context,
  builder: (ctx) => MorphAlertDialog(
    title: 'Clear Cache?',
    message: 'This action cannot be undone.',
    actions: [
      MorphDialogAction(label: 'Cancel', onPressed: () => Navigator.of(ctx).pop(false)),
      MorphDialogAction(
        label: 'Clear',
        isDestructive: true,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  ),
);
```

- `showMorphBottomSheet` / `MorphSheetScaffold` / `MorphSheetActionBar`: Unified bottom sheet host consuming keyboard `viewInsets.bottom` once, capping width to `560dp` by default on viewports `>= 600dp` (override with `double.infinity`), deduplicating drag handles, providing optional Cupertino circular close button, scrollable body, and RTL-aware pinned action bar (supporting both `primaryDestructive` and `secondaryDestructive`).
- `MorphOptionItem` / `showMorphOptionSheet`: Contiguous section-grouped picker rendering rounded M3 tonal rows vs iOS inset-grouped continuous superellipse cards with hairline dividers, disabled/destructive states, `showHeaderWhenEmpty`, empty fallback, and selected semantics.
- `showMorphDialog` / `MorphAlertDialog` / `MorphDialogAction` / `MorphDialogErrorBanner`: M3 `Dialog` (zero blur) vs Cupertino `showGeneralDialog` scale-fade alert with soft keyboard `viewInsets` avoidance, classic `0.5dp` hairline divider action bar (side-by-side for 2 actions, stacked for 1 or 3+), optional `useGlass`, and live-region inline error banner.

## Surfaces Suite (`package:morph_ui/surfaces.dart`)

`surfaces.dart` delivers zero-blur dual-style grouped cards, list rows, section headers, empty/error states, and collapsible cards — keeping `Material` inside clipped Cupertino superellipse surfaces so nested `ListTile` / `SwitchListTile` / `InkWell` widgets paint correctly without assertions:

```dart
MorphGroupedSection(
  headerTitle: 'Preferences',
  headerIcon: Icons.tune_outlined,
  footerText: 'Changes apply immediately.',
  children: [
    MorphListTile(
      icon: Icons.cloud_sync_outlined,
      title: 'Sync Status',
      showChevron: true,
      onTap: _openSync,
    ),
    MorphListTile.switchTile(
      icon: Icons.notifications_outlined,
      title: 'Notifications',
      value: _enabled,
      onChanged: (v) => setState(() => _enabled = v),
    ),
  ],
)
```

- `MorphSectionHeader`: M3 bold `titleMedium` header with primary icon vs iOS compact muted inset-grouped header (`Semantics(header: true)`).
- `MorphCard`: Lightweight zero-blur dual-style single card surface (`16dp` M3 tonal outlined card with `InkWell` vs `12dp` Cupertino continuous superellipse card with `0.5dp` hairline border and `MorphPressableScale` tap/long-press feedback).
- `MorphGroupedSection` / `MorphGroupedDividerIndent`: M3 tonal outlined card vs iOS inset-grouped continuous superellipse card with `0.5dp` hairline dividers (`adaptive`, `none`, or `leadingIcon` preset aligning with icon-bearing tiles) placed strictly between adjacent children.
- `MorphListTile` / `MorphListTile.switchTile`: M3 `InkWell` ripple vs Cupertino soft press highlight, supporting `showChevron` (RTL-aware), `destructive`, `selected`, `enabled`, `dense`, custom `titleWidget`/`subtitleWidget`, and full-row adaptive switch toggle.
- `MorphEmptyState`: Centered circular badge, title, subtitle, and recovery action (`FilledButton.tonal` vs Cupertino `MorphPressableScale` pill) supporting `isError`, `compact`, and `showCard`.
- `MorphCollapsibleCard`: Animated expand/collapse card with rotating chevron, optional `summary` / `badge` / `highlighted` emphasis, Cupertino press highlight, and zero-mutation `disableAnimations` degradation.
- `MorphCollapsibleHeader` / `MorphCollapsibleChevronPosition`: Lightweight standalone collapsible header bar designed for flattened `SliverList.builder` groups (zero child wrapping, preserving lazy rendering), supporting `showSurface`, `highlighted`, `dense`, RTL-aware leading/trailing chevron rotation, and `Semantics(expanded: ...)`.

## App Bar Suite (`package:morph_ui/app_bar.dart`)

`app_bar.dart` completes the visual closure between top navigation chrome and the floating bottom dock:

```dart
MorphAppBar(
  title: const Text('Projects'),
  leading: MorphAppBarButton.icon(
    icon: Icons.menu_rounded,
    onPressed: _openMenu,
  ),
  actions: [
    IconButton(icon: const Icon(Icons.search), onPressed: _search),
    IconButton(icon: const Icon(Icons.more_horiz), onPressed: _more),
  ],
)
```

- `MorphAppBar` / `MorphAppBarVariant` / `MorphAppBarActionsGrouping`: Implements `PreferredSizeWidget` with adaptive `centerTitle` (left-aligned in Material 3, centered in Cupertino), `scrolledUnderResetKey`, RTL-aware implied back/close/drawer actions, and theme-level `MorphThemeData.appBarVariant` switching:
  - `floating` (default in Cupertino): transparent top bar with 44dp floating liquid-glass islands (using calibrated 44dp shader defaults `bevel=9.0, refraction=5.5` and shared `BackdropGroup` blur), automatic merging of consecutive plain `actions` into a shared capsule (leaving self-surfaced items like `MorphPill` / `MorphAppBarButton` unwrapped), and scroll-driven `showTopScrim` fade protection (transparent at rest).
  - `classic`: full-width frosted glass bar + `0.5dp` hairline overlay on scroll with optional `floatingActions` capsule.
- `MorphAppBarButton` / `MorphAppBarGroup` / `MorphAppBarIsland` / `MorphAppBarChromeItem`: Dedicated top-bar chrome primitives rendering 44dp circular orbs, capsule pills (e.g. `✦ Upgrade`), and shared multi-action glass capsules in Cupertino floating mode, degrading cleanly to zero-blur native Material 3 buttons and compact rows.
- `MorphAppBarTitleButton` / `MorphAppBarTitleButtonVariant`: `capsule` (defaults to glass inside Cupertino `floating` bars; pass `useGlass: false` to disable) and `inline` (title + optional `subtitle`) dropdown triggers with tabular figures, `maxWidth` ellipsis protection, RTL mirroring, and deduplicated `Tooltip`/`Semantics` labels.

## Feedback Suite (`package:morph_ui/feedback.dart`)

`feedback.dart` delivers decoupled floating notifications that automatically avoid surrounding floating bottom chrome reported by `MorphChromeInsetsScope`:

```dart
showMorphToast(
  context,
  message: 'Entry archived',
  tone: MorphToastTone.neutral,
  actionLabel: 'Undo',
  onAction: _restoreEntry,
);
```

- `MorphToast` / `MorphToastTone` / `MorphToastHandle` / `showMorphToast`: `OverlayEntry`-based single-instance toast (new calls replace any active toast without stacking) supporting `neutral`, `success`, `warning`, and `error` tones, swipe-to-dismiss, auto-dismiss timers, `disableAnimations` degradation, `Semantics(liveRegion: true)`, RTL layout, and automatic lift above narrow expanded/compact/hidden docks, wide `NavigationRail`, safe-area padding, and soft keyboards.
- Material 3 renders high-contrast zero-blur floating snackbar surfaces; Cupertino renders continuous superellipse frosted glass capsules with semantic indicator dots/icons.

## Inputs Suite (`package:morph_ui/inputs.dart`)

`inputs.dart` provides dual-style select triggers, filter/quick-pill bars, floating capsule composers, and upward-growing composer trays:

```dart
MorphSelectField<String>(
  label: 'Building',
  icon: Icons.apartment_rounded,
  selectedValue: _building,
  active: _building != 'all',
  options: const [
    MorphOptionItem(value: 'all', label: 'All Buildings'),
    MorphOptionItem(value: 'sci', label: 'Science Hall'),
  ],
  onChanged: (v) => setState(() => _building = v),
)

MorphFilterChipBar<String>(
  selectedValue: _filter,
  onSelected: (v) => setState(() => _filter = v),
  options: const [
    MorphFilterChipOption(value: 'all', label: 'All'),
    MorphFilterChipOption(value: 'expense', label: 'Expense'),
  ],
)

MorphFloatingComposer(
  controller: _composerCtrl,
  focusNode: _composerFocus,
  tapRegionGroupId: _groupId,
  hintText: 'Quick entry: Coffee 15 + Cake 20',
  onSubmitted: (_) => _submit(),
)

MorphComposerTray(
  tapRegionGroupId: _groupId,
  footer: _quickToolbar,
  child: _livePreview,
)
```

- `MorphSelectField`: Compact (`40dp`) or regular (`48dp`) dropdown trigger opening `showMorphOptionSheet` (or a custom `onTap`), supporting `active` filter accent, disabled state, ellipsis truncation, deduplicated `Tooltip`/`Semantics`, and RTL mirroring.
- `MorphFilterChipOption` / `MorphFilterChipBar`: Supports single-select (`selectedValue`), multi-select (`selectedValues`), removable chips (`removable` + `onDeleted`), scrollable horizontal strips, equal-width expanded quick-pill rows (`scrollable: false, expanded: true`), and RTL mirroring.
- `MorphFloatingComposer` (`kMorphFloatingComposerHeight = 44.0`): Dual-style floating capsule text composer (`MorphGlassSurface` blur/calibrated shader in Cupertino joining any ancestor `BackdropGroup`, zero-blur tonal capsule in Material 3), isolating its internal `TextField` from host `InputDecorationTheme` fills/padding, supporting `leading`/`trailing`, `minLines = 1` to `maxLines = 3`, explicit `keyboardType: TextInputType.text` + `textInputAction: TextInputAction.send` defaults, `tapRegionGroupId` grouping, RTL mirroring, and focus rim feedback.
- `MorphComposerTray`: Bottom-anchored upward-growing tray container pairing a scrollable `child` preview area with an optional pinned `footer` toolbar and hairline divider, bounded safely by `maxHeight`/`maxHeightFactor` against `viewInsets.bottom`, wrapping content in `ExcludeFocus` (`preventFocusSteal`) and shared `TapRegion` (`tapRegionGroupId`), defaulting to `useGlass: false` for crisp opaque legibility (opt-in `useGlass: true` defaults to vibrant frosted `MorphGlassEffect.blur`, `blurSigma = 14.0`, unless `glassEffect` is explicitly set), with `disableAnimations` degradation.

## Pickers Suite (`package:morph_ui/pickers.dart`)

`pickers.dart` provides pure-Dart adaptive month, date, and time pickers with zero `cupertino_ui` dependency:

```dart
final month = await showMorphMonthPicker(
  context: context,
  initialMonth: const MorphMonth(2026, 12),
  hasDataIndicator: (m) => _monthsWithData.contains(m),
);

final date = await showMorphDatePicker(
  context: context,
  initialDate: DateTime.now(),
  firstDate: DateTime(2020),
  lastDate: DateTime(2035),
);

final time = await showMorphTimePicker(
  context: context,
  initialTime: const TimeOfDay(hour: 9, minute: 30),
  minuteInterval: 5,
);
```

- `MorphMonth` / `MorphMonthPickerDialog` / `showMorphMonthPicker`: 3×4 year/month grid built on `MorphAlertDialog` with RTL-aware year stepping, inline `YearPicker` switching, current-month outline highlight, and optional data indicator dots.
- `showMorphDatePicker` / `showMorphTimePicker`: Delegates to native M3 `showDatePicker`/`showTimePicker` in Material mode (zero blur) and renders pure-Dart `ListWheelScrollView` bottom sheets in Cupertino mode with dynamic leap-year/boundary clamping and 12h/24h `minuteInterval` support.
