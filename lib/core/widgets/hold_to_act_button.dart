import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Press-and-hold pill button with an animated sine-wave liquid fill (`~850ms`),
/// 3px tactile lip, periodic haptic feedback, and checkmark completion morph.
class HoldToActButton extends StatefulWidget {
  const HoldToActButton({
    super.key,
    required this.label,
    required this.completedLabel,
    required this.icon,
    required this.backgroundColor,
    required this.lipColor,
    required this.fillColor,
    required this.onCompleted,
    this.foregroundColor = LeafiaColors.onWaterBlueDeep,
    this.holdDuration = LeafiaMotion.holdToActDuration,
    this.enabled = true,
  });

  final String label;
  final String completedLabel;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color lipColor;
  final Color fillColor;
  final VoidCallback? onCompleted;
  final Duration holdDuration;
  final bool enabled;

  @override
  State<HoldToActButton> createState() => _HoldToActButtonState();
}

class _HoldToActButtonState extends State<HoldToActButton>
    with SingleTickerProviderStateMixin {
  static const double _lipHeight = 3.0;

  late final AnimationController _controller;
  bool _isHolding = false;
  bool _isCompleted = false;
  bool _isFocused = false;
  int _lastHapticStep = 0;
  int? _activePointerId;

  bool get _canInteract => widget.enabled && widget.onCompleted != null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.holdDuration)
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);
  }

  @override
  void didUpdateWidget(covariant HoldToActButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdDuration != widget.holdDuration) {
      _controller.duration = widget.holdDuration;
    }
    if (!widget.enabled && _isHolding) {
      _activePointerId = null;
      _isHolding = false;
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _activePointerId = null;
    _controller.dispose();
    super.dispose();
  }

  void _onAnimationTick() {
    if (!_isHolding || _isCompleted) return;
    final step = (_controller.value * 4).floor();
    if (step > _lastHapticStep && step < 4) {
      _lastHapticStep = step;
      HapticFeedback.selectionClick();
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_isCompleted) {
      HapticFeedback.mediumImpact();
      _activePointerId = null;
      setState(() {
        _isCompleted = true;
        _isHolding = false;
      });
      widget.onCompleted?.call();
    }
  }

  void _completeImmediately() {
    if (!_canInteract || _isCompleted) return;
    HapticFeedback.mediumImpact();
    _activePointerId = null;
    setState(() {
      _isCompleted = true;
      _isHolding = false;
    });
    _controller.value = 1.0;
    widget.onCompleted?.call();
  }

  void _startHold(int pointerId) {
    if (!_canInteract || _isCompleted) return;
    // Ignore secondary fingers while an active hold pointer is already tracked.
    if (_activePointerId != null && _activePointerId != pointerId) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _completeImmediately();
      return;
    }
    _activePointerId = pointerId;
    HapticFeedback.lightImpact();
    _lastHapticStep = 0;
    setState(() => _isHolding = true);
    _controller.forward();
  }

  void _cancelHold(int pointerId) {
    if (_activePointerId != pointerId) return;
    _activePointerId = null;
    if (!_isHolding || _isCompleted) return;
    setState(() => _isHolding = false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
      return;
    }
    _controller.animateBack(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeLabel = _isCompleted ? widget.completedLabel : widget.label;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isInteractive = _canInteract && !_isCompleted;

    return Semantics(
      button: true,
      enabled: isInteractive,
      excludeSemantics: true,
      label: activeLabel,
      hint: _isCompleted
          ? null
          : 'Press and hold, or double-tap to complete',
      onTap: isInteractive ? _completeImmediately : null,
      onLongPress: isInteractive ? _completeImmediately : null,
      child: FocusableActionDetector(
        enabled: isInteractive,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _completeImmediately();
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
          onTap: () {},
          child: Listener(
            onPointerDown: (event) => _startHold(event.pointer),
            onPointerUp: (event) => _cancelHold(event.pointer),
            onPointerCancel: (event) => _cancelHold(event.pointer),
            child: Padding(
            padding: const EdgeInsets.only(bottom: _lipHeight),
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : LeafiaMotion.tapPressDuration,
              curve: LeafiaMotion.tapPressCurve,
              transform: Matrix4.translationValues(
                0,
                _isHolding ? _lipHeight : 0,
                0,
              ),
              constraints: const BoxConstraints(minHeight: 48),
              decoration: BoxDecoration(
                color: _canInteract
                    ? widget.backgroundColor
                    : widget.backgroundColor.withValues(alpha: 0.55),
                borderRadius: LeafiaRadii.borderFull,
                border: _isFocused
                    ? Border.all(
                        color: context.leafia.onCanvas,
                        width: 2,
                      )
                    : null,
                boxShadow: !_isHolding && _canInteract && !_isCompleted
                    ? [
                        BoxShadow(
                          color: widget.lipColor,
                          offset: const Offset(0, _lipHeight),
                          blurRadius: 0,
                          spreadRadius: 0,
                        ),
                      ]
                    : const [],
              ),
              child: ClipRRect(
                borderRadius: LeafiaRadii.borderFull,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: _LiquidWavePainter(
                                progress: _controller.value,
                                color: widget.fillColor,
                                disableWave: disableAnimations,
                                textDirection: Directionality.of(context),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeafiaSpacing.gutterLg,
                        vertical: LeafiaSpacing.gutterMd,
                      ),
                      child: AnimatedSwitcher(
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        child: Row(
                          key: ValueKey(_isCompleted),
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Icon(
                              _isCompleted ? Icons.check_rounded : widget.icon,
                              size: 18,
                              color: widget.foregroundColor,
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                            Flexible(
                              child: Text(
                                activeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LeafiaTypography.labelLg.copyWith(
                                  color: widget.foregroundColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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

class _LiquidWavePainter extends CustomPainter {
  const _LiquidWavePainter({
    required this.progress,
    required this.color,
    this.disableWave = false,
    this.textDirection = TextDirection.ltr,
  });

  final double progress;
  final Color color;
  final bool disableWave;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    if (progress >= 0.995) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }

    final isRtl = textDirection == TextDirection.rtl;
    if (isRtl) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final fillWidth = size.width * progress;
    if (disableWave) {
      canvas.drawRect(Rect.fromLTWH(0, 0, fillWidth, size.height), paint);
      if (isRtl) canvas.restore();
      return;
    }

    final waveAmplitude = 5.0 * math.sin(progress * math.pi);
    final phase = progress * math.pi * 6;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(fillWidth, 0);

    const steps = 12;
    for (var i = 1; i <= steps; i++) {
      final y = (size.height / steps) * i;
      final waveX =
          fillWidth + math.sin((y / size.height) * math.pi * 2 + phase) * waveAmplitude;
      path.lineTo(waveX.clamp(0.0, size.width), y);
    }

    path
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
    if (isRtl) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.disableWave != disableWave ||
        oldDelegate.textDirection != textDirection;
  }
}
