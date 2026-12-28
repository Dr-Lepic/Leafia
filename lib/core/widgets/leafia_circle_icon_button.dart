import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Shared `48×48dp` accessible circular icon button with a centered `40×40dp`
/// elevated botanical surface, keyboard focus highlight, and reduced-motion
/// aware active state.
class LeafiaCircleIconButton extends StatefulWidget {
  const LeafiaCircleIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
    this.isActive = false,
    this.iconSize = 20,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isActive;
  final double iconSize;
  final Color? iconColor;

  @override
  State<LeafiaCircleIconButton> createState() => _LeafiaCircleIconButtonState();
}

class _LeafiaCircleIconButtonState extends State<LeafiaCircleIconButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final borderColor = _isFocused || widget.isActive
        ? palette.forestGreen
        : palette.outlineSubtle;
    final borderWidth = _isFocused ? 2.0 : 1.0;

    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: widget.tooltip ?? widget.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_isFocused != focused) {
                setState(() => _isFocused = focused);
              }
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : LeafiaMotion.tapPressDuration,
                  curve: LeafiaMotion.tapPressCurve,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? palette.sageTint
                        : palette.surfaceCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: borderColor,
                      width: borderWidth,
                    ),
                    boxShadow: palette.pillShadow,
                  ),
                  child: Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: widget.iconColor ?? palette.forestGreen,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
