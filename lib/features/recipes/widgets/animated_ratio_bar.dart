import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';

/// A single earthy botanical swatch backed strictly by [LeafiaColors] tokens.
class SoilIngredientSwatch {
  const SoilIngredientSwatch({
    required this.hex,
    required this.label,
    required this.color,
  });

  final String hex;
  final String label;
  final Color color;
}

/// Centralized palette mapping DB `colorHex` strings to [LeafiaColors] tokens.
abstract final class SoilIngredientPalette {
  static const List<SoilIngredientSwatch> swatches = [
    SoilIngredientSwatch(
      hex: '#C86D51',
      label: 'Terracotta Clay',
      color: LeafiaColors.terracottaClay,
    ),
    SoilIngredientSwatch(
      hex: '#2D5A43',
      label: 'Forest Green',
      color: LeafiaColors.forestGreen,
    ),
    SoilIngredientSwatch(
      hex: '#1B1C19',
      label: 'Charcoal Bark',
      color: LeafiaColors.onSurfaceCard,
    ),
    SoilIngredientSwatch(
      hex: '#E09624',
      label: 'Sand Amber',
      color: LeafiaColors.sunAmber,
    ),
    SoilIngredientSwatch(
      hex: '#C0C9C1',
      label: 'Sage Mineral',
      color: LeafiaColors.sageBorder,
    ),
    SoilIngredientSwatch(
      hex: '#A64B31',
      label: 'Deep Clay',
      color: LeafiaColors.terracottaDeep,
    ),
    SoilIngredientSwatch(
      hex: '#3A674F',
      label: 'Moss Leaf',
      color: LeafiaColors.successLeaf,
    ),
    SoilIngredientSwatch(
      hex: '#3B9ED8',
      label: 'Perlite Mist',
      color: LeafiaColors.waterBlue,
    ),
  ];

  static String _normalizeHex(String? raw) {
    if (raw == null) return '';
    final trimmed = raw.trim().toUpperCase();
    if (trimmed.isEmpty) return '';
    return trimmed.startsWith('#') ? trimmed : '#$trimmed';
  }

  /// Resolves a stored hex string to its matching [LeafiaColors] token,
  /// defaulting to [LeafiaColors.terracottaClay].
  static Color resolveColor(String? colorHex) {
    return swatchForHex(colorHex).color;
  }

  /// Resolves the matching [SoilIngredientSwatch], or the first default swatch.
  static SoilIngredientSwatch swatchForHex(String? colorHex) {
    final normalized = _normalizeHex(colorHex);
    for (final swatch in swatches) {
      if (swatch.hex == normalized) {
        return swatch;
      }
    }
    return swatches.first;
  }

  /// Returns a palette hex string cycling cleanly by [index].
  static String hexAt(int index) {
    return swatches[index % swatches.length].hex;
  }

  /// Returns the next swatch in the cycle after [currentHex].
  static SoilIngredientSwatch nextSwatch(String? currentHex) {
    final normalized = _normalizeHex(currentHex);
    final idx = swatches.indexWhere((s) => s.hex == normalized);
    if (idx < 0) return swatches[1];
    return swatches[(idx + 1) % swatches.length];
  }
}

/// Segment value consumed by [AnimatedRatioBar].
class RatioBarSegment {
  const RatioBarSegment({
    required this.label,
    required this.percentage,
    required this.colorHex,
  });

  final String label;
  final int percentage;
  final String colorHex;
}

/// Animated horizontal stacked proportional ratio bar for soil mix recipes.
///
/// Honors [MediaQuery.disableAnimationsOf] by rendering immediately at full
/// target widths with zero animation frames when reduced motion is enabled.
class AnimatedRatioBar extends StatefulWidget {
  AnimatedRatioBar({
    super.key,
    required List<SoilMixIngredient> ingredients,
    this.height = 14,
  }) : segments = ingredients
           .map(
             (item) => RatioBarSegment(
               label: item.ingredientName,
               percentage: item.percentage,
               colorHex: item.colorHex,
             ),
           )
           .toList(growable: false);

  const AnimatedRatioBar.segments({
    super.key,
    required this.segments,
    this.height = 14,
  });

  final List<RatioBarSegment> segments;
  final double height;

  @override
  State<AnimatedRatioBar> createState() => _AnimatedRatioBarState();
}

class _AnimatedRatioBarState extends State<AnimatedRatioBar>
    with TickerProviderStateMixin {
  late final AnimationController _mountController;
  late final Animation<double> _mountCurve;
  late final AnimationController _updateController;
  late final Animation<double> _updateCurve;

  List<_SegmentFraction> _fromSegments = const [];
  List<_SegmentFraction> _toSegments = const [];
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _mountController = AnimationController(
      vsync: this,
      duration: LeafiaMotion.waterFillDuration,
    );
    _mountCurve = CurvedAnimation(
      parent: _mountController,
      curve: LeafiaMotion.waterFillCurve,
    );

    _updateController = AnimationController(
      vsync: this,
      duration: LeafiaMotion.accordionToggleDuration,
      value: 1.0,
    );
    _updateCurve = CurvedAnimation(
      parent: _updateController,
      curve: LeafiaMotion.accordionToggleCurve,
    );

    _toSegments = _computeFractions(widget.segments);
    _fromSegments = _toSegments;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!_initialized) {
      _initialized = true;
      if (disableAnimations) {
        _mountController.value = 1.0;
      } else {
        _mountController.forward(from: 0.0);
      }
    } else if (disableAnimations) {
      _mountController.value = 1.0;
      _updateController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedRatioBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _computeFractions(widget.segments);
    if (_listEquals(_toSegments, next)) return;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _fromSegments = next;
      _toSegments = next;
      _mountController.value = 1.0;
      _updateController.value = 1.0;
      return;
    }

    _fromSegments = _interpolateSegments(
      _fromSegments,
      _toSegments,
      _updateCurve.value,
    );
    _toSegments = next;
    _updateController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _mountController.dispose();
    _updateController.dispose();
    super.dispose();
  }

  static List<_SegmentFraction> _computeFractions(
    List<RatioBarSegment> segments,
  ) {
    final positive = segments.where((s) => s.percentage > 0).toList();
    if (positive.isEmpty) return const [];

    final total = positive.fold<int>(0, (sum, s) => sum + s.percentage);
    final denominator = math.max(100, total);
    return positive
        .map(
          (s) => _SegmentFraction(
            fraction: s.percentage / denominator,
            color: SoilIngredientPalette.resolveColor(s.colorHex),
          ),
        )
        .toList(growable: false);
  }

  static bool _listEquals(
    List<_SegmentFraction> a,
    List<_SegmentFraction> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i].fraction - b[i].fraction).abs() > 0.0001 ||
          a[i].color != b[i].color) {
        return false;
      }
    }
    return true;
  }

  static List<_SegmentFraction> _interpolateSegments(
    List<_SegmentFraction> from,
    List<_SegmentFraction> to,
    double t,
  ) {
    final maxLen = math.max(from.length, to.length);
    final result = <_SegmentFraction>[];
    for (var i = 0; i < maxLen; i++) {
      final f = i < from.length ? from[i] : null;
      final target = i < to.length ? to[i] : null;
      final startFraction = f?.fraction ?? 0.0;
      final endFraction = target?.fraction ?? 0.0;
      final fraction = startFraction + (endFraction - startFraction) * t;
      if (fraction <= 0.0001) continue;
      final color = target != null && f != null
          ? (Color.lerp(f.color, target.color, t) ?? target.color)
          : (target?.color ?? f!.color);
      result.add(_SegmentFraction(fraction: fraction, color: color));
    }
    return result;
  }

  String _semanticSummary() {
    final parts = widget.segments
        .where((s) => s.percentage > 0)
        .map(
          (s) =>
              '${s.percentage}% ${s.label.trim().isEmpty ? 'Ingredient' : s.label.trim()}',
        )
        .join(', ');
    if (parts.isEmpty) return 'Empty soil mix ratio bar';
    return 'Soil mix ratio: $parts';
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: _semanticSummary(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_mountCurve, _updateCurve]),
        builder: (context, _) {
          final mountProgress = disableAnimations ? 1.0 : _mountCurve.value;
          final currentSegments = disableAnimations
              ? _toSegments
              : _interpolateSegments(
                  _fromSegments,
                  _toSegments,
                  _updateCurve.value,
                );
          return SizedBox(
            width: double.infinity,
            height: widget.height,
            child: CustomPaint(
              painter: _RatioBarPainter(
                segments: currentSegments,
                revealProgress: mountProgress,
                trackColor: context.leafia.surfaceSubtle,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SegmentFraction {
  const _SegmentFraction({required this.fraction, required this.color});

  final double fraction;
  final Color color;
}

class _RatioBarPainter extends CustomPainter {
  const _RatioBarPainter({
    required this.segments,
    required this.revealProgress,
    required this.trackColor,
  });

  final List<_SegmentFraction> segments;
  final double revealProgress;
  final Color trackColor;

  static const double _gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final radius = Radius.circular(size.height / 2);
    final outerRRect = RRect.fromRectAndRadius(Offset.zero & size, radius);

    // Subtle botanical track behind unfilled portion.
    final trackPaint = Paint()..color = trackColor;
    canvas.drawRRect(outerRRect, trackPaint);

    if (segments.isEmpty || revealProgress <= 0) {
      return;
    }

    canvas.save();
    canvas.clipRRect(outerRRect);

    final totalGaps = math.max(0, segments.length - 1) * _gap;
    final usableWidth = math.max(0.0, size.width - totalGaps);
    var cursorX = 0.0;

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final segWidth = usableWidth * seg.fraction * revealProgress;
      if (segWidth <= 0) continue;

      final paint = Paint()..color = seg.color;
      final isFirst = i == 0;
      final isLast = i == segments.length - 1;
      final segRRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cursorX, 0, segWidth, size.height),
        topLeft: isFirst ? radius : const Radius.circular(2),
        bottomLeft: isFirst ? radius : const Radius.circular(2),
        topRight: isLast ? radius : const Radius.circular(2),
        bottomRight: isLast ? radius : const Radius.circular(2),
      );
      canvas.drawRRect(segRRect, paint);
      cursorX += segWidth + _gap;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RatioBarPainter oldDelegate) {
    if (oldDelegate.trackColor != trackColor) return true;
    if ((oldDelegate.revealProgress - revealProgress).abs() > 0.0001) {
      return true;
    }
    if (oldDelegate.segments.length != segments.length) return true;
    for (var i = 0; i < segments.length; i++) {
      if ((oldDelegate.segments[i].fraction - segments[i].fraction).abs() >
              0.0001 ||
          oldDelegate.segments[i].color != segments[i].color) {
        return true;
      }
    }
    return false;
  }
}
