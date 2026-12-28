import 'package:flutter/services.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile pill button with a 3px darker bottom 3D lip that depresses flat on press.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.lipColor,
    this.borderColor,
    this.compact = false,
    this.expand = false,
  }) : _isSubtle = false;

  /// Secondary subtle pill button (used for `Still Damp` and `Snooze`).
  const TactileButton.subtle({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.expand = false,
  }) : _isSubtle = true,
       backgroundColor = null,
       foregroundColor = null,
       lipColor = null,
       borderColor = null;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? lipColor;
  final Color? borderColor;
  final bool compact;
  final bool expand;
  final bool _isSubtle;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  static const double _lipHeight = 3.0;
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _enabled => widget.onPressed != null;

  void _handleTapDown(TapDownDetails _) {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _handleTapCancel() {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
  }

  void _handleTapUp(TapUpDetails _) {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
  }

  void _activateFromKeyboard() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final resolvedBg = widget._isSubtle
        ? palette.surfaceSubtle
        : (widget.backgroundColor ?? palette.forestGreen);
    final resolvedFg = widget._isSubtle
        ? palette.onSurfaceSubtle
        : (widget.foregroundColor ?? palette.onForestGreen);
    final resolvedBorder = widget._isSubtle
        ? palette.outlineSubtle
        : widget.borderColor;
    final hasLip = widget.lipColor != null;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final verticalPadding = widget.compact
        ? LeafiaSpacing.gutterSm
        : LeafiaSpacing.gutterMd;
    final horizontalPadding = widget.compact
        ? LeafiaSpacing.gutterMd
        : LeafiaSpacing.gutterLg;
    final textStyle =
        (widget.compact ? LeafiaTypography.labelSm : LeafiaTypography.labelLg)
            .copyWith(color: resolvedFg);

    final content = AnimatedContainer(
      duration: disableAnimations
          ? Duration.zero
          : LeafiaMotion.tapPressDuration,
      curve: LeafiaMotion.tapPressCurve,
      transform: Matrix4.translationValues(
        0,
        _isPressed && hasLip ? _lipHeight : 0,
        0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      constraints: BoxConstraints(
        minWidth: 48,
        minHeight: widget.compact ? 36 : 48,
      ),
      decoration: BoxDecoration(
        color: _enabled ? resolvedBg : resolvedBg.withValues(alpha: 0.55),
        borderRadius: LeafiaRadii.borderFull,
        border: _isFocused
            ? Border.all(color: palette.onCanvas, width: 2)
            : (resolvedBorder != null
                  ? Border.all(color: resolvedBorder)
                  : null),
        boxShadow: hasLip && !_isPressed && _enabled
            ? [
                BoxShadow(
                  color: widget.lipColor!,
                  offset: const Offset(0, _lipHeight),
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : const [],
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: widget.compact ? 16 : 18,
              color: resolvedFg,
            ),
            const SizedBox(width: LeafiaSpacing.gutterSm),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      ),
    );

    final paddedContent = Padding(
      padding: EdgeInsets.only(bottom: hasLip ? _lipHeight : 0),
      child: widget.expand
          ? SizedBox(width: double.infinity, child: content)
          : content,
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      onTap: _enabled ? widget.onPressed : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activateFromKeyboard();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _handleTapDown,
          onTapUp: _handleTapUp,
          onTapCancel: _handleTapCancel,
          onTap: widget.onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: widget.expand ? null : 1.0,
              heightFactor: 1.0,
              child: paddedContent,
            ),
          ),
        ),
      ),
    );
  }
}
