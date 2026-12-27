import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../foundation/morph_glass_surface.dart';
import '../foundation/morph_theme.dart';

/// Default single-line outer height for [MorphFloatingComposer], aligned with
/// 44dp floating top-bar chrome.
const double kMorphFloatingComposerHeight = 44.0;

/// Calibrated 44dp optical shader defaults shared with floating chrome.
const double _kComposerShaderBevelWidth = 9.0;
const double _kComposerShaderRefraction = 5.5;
const double _kComposerShaderBlurRadius = 2.5;
const double _kComposerShaderDispersion = 0.50;
const double _kComposerShaderRimIntensity = 0.40;
const double _kComposerShaderSaturation = 1.20;

/// Dual-style floating capsule text composer designed to dock above
/// `MorphFloatingNavBar` or float directly above the soft keyboard.
///
/// - In [MorphUiStyle.cupertino], renders a [MorphGlassSurface] using grouped
///   frosted blur (joining any enclosing [BackdropGroup] when
///   [useBackdropGroup] is `true`) or the calibrated 44dp optical refraction
///   shader.
/// - In [MorphUiStyle.material], renders a zero-blur tonal elevated capsule
///   with a subtle focus outline.
///
/// Explicitly defaults [keyboardType] to [TextInputType.text] and
/// [textInputAction] to [TextInputAction.send] even when [maxLines] is greater
/// than `1`, preventing third-party keyboards from silently replacing the
/// submit key with a newline key.
class MorphFloatingComposer extends StatefulWidget {
  const MorphFloatingComposer({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.leading,
    this.trailing,
    this.minLines = 1,
    this.maxLines = 3,
    this.height = kMorphFloatingComposerHeight,
    this.padding,
    this.borderRadius,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.send,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.onTapOutside,
    this.tapRegionGroupId,
    this.textStyle,
    this.hintStyle,
    this.backgroundColor,
    this.semanticLabel,
    this.style,
    this.glassEffect,
    this.blurSigma,
    this.useSuperellipse,
    this.useBackdropGroup = true,
  })  : assert(minLines >= 1, 'minLines must be at least 1.'),
        assert(
          maxLines == null || maxLines >= minLines,
          'maxLines must be null or greater than or equal to minLines.',
        ),
        assert(height > 0, 'height must be greater than zero.');

  /// Optional text editing controller bound to the underlying [TextField].
  final TextEditingController? controller;

  /// Optional focus node controlling input focus. When omitted, an internal
  /// [FocusNode] is created and disposed automatically.
  final FocusNode? focusNode;

  /// Placeholder hint text shown when empty.
  final String? hintText;

  /// Optional widget rendered at the leading edge of the capsule.
  final Widget? leading;

  /// Optional widget rendered at the trailing edge of the capsule (for example
  /// clear and inline send buttons when non-empty).
  final Widget? trailing;

  /// Minimum visible lines. Defaults to `1`.
  final int minLines;

  /// Maximum visible lines before scrolling internally. Defaults to `3`.
  final int? maxLines;

  /// Minimum single-line outer height of the capsule. Defaults to `44.0`.
  final double height;

  /// Optional inner padding override around the input row.
  final EdgeInsetsGeometry? padding;

  /// Optional border radius override. Defaults to `BorderRadius.circular(height / 2)`.
  final BorderRadius? borderRadius;

  /// Soft keyboard type. Defaults to [TextInputType.text] so multi-line
  /// composers keep an explicit submit action key on mobile keyboards.
  final TextInputType keyboardType;

  /// Keyboard action button label. Defaults to [TextInputAction.send].
  final TextInputAction textInputAction;

  /// Text capitalization mode.
  final TextCapitalization textCapitalization;

  /// Optional input formatters passed to the [TextField].
  final List<TextInputFormatter>? inputFormatters;

  /// Whether the composer accepts input.
  final bool enabled;

  /// Whether the text field is read-only.
  final bool readOnly;

  /// Whether the composer requests focus when first mounted.
  final bool autofocus;

  /// Whether autocorrect is enabled.
  final bool autocorrect;

  /// Whether keyboard suggestions are enabled.
  final bool enableSuggestions;

  /// Called when the text changes.
  final ValueChanged<String>? onChanged;

  /// Called when the user presses the keyboard submit action key.
  final ValueChanged<String>? onSubmitted;

  /// Called when the text field is tapped.
  final VoidCallback? onTap;

  /// Called when the user taps outside the [tapRegionGroupId] region.
  final TapRegionCallback? onTapOutside;

  /// Shared [TapRegion] group identifier linking this composer with an
  /// accompanying [MorphComposerTray] or accessory bar. Defaults to
  /// [EditableText].
  final Object? tapRegionGroupId;

  /// Optional style override for input text.
  final TextStyle? textStyle;

  /// Optional style override for [hintText].
  final TextStyle? hintStyle;

  /// Optional surface background tint/fill override.
  final Color? backgroundColor;

  /// Optional accessibility label for the input field.
  final String? semanticLabel;

  /// Optional design style overriding [MorphThemeData.style].
  final MorphUiStyle? style;

  /// Optional glass effect overriding [MorphThemeData.glassEffect].
  final MorphGlassEffect? glassEffect;

  /// Optional blur sigma overriding [MorphThemeData.blurSigma].
  final double? blurSigma;

  /// Optional superellipse corner override taking precedence over
  /// [MorphThemeData.useSuperellipse].
  final bool? useSuperellipse;

  /// Whether Cupertino blur mode joins an ancestor [BackdropGroup].
  final bool useBackdropGroup;

  @override
  State<MorphFloatingComposer> createState() => _MorphFloatingComposerState();
}

class _MorphFloatingComposerState extends State<MorphFloatingComposer> {
  FocusNode? _internalFocusNode;
  late FocusNode _effectiveFocusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _attachFocusNode(widget.focusNode);
  }

  @override
  void didUpdateWidget(covariant MorphFloatingComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _effectiveFocusNode.removeListener(_handleFocusChange);
      if (oldWidget.focusNode == null) {
        _internalFocusNode?.dispose();
        _internalFocusNode = null;
      }
      _attachFocusNode(widget.focusNode);
    }
  }

  void _attachFocusNode(FocusNode? externalNode) {
    if (externalNode != null) {
      _effectiveFocusNode = externalNode;
    } else {
      _internalFocusNode ??= FocusNode(debugLabel: 'MorphFloatingComposer');
      _effectiveFocusNode = _internalFocusNode!;
    }
    _isFocused = _effectiveFocusNode.hasFocus;
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    final nextFocused = _effectiveFocusNode.hasFocus;
    if (nextFocused != _isFocused && mounted) {
      setState(() => _isFocused = nextFocused);
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final morphTheme = MorphThemeData.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isCupertino = isMorphCupertino(context, override: widget.style);
    final effectiveEffect = widget.glassEffect ?? morphTheme.glassEffect;
    final effectiveRadius =
        widget.borderRadius ?? BorderRadius.circular(widget.height / 2);
    final effectiveGroupId = widget.tapRegionGroupId ?? EditableText;
    final isShader = effectiveEffect == MorphGlassEffect.shader;

    final List<Color>? cupertinoGradientColors;
    if (widget.backgroundColor != null) {
      final bg = widget.backgroundColor!;
      cupertinoGradientColors = <Color>[
        bg,
        bg.withValues(alpha: (bg.a * 0.84).clamp(0.0, 1.0)),
      ];
    } else if (isShader) {
      cupertinoGradientColors = isDark
          ? <Color>[
              const Color(0xFF2C2C2E).withValues(alpha: 0.50),
              const Color(0xFF1C1C1E).withValues(alpha: 0.34),
            ]
          : <Color>[
              Colors.white.withValues(alpha: 0.42),
              Colors.white.withValues(alpha: 0.28),
            ];
    } else {
      cupertinoGradientColors = isDark
          ? <Color>[
              const Color(0xFF2C2C2E).withValues(alpha: 0.72),
              const Color(0xFF1C1C1E).withValues(alpha: 0.58),
            ]
          : <Color>[
              Colors.white.withValues(alpha: 0.68),
              Colors.white.withValues(alpha: 0.54),
            ];
    }

    final cupertinoBorderColor = _isFocused
        ? cs.primary.withValues(alpha: isDark ? 0.65 : 0.55)
        : Colors.white.withValues(alpha: isDark ? 0.24 : 0.80);

    final effectivePadding = widget.padding ??
        EdgeInsetsDirectional.only(
          start: widget.leading != null ? 10.0 : 16.0,
          end: widget.trailing != null ? 8.0 : 16.0,
        );

    final resolvedTextStyle = widget.textStyle ??
        theme.textTheme.bodyMedium?.copyWith(
          fontSize: 15.0,
          height: 1.3,
          color: widget.enabled
              ? cs.onSurface
              : cs.onSurface.withValues(alpha: 0.38),
        ) ??
        TextStyle(
          fontSize: 15.0,
          height: 1.3,
          color: widget.enabled
              ? cs.onSurface
              : cs.onSurface.withValues(alpha: 0.38),
        );

    final resolvedHintStyle = widget.hintStyle ??
        resolvedTextStyle.copyWith(
          color: cs.onSurfaceVariant.withValues(alpha: isDark ? 0.72 : 0.68),
        );

    final textField = TextField(
      controller: widget.controller,
      focusNode: _effectiveFocusNode,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      textAlignVertical: TextAlignVertical.center,
      inputFormatters: widget.inputFormatters,
      groupId: effectiveGroupId,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      onTapOutside: widget.onTapOutside,
      style: resolvedTextStyle,
      cursorColor: cs.primary,
      decoration: InputDecoration(
        isDense: true,
        isCollapsed: true,
        filled: false,
        fillColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        border: InputBorder.none,
        focusedBorder: InputBorder.none,
        enabledBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        hintText: widget.hintText,
        hintStyle: resolvedHintStyle,
      ),
    );

    final isolatedTextField = Theme(
      data: theme.copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          filled: false,
          fillColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          isDense: true,
          isCollapsed: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
      child: textField,
    );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (widget.leading != null) ...<Widget>[
          widget.leading!,
          const SizedBox(width: 8.0),
        ],
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: isolatedTextField,
          ),
        ),
        if (widget.trailing != null) ...<Widget>[
          const SizedBox(width: 6.0),
          widget.trailing!,
        ],
      ],
    );

    Widget content = Material(
      type: MaterialType.transparency,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.height),
        child: Padding(
          padding: effectivePadding,
          child: row,
        ),
      ),
    );

    if (widget.semanticLabel != null) {
      content = Semantics(
        label: widget.semanticLabel,
        child: content,
      );
    }

    final surface = MorphGlassSurface(
      style: widget.style,
      glassEffect: widget.glassEffect,
      blurSigma: widget.blurSigma,
      useSuperellipse: widget.useSuperellipse,
      useBackdropGroup: widget.useBackdropGroup,
      borderRadius: effectiveRadius,
      shaderBevelWidth: _kComposerShaderBevelWidth,
      shaderRefraction: _kComposerShaderRefraction,
      shaderBlurRadius: _kComposerShaderBlurRadius,
      shaderDispersion: _kComposerShaderDispersion,
      shaderRimIntensity: _kComposerShaderRimIntensity,
      shaderSaturation: _kComposerShaderSaturation,
      materialColor: widget.backgroundColor ?? cs.surfaceContainerHigh,
      materialElevation: _isFocused ? 4.0 : 2.0,
      materialBorderSide: BorderSide(
        color: _isFocused
            ? cs.primary
            : cs.outlineVariant.withValues(alpha: 0.55),
        width: _isFocused ? 1.5 : 1.0,
      ),
      cupertinoGradientColors: isCupertino ? cupertinoGradientColors : null,
      cupertinoBorderColor: isCupertino ? cupertinoBorderColor : null,
      cupertinoBorderWidth: _isFocused ? 1.2 : 0.85,
      cupertinoShadows: isCupertino
          ? <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.10),
                blurRadius: 16.0,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
      child: content,
    );

    return TapRegion(
      groupId: effectiveGroupId,
      child: surface,
    );
  }
}
