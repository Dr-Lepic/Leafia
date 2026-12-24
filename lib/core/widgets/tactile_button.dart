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
    this.backgroundColor = LeafiaColors.forestGreen,
    this.foregroundColor = LeafiaColors.onForestGreen,
    this.lipColor,
    this.borderColor,
    this.compact = false,
    this.expand = false,
  });

  /// Secondary subtle pill button (used for `Still Damp` and `Snooze`).
  const TactileButton.subtle({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.expand = false,
  }) : backgroundColor = LeafiaColors.surfaceSubtle,
       foregroundColor = LeafiaColors.onSurfaceSubtle,
       lipColor = null,
       borderColor = LeafiaColors.outlineSubtle;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? lipColor;
  final Color? borderColor;
  final bool compact;
  final bool expand;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  static const double _lipHeight = 3.0;
  bool _isPressed = false;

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

  @override
  Widget build(BuildContext context) {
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
            .copyWith(color: widget.foregroundColor);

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
        color: _enabled
            ? widget.backgroundColor
            : widget.backgroundColor.withValues(alpha: 0.55),
        borderRadius: LeafiaRadii.borderFull,
        border: widget.borderColor != null
            ? Border.all(color: widget.borderColor!)
            : null,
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
              color: widget.foregroundColor,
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
    );
  }
}
