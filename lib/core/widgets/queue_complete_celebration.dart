import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Lightweight leaf & water-droplet particle burst played when today's queue hits 0.
class QueueCompleteCelebration extends StatefulWidget {
  const QueueCompleteCelebration({
    super.key,
    required this.triggerCount,
    this.duration = const Duration(milliseconds: 1100),
  });

  /// Incrementing this integer replays the one-shot burst.
  final int triggerCount;
  final Duration duration;

  @override
  State<QueueCompleteCelebration> createState() =>
      _QueueCompleteCelebrationState();
}

class _QueueCompleteCelebrationState extends State<QueueCompleteCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static final List<_Particle> _particles = List.generate(14, (index) {
    final angle = (index / 14) * math.pi * 2 - math.pi / 2;
    final radius = 44.0 + (index % 3) * 26.0;
    final isDroplet = index.isEven;
    return _Particle(
      angle: angle,
      maxRadius: radius,
      size: 6.0 + (index % 3) * 2.0,
      isDroplet: isDroplet,
      colorSlot: index % 4,
    );
  });

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.triggerCount > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !MediaQuery.disableAnimationsOf(context)) {
          _controller.forward(from: 0);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant QueueCompleteCelebration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerCount != oldWidget.triggerCount &&
        widget.triggerCount > 0) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.stop();
        _controller.value = 0;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    final palette = context.leafia;
    final colors = <Color>[
      palette.waterBlue,
      palette.forestGreen,
      palette.sunAmber,
      palette.terracottaClay,
    ];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value <= 0 || _controller.value >= 1) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            painter: _CelebrationPainter(
              progress: _controller.value,
              particles: _particles,
              paletteColors: colors,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.maxRadius,
    required this.size,
    required this.isDroplet,
    required this.colorSlot,
  });

  final double angle;
  final double maxRadius;
  final double size;
  final bool isDroplet;
  final int colorSlot;
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter({
    required this.progress,
    required this.particles,
    required this.paletteColors,
  });

  final double progress;
  final List<_Particle> particles;
  final List<Color> paletteColors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.24);
    final eased = Curves.easeOutCubic.transform(progress);
    final alpha = (1 - progress).clamp(0.0, 1.0);

    for (final p in particles) {
      final dist = p.maxRadius * eased;
      final dx = center.dx + math.cos(p.angle) * dist;
      final dy =
          center.dy + math.sin(p.angle) * dist + (progress * progress * 24);
      final baseColor = paletteColors[p.colorSlot % paletteColors.length];
      final paint = Paint()
        ..color = baseColor.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.angle + progress * 1.4);

      if (p.isDroplet) {
        final drop = Path()
          ..moveTo(0, -p.size)
          ..quadraticBezierTo(p.size * 0.8, 0, 0, p.size * 0.8)
          ..quadraticBezierTo(-p.size * 0.8, 0, 0, -p.size)
          ..close();
        canvas.drawPath(drop, paint);
      } else {
        final leaf = Path()
          ..moveTo(-p.size, 0)
          ..quadraticBezierTo(0, -p.size * 0.8, p.size, 0)
          ..quadraticBezierTo(0, p.size * 0.8, -p.size, 0)
          ..close();
        canvas.drawPath(leaf, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.paletteColors.first != paletteColors.first;
  }
}
