import 'package:material_ui/material_ui.dart';
import 'package:morph_ui/morph_ui.dart';

void main() {
  runApp(const MorphUiExampleApp());
}

enum _ActionMode { primary, tonal, hidden }

class MorphUiExampleApp extends StatefulWidget {
  const MorphUiExampleApp({super.key});

  @override
  State<MorphUiExampleApp> createState() => _MorphUiExampleAppState();
}

class _MorphUiExampleAppState extends State<MorphUiExampleApp> {
  static const List<Color> _seedColors = <Color>[
    Color(0xFF007AFF),
    Color(0xFF0F766E),
    Color(0xFF6750A4),
    Color(0xFFD9465F),
    Color(0xFFC26D00),
  ];

  MorphUiStyle _style = MorphUiStyle.cupertino;
  MorphGlassEffect _glassEffect = MorphGlassEffect.blur;
  MorphAppBarVariant _appBarVariant = MorphAppBarVariant.floating;
  bool _enableDropletLens = true;
  MorphNavScrollBehavior _scrollBehavior = MorphNavScrollBehavior.compact;
  bool _useSuperellipse = true;
  bool _rtlPreview = false;
  bool _showPersistentComposer = true;
  bool _hideComposerOnScroll = true;
  bool _composerExpanded = false;
  DateTime _composerDate = DateTime.now();
  ThemeMode _themeMode = ThemeMode.light;
  int _seedIndex = 0;
  int _selectedIndex = 0;
  _ActionMode _actionMode = _ActionMode.primary;
  bool _actionLoading = false;
  int _badgeCount = 3;

  final TextEditingController _composerCtrl = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  static const Object _composerTapGroup = 'example_composer_group';

  final List<ScrollController> _scrollControllers = List<ScrollController>.generate(
    4,
    (_) => ScrollController(),
  );

  @override
  void initState() {
    super.initState();
    MorphLiquidGlassShader.prewarm();
  }

  @override
  void dispose() {
    _composerCtrl.dispose();
    _composerFocus.dispose();
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _insertComposerToken(String token) {
    final text = _composerCtrl.text;
    final sel = _composerCtrl.selection;
    final start = sel.isValid && sel.start >= 0 ? sel.start : text.length;
    final end = sel.isValid && sel.end >= 0 ? sel.end : text.length;
    final nextText = text.replaceRange(start, end, token);
    _composerCtrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
    _composerFocus.requestFocus();
    setState(() => _composerExpanded = true);
  }

  void _dismissComposer() {
    _composerFocus.unfocus();
    setState(() => _composerExpanded = false);
  }

  void _submitComposer(BuildContext toastContext) {
    final raw = _composerCtrl.text.trim();
    if (raw.isEmpty) {
      _composerFocus.requestFocus();
      return;
    }
    final dateLabel =
        '${_composerDate.month.toString().padLeft(2, '0')}-${_composerDate.day.toString().padLeft(2, '0')}';
    _composerCtrl.clear();
    _composerFocus.unfocus();
    setState(() {
      _composerExpanded = false;
      _composerDate = DateTime.now();
    });
    showMorphToast(
      toastContext,
      message: 'Added "$raw" ($dateLabel)',
      tone: MorphToastTone.success,
    );
  }

  Future<void> _pickComposerDate(BuildContext pickerContext) async {
    final picked = await showMorphDatePicker(
      context: pickerContext,
      initialDate: _composerDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      title: 'Entry Date',
    );
    if (picked != null && mounted) {
      setState(() => _composerDate = picked);
    }
  }

  Widget _buildComposerAccessory(BuildContext innerContext) {
    final cs = Theme.of(innerContext).colorScheme;
    final hasText = _composerCtrl.text.isNotEmpty;
    return MorphFloatingComposer(
      controller: _composerCtrl,
      focusNode: _composerFocus,
      tapRegionGroupId: _composerTapGroup,
      hintText: 'Quick entry: Coffee 15 + Cake 20',
      semanticLabel: 'Quick formula composer',
      leading: Text(
        '>_',
        style: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
          fontSize: 13,
        ),
      ),
      trailing: hasText
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  tooltip: 'Clear',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 28,
                  ),
                  icon: Icon(Icons.close_rounded,
                      size: 17, color: cs.onSurfaceVariant),
                  onPressed: () {
                    _composerCtrl.clear();
                    setState(() {});
                  },
                ),
                IconButton(
                  tooltip: 'Send',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 28,
                  ),
                  icon: Icon(Icons.arrow_upward_rounded,
                      size: 18, color: cs.primary),
                  onPressed: () => _submitComposer(innerContext),
                ),
              ],
            )
          : null,
      onTap: () => setState(() => _composerExpanded = true),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _submitComposer(innerContext),
    );
  }

  Widget _buildComposerTray(BuildContext innerContext) {
    final cs = Theme.of(innerContext).colorScheme;
    final trimmed = _composerCtrl.text.trim();
    final dateLabel =
        '${_composerDate.month.toString().padLeft(2, '0')}-${_composerDate.day.toString().padLeft(2, '0')}';

    return MorphComposerTray(
      tapRegionGroupId: _composerTapGroup,
      maxHeightFactor: 0.45,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      footerPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      footer: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            MorphPill(
              size: MorphPillSize.compact,
              tone: MorphPillTone.primary,
              icon: Icons.calendar_today_rounded,
              label: dateLabel,
              tabularFigures: true,
              onTap: () => _pickComposerDate(innerContext),
            ),
            const SizedBox(width: 6),
            for (final token in const <String>[' + ', ' - ', ' * ', ' = ', ' #tag '])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: MorphPill(
                  size: MorphPillSize.compact,
                  tone: MorphPillTone.neutral,
                  label: token.trim(),
                  onTap: () => _insertComposerToken(token),
                ),
              ),
          ],
        ),
      ),
      child: trimmed.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Live Preview',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  trimmed,
                  style: TextStyle(
                    fontSize: 14,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
    );
  }

  void _scrollToTop(int index) {
    final controller = _scrollControllers[index];
    if (!controller.hasClients) return;
    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _triggerAction() async {
    if (_actionLoading) return;
    setState(() => _actionLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _actionLoading = false;
      _badgeCount += 1;
    });
  }

  Future<void> _openTabPicker(
    BuildContext context,
    List<MorphNavDestination> destinations,
  ) async {
    final chosen = await showMorphOptionSheet<int>(
      context: context,
      title: 'Switch Section',
      selectedValue: _selectedIndex,
      options: <MorphOptionItem<int>>[
        for (var i = 0; i < destinations.length; i++)
          MorphOptionItem<int>(
            value: i,
            label: destinations[i].label,
            icon: destinations[i].icon,
          ),
      ],
    );
    if (chosen != null && mounted) {
      setState(() => _selectedIndex = chosen);
    }
  }

  ThemeData _buildTheme(Brightness brightness) {
    final seed = _seedColors[_seedIndex];
    return MorphThemePresets.buildTheme(
      seedColor: seed,
      brightness: brightness,
      morphTheme: MorphThemeData(
        style: _style,
        glassEffect: _glassEffect,
        appBarVariant: _appBarVariant,
        useSuperellipse: _useSuperellipse,
      ),
      extensions: <ThemeExtension<dynamic>>[
        MorphNavThemeData(
          enableDropletLens: _enableDropletLens,
          scrollBehavior: _scrollBehavior,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <MorphNavDestination>[
      const MorphNavDestination(
        label: 'Feed',
        icon: Icons.dynamic_feed_outlined,
        selectedIcon: Icons.dynamic_feed,
      ),
      MorphNavDestination(
        label: 'Inbox',
        icon: Icons.inbox_outlined,
        selectedIcon: Icons.inbox,
        badge: _badgeCount > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$_badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
      ),
      const MorphNavDestination(
        label: 'Stats',
        icon: Icons.pie_chart_outline,
        selectedIcon: Icons.pie_chart,
      ),
      const MorphNavDestination(
        label: 'Settings',
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune,
      ),
    ];

    final MorphNavAction? action;
    switch (_actionMode) {
      case _ActionMode.hidden:
        action = null;
      case _ActionMode.primary:
        action = MorphNavAction(
          icon: Icons.add,
          tooltip: 'Add item (simulated async)',
          prominence: MorphNavActionProminence.primary,
          loading: _actionLoading,
          onPressed: _triggerAction,
        );
      case _ActionMode.tonal:
        action = MorphNavAction(
          icon: Icons.refresh,
          tooltip: 'Sync tab (simulated async)',
          prominence: MorphNavActionProminence.tonal,
          loading: _actionLoading,
          onPressed: _triggerAction,
        );
    }

    return MaterialApp(
      title: 'morph_ui Showcase',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: Directionality(
        textDirection: _rtlPreview ? TextDirection.rtl : TextDirection.ltr,
        child: Builder(
          builder: (scaffoldHostContext) => AdaptiveMorphNavScaffold(
            destinations: destinations,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            onDestinationReselected: _scrollToTop,
            action: action,
            extendBodyBehindAppBar: true,
            bottomAccessory: _showPersistentComposer
                ? _buildComposerAccessory(scaffoldHostContext)
                : null,
            bottomAccessoryTray: _showPersistentComposer
                ? _buildComposerTray(scaffoldHostContext)
                : null,
            isBottomAccessoryExpanded:
                _showPersistentComposer && _composerExpanded,
            onDismissBottomAccessory: _dismissComposer,
            hideAccessoryOnScroll: _hideComposerOnScroll,
            appBar: MorphAppBar(
            scrolledUnderGlass: true,
            scrolledUnderResetKey: _selectedIndex,
            floatingActions: true,
            title: Builder(
              builder: (barContext) => MorphAppBarTitleButton(
                icon: destinations[_selectedIndex].icon,
                label: destinations[_selectedIndex].label,
                tooltip: 'Switch section',
                onTap: () => _openTabPicker(barContext, destinations),
              ),
            ),
            actions: <Widget>[
              Builder(
                builder: (barContext) => IconButton(
                  tooltip: 'Floating AppBar Layouts',
                  icon: const Icon(Icons.view_quilt_outlined),
                  onPressed: () => Navigator.of(barContext).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const _FloatingAppBarDemoPage(),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Toggle Light / Dark',
                icon: Icon(
                  _themeMode == ThemeMode.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: () => setState(() {
                  _themeMode = _themeMode == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
                }),
              ),
            ],
          ),
          body: MorphLazyIndexedStack(
            index: _selectedIndex,
            itemCount: destinations.length,
            itemBuilder: (context, tabIndex) {
              if (tabIndex == 3) {
                return _ControlsTab(
                  controller: _scrollControllers[tabIndex],
                  style: _style,
                  glassEffect: _glassEffect,
                  appBarVariant: _appBarVariant,
                  enableDropletLens: _enableDropletLens,
                  scrollBehavior: _scrollBehavior,
                  useSuperellipse: _useSuperellipse,
                  rtlPreview: _rtlPreview,
                  showPersistentComposer: _showPersistentComposer,
                  hideComposerOnScroll: _hideComposerOnScroll,
                  actionMode: _actionMode,
                  seedColors: _seedColors,
                  seedIndex: _seedIndex,
                  onStyleChanged: (s) => setState(() => _style = s),
                  onGlassEffectChanged: (g) => setState(() => _glassEffect = g),
                  onAppBarVariantChanged: (v) =>
                      setState(() => _appBarVariant = v),
                  onDropletLensChanged: (v) =>
                      setState(() => _enableDropletLens = v),
                  onScrollBehaviorChanged: (b) =>
                      setState(() => _scrollBehavior = b),
                  onSuperellipseChanged: (v) =>
                      setState(() => _useSuperellipse = v),
                  onRtlChanged: (v) => setState(() => _rtlPreview = v),
                  onShowPersistentComposerChanged: (v) => setState(() {
                    _showPersistentComposer = v;
                    if (!v) _composerExpanded = false;
                  }),
                  onHideComposerOnScrollChanged: (v) =>
                      setState(() => _hideComposerOnScroll = v),
                  onActionModeChanged: (m) => setState(() => _actionMode = m),
                  onSeedChanged: (i) => setState(() => _seedIndex = i),
                  onClearBadge: () => setState(() => _badgeCount = 0),
                );
              }
              return _ColorfulScrollTab(
                controller: _scrollControllers[tabIndex],
                title: destinations[tabIndex].label,
                accent:
                    _seedColors[(_seedIndex + tabIndex) % _seedColors.length],
              );
            },
          ),
        ),
        ),
      ),
    );
  }
}

class _ColorfulScrollTab extends StatelessWidget {
  const _ColorfulScrollTab({
    required this.controller,
    required this.title,
    required this.accent,
  });

  final ScrollController controller;
  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isRail = MorphNavScope.isUsingRailOf(context);
    return ListView.builder(
      controller: controller,
      padding: MorphNavScope.chromePaddingOf(
        context,
        base: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      ),
      itemCount: 24,
      itemBuilder: (context, index) {
        final hue = (HSLColor.fromColor(accent).hue + index * 18) % 360;
        final cardColor =
            HSLColor.fromAHSL(1, hue, 0.58, index.isEven ? 0.50 : 0.42)
                .toColor();
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.24),
                foregroundColor: Colors.white,
                child: Text('${index + 1}'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$title Card #${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isRail
                          ? 'Wide NavigationRail mode — scroll position kept on resize'
                          : 'Scroll behind the floating dock · Tap active tab to scroll top',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ControlsTab extends StatelessWidget {
  const _ControlsTab({
    required this.controller,
    required this.style,
    required this.glassEffect,
    required this.appBarVariant,
    required this.enableDropletLens,
    required this.scrollBehavior,
    required this.useSuperellipse,
    required this.rtlPreview,
    required this.showPersistentComposer,
    required this.hideComposerOnScroll,
    required this.actionMode,
    required this.seedColors,
    required this.seedIndex,
    required this.onStyleChanged,
    required this.onGlassEffectChanged,
    required this.onAppBarVariantChanged,
    required this.onDropletLensChanged,
    required this.onScrollBehaviorChanged,
    required this.onSuperellipseChanged,
    required this.onRtlChanged,
    required this.onShowPersistentComposerChanged,
    required this.onHideComposerOnScrollChanged,
    required this.onActionModeChanged,
    required this.onSeedChanged,
    required this.onClearBadge,
  });

  final ScrollController controller;
  final MorphUiStyle style;
  final MorphGlassEffect glassEffect;
  final MorphAppBarVariant appBarVariant;
  final bool enableDropletLens;
  final MorphNavScrollBehavior scrollBehavior;
  final bool useSuperellipse;
  final bool rtlPreview;
  final bool showPersistentComposer;
  final bool hideComposerOnScroll;
  final _ActionMode actionMode;
  final List<Color> seedColors;
  final int seedIndex;
  final ValueChanged<MorphUiStyle> onStyleChanged;
  final ValueChanged<MorphGlassEffect> onGlassEffectChanged;
  final ValueChanged<MorphAppBarVariant> onAppBarVariantChanged;
  final ValueChanged<bool> onDropletLensChanged;
  final ValueChanged<MorphNavScrollBehavior> onScrollBehaviorChanged;
  final ValueChanged<bool> onSuperellipseChanged;
  final ValueChanged<bool> onRtlChanged;
  final ValueChanged<bool> onShowPersistentComposerChanged;
  final ValueChanged<bool> onHideComposerOnScrollChanged;
  final ValueChanged<_ActionMode> onActionModeChanged;
  final ValueChanged<int> onSeedChanged;
  final VoidCallback onClearBadge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      controller: controller,
      padding: MorphNavScope.chromePaddingOf(
        context,
        base: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      ),
      children: <Widget>[
        Text('UI Style', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        MorphSegmentedControl<MorphUiStyle>(
          options: const <MorphSegmentOption<MorphUiStyle>>[
            MorphSegmentOption<MorphUiStyle>(
              value: MorphUiStyle.cupertino,
              label: 'Cupertino Glass',
              icon: Icons.blur_on,
            ),
            MorphSegmentOption<MorphUiStyle>(
              value: MorphUiStyle.material,
              label: 'Material Tonal',
              icon: Icons.layers_outlined,
            ),
          ],
          selectedValue: style,
          onChanged: onStyleChanged,
        ),
        const SizedBox(height: 16),
        Text('Glass Effect (Cupertino)', style: textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          MorphLiquidGlassShader.isSupported
              ? 'Impeller shader filter active'
              : 'Shader filter unsupported on this backend — auto-falls back to blur',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        MorphSegmentedControl<MorphGlassEffect>(
          options: const <MorphSegmentOption<MorphGlassEffect>>[
            MorphSegmentOption<MorphGlassEffect>(
              value: MorphGlassEffect.blur,
              label: 'Blur',
            ),
            MorphSegmentOption<MorphGlassEffect>(
              value: MorphGlassEffect.shader,
              label: 'Liquid Shader',
            ),
          ],
          selectedValue: glassEffect,
          onChanged: onGlassEffectChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Liquid Droplet Lens (Route B)'),
          subtitle: const Text(
            'Overflowing refractive droplet on press/drag in shader mode',
          ),
          value: enableDropletLens,
          onChanged: onDropletLensChanged,
        ),
        const SizedBox(height: 16),
        Text('App Bar Variant (Cupertino)', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        MorphSegmentedControl<MorphAppBarVariant>(
          options: const <MorphSegmentOption<MorphAppBarVariant>>[
            MorphSegmentOption<MorphAppBarVariant>(
              value: MorphAppBarVariant.floating,
              label: 'Floating Islands',
            ),
            MorphSegmentOption<MorphAppBarVariant>(
              value: MorphAppBarVariant.classic,
              label: 'Classic Bar',
            ),
          ],
          selectedValue: appBarVariant,
          onChanged: onAppBarVariantChanged,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MorphActionButton(
            icon: Icons.view_quilt_outlined,
            label: 'Open Floating AppBar Layouts',
            prominence: MorphActionButtonProminence.tonal,
            size: MorphActionButtonSize.small,
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const _FloatingAppBarDemoPage(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Action Island Mode', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        MorphSegmentedControl<_ActionMode>(
          options: const <MorphSegmentOption<_ActionMode>>[
            MorphSegmentOption<_ActionMode>(
              value: _ActionMode.primary,
              label: 'Primary',
            ),
            MorphSegmentOption<_ActionMode>(
              value: _ActionMode.tonal,
              label: 'Tonal',
            ),
            MorphSegmentOption<_ActionMode>(
              value: _ActionMode.hidden,
              label: 'Hidden',
            ),
          ],
          selectedValue: actionMode,
          onChanged: onActionModeChanged,
        ),
        const SizedBox(height: 20),
        Text('Scroll Behavior', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        MorphSegmentedControl<MorphNavScrollBehavior>(
          options: const <MorphSegmentOption<MorphNavScrollBehavior>>[
            MorphSegmentOption<MorphNavScrollBehavior>(
              value: MorphNavScrollBehavior.none,
              label: 'None',
            ),
            MorphSegmentOption<MorphNavScrollBehavior>(
              value: MorphNavScrollBehavior.compact,
              label: 'Compact',
            ),
            MorphSegmentOption<MorphNavScrollBehavior>(
              value: MorphNavScrollBehavior.hide,
              label: 'Hide',
            ),
          ],
          selectedValue: scrollBehavior,
          onChanged: onScrollBehaviorChanged,
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Superellipse Corners'),
          subtitle: const Text('Continuous curvature in Cupertino glass mode'),
          value: useSuperellipse,
          onChanged: onSuperellipseChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('RTL Preview'),
          subtitle: const Text('Mirror dock, indicator, rail, and glass lighting'),
          value: rtlPreview,
          onChanged: onRtlChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Persistent Composer'),
          subtitle: const Text('Show MorphFloatingComposer & tray in bottomAccessory'),
          value: showPersistentComposer,
          onChanged: onShowPersistentComposerChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hide Composer on Scroll'),
          subtitle: const Text('Sync composer visibility with compact/hide scroll modes'),
          value: hideComposerOnScroll,
          onChanged:
              showPersistentComposer ? onHideComposerOnScrollChanged : null,
        ),
        const SizedBox(height: 20),
        Text('Seed Color', style: textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          children: List<Widget>.generate(seedColors.length, (i) {
            final selected = i == seedIndex;
            return GestureDetector(
              onTap: () => onSeedChanged(i),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: seedColors[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? Theme.of(context).colorScheme.onSurface
                        : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 18, color: Colors.white)
                    : null,
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        FilledButton.tonalIcon(
          onPressed: onClearBadge,
          icon: const Icon(Icons.done_all),
          label: const Text('Clear Inbox Badge'),
        ),
        const SizedBox(height: 28),
        const _ControlsShowcaseSection(),
        const SizedBox(height: 28),
        const _OverlaysShowcaseSection(),
        const SizedBox(height: 28),
        const _SurfacesShowcaseSection(),
        const SizedBox(height: 28),
        const _FeedbackShowcaseSection(),
        const SizedBox(height: 28),
        const _PickersInputsShowcaseSection(),
      ],
    );
  }
}

enum _RangeOption { day, week, month }

class _ControlsShowcaseSection extends StatefulWidget {
  const _ControlsShowcaseSection();

  @override
  State<_ControlsShowcaseSection> createState() =>
      _ControlsShowcaseSectionState();
}

class _ControlsShowcaseSectionState extends State<_ControlsShowcaseSection> {
  _RangeOption _range = _RangeOption.week;
  bool _syncing = false;
  int _pillTaps = 0;

  Future<void> _simulateSync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('P1 Controls Showcase', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        Text('Compact Glass Segmented Control', style: textTheme.bodySmall),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MorphSegmentedControl<_RangeOption>(
            compact: true,
            expand: false,
            useGlassTrack: true,
            options: const <MorphSegmentOption<_RangeOption>>[
              MorphSegmentOption<_RangeOption>(
                value: _RangeOption.day,
                label: 'Day',
                icon: Icons.today_outlined,
              ),
              MorphSegmentOption<_RangeOption>(
                value: _RangeOption.week,
                label: 'Week',
                icon: Icons.view_week_outlined,
              ),
              MorphSegmentOption<_RangeOption>(
                value: _RangeOption.month,
                label: 'Month',
                icon: Icons.calendar_month_outlined,
              ),
            ],
            selectedValue: _range,
            onChanged: (value) => setState(() => _range = value),
          ),
        ),
        const SizedBox(height: 16),
        Text('Action Buttons', style: textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.add,
              tooltip: 'Primary Circle',
              prominence: MorphActionButtonProminence.primary,
              onPressed: _simulateSync,
            ),
            MorphActionButton(
              icon: Icons.sync,
              tooltip: 'Tonal Circle',
              prominence: MorphActionButtonProminence.tonal,
              loading: _syncing,
              onPressed: _simulateSync,
            ),
            MorphActionButton(
              icon: Icons.tune,
              tooltip: 'Subtle Circle',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: _simulateSync,
            ),
            MorphActionButton(
              icon: Icons.cloud_upload_outlined,
              label: _syncing ? 'Syncing' : 'Sync Now',
              prominence: MorphActionButtonProminence.primary,
              loading: _syncing,
              onPressed: _simulateSync,
            ),
            MorphActionButton(
              label: 'Secondary',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () => setState(() => _pillTaps += 1),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Pills & Status Badges', style: textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final tone in MorphPillTone.values)
              MorphPill(
                label: tone.name,
                tone: tone,
                showDot: true,
              ),
            MorphStatusPill(
              label: _syncing ? 'Syncing...' : 'Synced',
              tone: _syncing ? MorphPillTone.warning : MorphPillTone.success,
              loading: _syncing,
              icon: _syncing ? null : Icons.cloud_done_outlined,
              onTap: _simulateSync,
            ),
            MorphPill(
              label: 'Taps: $_pillTaps',
              tone: MorphPillTone.primary,
              tabularFigures: true,
              useGlass: true,
              onTap: () => setState(() => _pillTaps += 1),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverlaysShowcaseSection extends StatefulWidget {
  const _OverlaysShowcaseSection();

  @override
  State<_OverlaysShowcaseSection> createState() =>
      _OverlaysShowcaseSectionState();
}

class _OverlaysShowcaseSectionState extends State<_OverlaysShowcaseSection> {
  String _selectedPool = 'daily';
  String _lastAction = 'No overlay action yet';

  Future<void> _openFormSheet() async {
    var saving = false;
    final noteController = TextEditingController();
    final saved = await showMorphBottomSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => MorphSheetScaffold(
          title: 'Quick Entry',
          subtitle: 'Keyboard-safe sheet scaffold with pinned action bar',
          footer: MorphSheetActionBar(
            secondaryLabel: 'Discard',
            secondaryDestructive: true,
            primaryLabel: saving ? 'Saving...' : 'Save',
            primaryIcon: Icons.check_rounded,
            primaryLoading: saving,
            onSecondary: () => Navigator.of(sheetCtx).pop(false),
            onPrimary: () async {
              setSheetState(() => saving = true);
              await Future<void>.delayed(const Duration(milliseconds: 700));
              if (!sheetCtx.mounted) return;
              Navigator.of(sheetCtx).pop(true);
            },
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  hintText: 'Try opening the soft keyboard',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Current pool: $_selectedPool',
                style: Theme.of(sheetCtx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
    noteController.dispose();
    if (!mounted) return;
    if (saved == true) {
      setState(() => _lastAction = 'Form sheet saved');
    }
  }

  Future<void> _openOptionSheet() async {
    final result = await showMorphOptionSheet<String>(
      context: context,
      title: 'Select Budget Pool',
      headerNote: 'Grouped options adapt to M3 tonal rows or iOS inset groups',
      selectedValue: _selectedPool,
      options: const <MorphOptionItem<String>>[
        MorphOptionItem<String>(
          value: 'daily',
          label: 'Daily Essentials',
          subtitle: 'Groceries, transit, and meals',
          icon: Icons.savings_outlined,
          section: 'Monthly Pools',
        ),
        MorphOptionItem<String>(
          value: 'flex',
          label: 'Flexible Spending',
          subtitle: 'Dining out and entertainment',
          icon: Icons.local_cafe_outlined,
          section: 'Monthly Pools',
        ),
        MorphOptionItem<String>(
          value: 'travel',
          label: 'Summer Travel',
          subtitle: 'Cross-month project fund',
          icon: Icons.flight_outlined,
          section: 'Projects',
        ),
        MorphOptionItem<String>(
          value: 'archive',
          label: 'Archive Pool',
          icon: Icons.archive_outlined,
          section: 'Projects',
          destructive: true,
        ),
      ],
    );
    if (!mounted || result == null) return;
    setState(() {
      _selectedPool = result;
      _lastAction = 'Selected option: $result';
    });
  }

  Future<void> _openDestructiveDialog() async {
    final confirmed = await showMorphDialog<bool>(
      context: context,
      builder: (ctx) => MorphAlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
        ),
        title: 'Clear Local Cache?',
        message: 'Cached entries and offline drafts will be permanently removed.',
        actions: <MorphDialogAction>[
          MorphDialogAction(
            label: 'Cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          MorphDialogAction(
            label: 'Clear',
            isDestructive: true,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      setState(() => _lastAction = 'Confirmed destructive dialog');
    }
  }

  Future<void> _openValidationDialog() async {
    final controller = TextEditingController();
    String? error;
    await showMorphDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => MorphAlertDialog(
          title: 'Rename Workspace',
          useGlass: true,
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Workspace name',
              hintText: 'Leave empty to test error banner',
              border: OutlineInputBorder(),
            ),
          ),
          errorMessage: error,
          actions: <MorphDialogAction>[
            MorphDialogAction(
              label: 'Cancel',
              onPressed: () => Navigator.of(dialogCtx).pop(),
            ),
            MorphDialogAction(
              label: 'Save',
              isDefault: true,
              onPressed: () {
                if (controller.text.trim().isEmpty) {
                  setDialogState(() => error = 'Name cannot be empty.');
                  return;
                }
                setState(
                  () => _lastAction = 'Renamed to: ${controller.text.trim()}',
                );
                Navigator.of(dialogCtx).pop();
              },
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('P2 Overlays Showcase', style: textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(_lastAction, style: textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.edit_note_rounded,
              label: 'Form Sheet',
              prominence: MorphActionButtonProminence.tonal,
              onPressed: _openFormSheet,
            ),
            MorphActionButton(
              icon: Icons.checklist_rounded,
              label: 'Option Sheet',
              prominence: MorphActionButtonProminence.tonal,
              onPressed: _openOptionSheet,
            ),
            MorphActionButton(
              icon: Icons.delete_outline_rounded,
              label: 'Confirm Dialog',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: _openDestructiveDialog,
            ),
            MorphActionButton(
              icon: Icons.error_outline_rounded,
              label: 'Error Dialog',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: _openValidationDialog,
            ),
          ],
        ),
      ],
    );
  }
}

class _SurfacesShowcaseSection extends StatefulWidget {
  const _SurfacesShowcaseSection();

  @override
  State<_SurfacesShowcaseSection> createState() =>
      _SurfacesShowcaseSectionState();
}

class _SurfacesShowcaseSectionState extends State<_SurfacesShowcaseSection> {
  bool _notificationsEnabled = true;
  bool _cardExpanded = true;
  bool _monthExpanded = true;
  bool _dateExpanded = true;
  bool _showErrorEmpty = false;
  int _tileTaps = 0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('P3 Surfaces Showcase', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        MorphGroupedSection(
          headerTitle: 'Preferences',
          headerIcon: Icons.tune_outlined,
          dividerIndentPreset: MorphGroupedDividerIndent.leadingIcon,
          footerText:
              'Material renders tonal outlined cards; Cupertino uses iOS inset-grouped sections with 0.5dp icon-aligned dividers.',
          children: <Widget>[
            MorphListTile(
              icon: Icons.cloud_sync_outlined,
              title: 'Sync Status',
              subtitle: 'Tapped $_tileTaps times',
              showChevron: true,
              onTap: () => setState(() => _tileTaps += 1),
            ),
            MorphListTile.switchTile(
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              subtitle: 'Push alerts before scheduled items',
              value: _notificationsEnabled,
              onChanged: (v) => setState(() => _notificationsEnabled = v),
            ),
            MorphListTile(
              icon: Icons.delete_outline_rounded,
              title: 'Reset Showcase State',
              destructive: true,
              onTap: () => setState(() {
                _tileTaps = 0;
                _notificationsEnabled = true;
                _showErrorEmpty = false;
              }),
            ),
          ],
        ),
        const SizedBox(height: 16),
        MorphCard(
          highlighted: _tileTaps.isOdd,
          onTap: () => setState(() => _tileTaps += 1),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.style_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'MorphCard Surface',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Zero-blur superellipse card with tactile press scale ($_tileTaps taps)',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MorphCollapsibleCard(
          title: 'Collapsible Group',
          summary: 'Animated chevron and body size transition',
          badge: const MorphPill(
            label: '3 items',
            size: MorphPillSize.compact,
            tone: MorphPillTone.primary,
          ),
          highlighted: _cardExpanded,
          expanded: _cardExpanded,
          onToggle: () => setState(() => _cardExpanded = !_cardExpanded),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              MorphListTile(
                dense: true,
                icon: Icons.meeting_room_outlined,
                title: 'Room A201',
                subtitle: '120 seats · Multimedia',
              ),
              MorphListTile(
                dense: true,
                icon: Icons.meeting_room_outlined,
                title: 'Room A204',
                subtitle: '60 seats · Seminar',
              ),
              MorphListTile(
                dense: true,
                icon: Icons.meeting_room_outlined,
                title: 'Room B108',
                subtitle: '80 seats · Lecture Hall',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MorphCollapsibleHeader(
          title: '2026-12 · 24 entries',
          summary: 'Lightweight header for flattened SliverList groups',
          badge: const MorphPill(
            label: '1 pending',
            size: MorphPillSize.compact,
            tone: MorphPillTone.warning,
          ),
          highlighted: true,
          expanded: _monthExpanded,
          onToggle: () => setState(() => _monthExpanded = !_monthExpanded),
        ),
        if (_monthExpanded) ...<Widget>[
          const SizedBox(height: 6),
          MorphCollapsibleHeader(
            title: 'Dec 23 · 2 entries',
            showSurface: false,
            dense: true,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            expanded: _dateExpanded,
            onToggle: () => setState(() => _dateExpanded = !_dateExpanded),
          ),
          if (_dateExpanded)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 2),
              child: Text(
                'Flat rows render directly inside the parent list without box-card nesting.',
              ),
            ),
        ],
        const SizedBox(height: 16),
        MorphEmptyState(
          icon: _showErrorEmpty
              ? Icons.error_outline_rounded
              : Icons.inbox_outlined,
          title: _showErrorEmpty ? 'Failed to Sync Data' : 'All Caught Up',
          subtitle: _showErrorEmpty
              ? 'Check your connection and retry.'
              : 'Tap below to preview the error state.',
          isError: _showErrorEmpty,
          compact: true,
          actionLabel: _showErrorEmpty ? 'Retry' : 'Preview Error State',
          actionIcon:
              _showErrorEmpty ? Icons.refresh_rounded : Icons.warning_amber_rounded,
          onAction: () => setState(() => _showErrorEmpty = !_showErrorEmpty),
        ),
      ],
    );
  }
}

class _FeedbackShowcaseSection extends StatelessWidget {
  const _FeedbackShowcaseSection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('P4 App Bar & Feedback Showcase', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        MorphAppBarTitleButton(
          label: 'Week 8 · Current',
          subtitle: 'Dec 21 - Dec 27',
          variant: MorphAppBarTitleButtonVariant.inline,
          tabularFigures: true,
          tooltip: 'Preview inline title trigger',
          onTap: () => showMorphToast(
            context,
            message: 'Inline title button tapped',
            tone: MorphToastTone.neutral,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.info_outline_rounded,
              label: 'Neutral',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () => showMorphToast(
                context,
                message: 'Draft saved locally',
                tone: MorphToastTone.neutral,
              ),
            ),
            MorphActionButton(
              icon: Icons.check_circle_outline_rounded,
              label: 'Success',
              prominence: MorphActionButtonProminence.tonal,
              onPressed: () => showMorphToast(
                context,
                message: 'Synced with cloud',
                tone: MorphToastTone.success,
              ),
            ),
            MorphActionButton(
              icon: Icons.warning_amber_rounded,
              label: 'Warning',
              prominence: MorphActionButtonProminence.tonal,
              onPressed: () => showMorphToast(
                context,
                message: '2 pending items need review',
                tone: MorphToastTone.warning,
              ),
            ),
            MorphActionButton(
              icon: Icons.error_outline_rounded,
              label: 'Error',
              prominence: MorphActionButtonProminence.subtle,
              onPressed: () => showMorphToast(
                context,
                message: 'Connection timed out',
                tone: MorphToastTone.error,
              ),
            ),
            MorphActionButton(
              icon: Icons.undo_rounded,
              label: 'With Action',
              prominence: MorphActionButtonProminence.primary,
              onPressed: () => showMorphToast(
                context,
                message: 'Item archived',
                tone: MorphToastTone.neutral,
                actionLabel: 'Undo',
                onAction: () => showMorphToast(
                  context,
                  message: 'Item restored',
                  tone: MorphToastTone.success,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PickersInputsShowcaseSection extends StatefulWidget {
  const _PickersInputsShowcaseSection();

  @override
  State<_PickersInputsShowcaseSection> createState() =>
      _PickersInputsShowcaseSectionState();
}

class _PickersInputsShowcaseSectionState
    extends State<_PickersInputsShowcaseSection> {
  String _filterType = 'all';
  bool _hasActiveTag = true;
  String _quickDate = 'today';
  String _building = 'all';
  MorphMonth _selectedMonth = MorphMonth.fromDateTime(DateTime.now());
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 30);

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickMonth() async {
    final picked = await showMorphMonthPicker(
      context: context,
      initialMonth: _selectedMonth,
      hasDataIndicator: (m) => m.month.isOdd,
    );
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
      showMorphToast(context, message: 'Month: ${picked.formatIso()}');
    }
  }

  Future<void> _pickDate() async {
    final picked = await showMorphDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      title: 'Select Date',
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      showMorphToast(context, message: 'Date: ${_formatDate(picked)}');
    }
  }

  Future<void> _pickTime() async {
    final picked = await showMorphTimePicker(
      context: context,
      initialTime: _selectedTime,
      minuteInterval: 5,
      title: 'Select Time',
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
      showMorphToast(context, message: 'Time: ${_formatTime(picked)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('P5 Inputs & Pickers Showcase', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        MorphFilterChipBar<String>(
          selectedValue: _filterType,
          onSelected: (v) => setState(() => _filterType = v),
          options: <MorphFilterChipOption<String>>[
            const MorphFilterChipOption<String>(value: 'all', label: 'All'),
            const MorphFilterChipOption<String>(
              value: 'expense',
              label: 'Expense',
              icon: Icons.south_east_rounded,
            ),
            const MorphFilterChipOption<String>(
              value: 'income',
              label: 'Income',
              icon: Icons.north_east_rounded,
            ),
            if (_hasActiveTag)
              MorphFilterChipOption<String>(
                value: 'tag',
                label: '#Travel',
                removable: true,
                onDeleted: () => setState(() => _hasActiveTag = false),
              ),
          ],
          trailing: !_hasActiveTag
              ? MorphPill(
                  label: 'Restore tag',
                  size: MorphPillSize.compact,
                  onTap: () => setState(() => _hasActiveTag = true),
                )
              : null,
        ),
        const SizedBox(height: 12),
        MorphFilterChipBar<String>(
          scrollable: false,
          expanded: true,
          dense: true,
          selectedValue: _quickDate,
          onSelected: (v) => setState(() => _quickDate = v),
          options: const <MorphFilterChipOption<String>>[
            MorphFilterChipOption<String>(value: 'today', label: 'Today'),
            MorphFilterChipOption<String>(value: 'tmr', label: 'Tomorrow'),
            MorphFilterChipOption<String>(value: 'day2', label: 'In 2 Days'),
          ],
        ),
        const SizedBox(height: 12),
        MorphSelectField<String>(
          label: 'Building Filter',
          icon: Icons.apartment_rounded,
          selectedValue: _building,
          active: _building != 'all',
          options: const <MorphOptionItem<String>>[
            MorphOptionItem<String>(value: 'all', label: 'All Buildings'),
            MorphOptionItem<String>(value: 'sci', label: 'Science Hall'),
            MorphOptionItem<String>(value: 'lib', label: 'Main Library'),
            MorphOptionItem<String>(value: 'eng', label: 'Engineering Block'),
          ],
          onChanged: (v) => setState(() => _building = v),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            MorphActionButton(
              icon: Icons.calendar_view_month_rounded,
              label: _selectedMonth.formatIso(),
              prominence: MorphActionButtonProminence.tonal,
              onPressed: _pickMonth,
            ),
            MorphActionButton(
              icon: Icons.calendar_today_outlined,
              label: _formatDate(_selectedDate),
              prominence: MorphActionButtonProminence.tonal,
              onPressed: _pickDate,
            ),
            MorphActionButton(
              icon: Icons.schedule_rounded,
              label: _formatTime(_selectedTime),
              prominence: MorphActionButtonProminence.tonal,
              onPressed: _pickTime,
            ),
          ],
        ),
      ],
    );
  }
}

class _FloatingAppBarDemoPage extends StatefulWidget {
  const _FloatingAppBarDemoPage();

  @override
  State<_FloatingAppBarDemoPage> createState() =>
      _FloatingAppBarDemoPageState();
}

class _FloatingAppBarDemoPageState extends State<_FloatingAppBarDemoPage> {
  int _layout = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = MediaQuery.paddingOf(context).top + kToolbarHeight;

    final appBar = _layout == 0
        ? MorphAppBar(
            variant: MorphAppBarVariant.floating,
            scrolledUnderResetKey: _layout,
            leading: MorphAppBarButton.icon(
              icon: Icons.arrow_back_ios_new_rounded,
              iconSize: 18,
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
            ),
            title: const Text('Projects'),
            actions: <Widget>[
              MorphAppBarButton.icon(
                icon: Icons.add,
                tooltip: 'New project',
                onPressed: () => showMorphToast(
                  context,
                  message: 'Tapped New project',
                ),
              ),
            ],
          )
        : MorphAppBar(
            variant: MorphAppBarVariant.floating,
            scrolledUnderResetKey: _layout,
            leading: MorphAppBarButton.icon(
              icon: Icons.arrow_back_ios_new_rounded,
              iconSize: 18,
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
            ),
            centerTitle: false,
            title: MorphAppBarButton.pill(
              icon: Icons.auto_awesome,
              label: 'Upgrade',
              foregroundColor: cs.primary,
              onPressed: () => showMorphToast(
                context,
                message: 'Tapped Upgrade pill',
              ),
            ),
            actions: <Widget>[
              MorphAppBarButton.icon(
                icon: Icons.chat_bubble_outline_rounded,
                tooltip: 'Temporary chat',
                onPressed: () => showMorphToast(
                  context,
                  message: 'Tapped Temporary chat',
                ),
              ),
            ],
          );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: appBar,
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 32),
        children: <Widget>[
          MorphSegmentedControl<int>(
            options: const <MorphSegmentOption<int>>[
              MorphSegmentOption<int>(value: 0, label: 'Projects'),
              MorphSegmentOption<int>(value: 1, label: 'Chat Pill'),
            ],
            selectedValue: _layout,
            onChanged: (v) => setState(() => _layout = v),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < 14; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MorphCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Scrollable Card ${i + 1}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Scroll upward to inspect the 44dp floating glass islands and top fade scrim.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
