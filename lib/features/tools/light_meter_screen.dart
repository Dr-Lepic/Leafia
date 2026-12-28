import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/core/widgets/leafia_circle_icon_button.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:leafia/features/explore/widgets/save_wishlist_sheet.dart';
import 'package:leafia/features/tools/widgets/solar_lux_dial.dart';
import 'package:material_ui/material_ui.dart';

/// Real-Time Lux Light Meter & Window Spot Evaluator (`/tools/light-meter`).
///
/// Streams live Android ambient light sensor values when available, with a
/// seamless manual Lux slider fallback on devices without a sensor.
class LightMeterScreen extends ConsumerStatefulWidget {
  const LightMeterScreen({super.key});

  @override
  ConsumerState<LightMeterScreen> createState() => _LightMeterScreenState();
}

class _LightMeterScreenState extends ConsumerState<LightMeterScreen> {
  static const double _defaultManualLux = 3200;

  StreamSubscription<double>? _sensorSub;
  Timer? _holdTimer;

  bool _checkingSensor = true;
  bool _hasHardwareSensor = false;
  bool _manualMode = false;

  double _currentLux = _defaultManualLux;
  double? _lockedLux;

  final LuxStabilityAverager _averager = LuxStabilityAverager(
    holdDuration: const Duration(seconds: 3),
  );
  LuxStabilitySnapshot? _holdSnapshot;
  int _holdElapsedMs = 0;

  bool _petSafeOnly = false;

  @override
  void initState() {
    super.initState();
    _initSensor();
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    _holdTimer?.cancel();
    super.dispose();
  }

  Future<void> _initSensor() async {
    final source = ref.read(lightMeterSourceProvider);
    bool available = false;
    try {
      available = await source.hasSensor();
    } catch (_) {
      available = false;
    }
    if (!mounted) return;

    setState(() {
      _checkingSensor = false;
      _hasHardwareSensor = available;
      _manualMode = !available;
    });

    if (available) {
      _subscribeSensor(source);
    }
  }

  void _subscribeSensor(LightMeterSource source) {
    _sensorSub?.cancel();
    _sensorSub = source.watchLux().listen(
      (lux) {
        if (!mounted || _manualMode) return;
        final clamped = lux.isFinite && lux >= 0 ? lux : 0.0;
        setState(() {
          _currentLux = clamped;
          if (_averager.isRunning) {
            final now = DateTime.fromMillisecondsSinceEpoch(_holdElapsedMs);
            _holdSnapshot = _averager.addSample(clamped, now);
          }
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _hasHardwareSensor = false;
          _manualMode = true;
        });
      },
    );
  }

  double get _effectiveLux {
    if (_holdSnapshot != null && _averager.isRunning) {
      return _holdSnapshot!.averageLux;
    }
    return _lockedLux ?? _currentLux;
  }

  void _toggleManualMode(bool manual) {
    HapticFeedback.selectionClick();
    _cancelStabilityHold();
    setState(() {
      _manualMode = manual;
      _lockedLux = null;
    });
    if (!manual && _hasHardwareSensor) {
      _subscribeSensor(ref.read(lightMeterSourceProvider));
    }
  }

  void _setManualLux(double lux) {
    _cancelStabilityHold();
    setState(() {
      _manualMode = true;
      _lockedLux = null;
      _currentLux = lux.clamp(0.0, 30000.0);
    });
  }

  void _startStabilityHold() {
    HapticFeedback.lightImpact();
    _holdTimer?.cancel();
    _holdElapsedMs = 0;
    final startAnchor = DateTime.fromMillisecondsSinceEpoch(0);
    _averager.start(startAnchor, initialLux: _currentLux);
    setState(() {
      _lockedLux = null;
      _holdSnapshot = _averager.evaluate(startAnchor);
    });

    const tick = Duration(milliseconds: 100);
    _holdTimer = Timer.periodic(tick, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _holdElapsedMs += tick.inMilliseconds;
      final now = DateTime.fromMillisecondsSinceEpoch(_holdElapsedMs);
      final snap = _averager.addSample(_currentLux, now);
      if (snap.isComplete) {
        timer.cancel();
        _holdTimer = null;
        _averager.reset();
        HapticFeedback.mediumImpact();
        setState(() {
          _lockedLux = snap.averageLux;
          _holdSnapshot = null;
        });
      } else {
        setState(() {
          _holdSnapshot = snap;
        });
      }
    });
  }

  void _cancelStabilityHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _averager.reset();
    _holdSnapshot = null;
  }

  void _unlockReading() {
    HapticFeedback.selectionClick();
    _cancelStabilityHold();
    setState(() {
      _lockedLux = null;
    });
  }

  void _handleBack() {
    HapticFeedback.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _openSaveToSpaceSheet() async {
    final luxToSave = _effectiveLux.round();
    final band = LightMeterService.classifyLux(_effectiveLux);
    final savedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SaveLuxToSpaceSheet(
        measuredLux: luxToSave,
        classifiedLevel: band,
      ),
    );
    if (!mounted || savedName == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${LightMeterService.formatLux(luxToSave.toDouble())} to $savedName',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final lux = _effectiveLux;
    final level = LightMeterService.classifyLux(lux);
    final bandInfo = LightMeterService.bandInfoFor(level);
    final summaries =
        ref.watch(plantSummariesStreamProvider).asData?.value ??
        const <PlantSummary>[];
    final wishlistKeys =
        ref.watch(wishlistSpeciesKeysStreamProvider).asData?.value ??
        const <String>{};

    final collectionMatches = LightMeterService.matchCollectionForLux(
      lux,
      summaries,
    );
    final encyclopediaMatches = LightMeterService.matchEncyclopediaForLux(
      lux,
      petSafeOnly: _petSafeOnly,
      limit: 18,
    );

    final isHolding = _holdSnapshot != null;

    return Scaffold(
      backgroundColor: context.leafia.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LeafiaSpacing.maxContentWidth,
            ),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.gutterMd,
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.gutterMd,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        LeafiaCircleIconButton(
                          key: const ValueKey('light-meter-back-button'),
                          icon: Icons.arrow_back_rounded,
                          label: 'Back',
                          onTap: _handleBack,
                        ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    const Expanded(
                      child: Text(
                        'Light Meter',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd,
                      ),
                    ),
                    if (!_checkingSensor)
                      _SourceBadge(
                        hasHardwareSensor: _hasHardwareSensor,
                        manualMode: _manualMode,
                        onToggle: _hasHardwareSensor
                            ? () => _toggleManualMode(!_manualMode)
                            : null,
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              sliver: SliverList.list(
                children: [
                  // Main Solar Lux Dial Card
                  Container(
                    padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
                    decoration: BoxDecoration(
                      color: context.leafia.surfaceCard,
                      borderRadius: LeafiaRadii.borderXl,
                      border: Border.all(color: context.leafia.outlineSubtle),
                      boxShadow: context.leafia.cardShadow,
                    ),
                    child: Column(
                      children: [
                        SolarLuxDial(
                          lux: lux,
                          isLocked: _lockedLux != null,
                          holdProgress: _holdSnapshot?.progress,
                          isSteady: _holdSnapshot?.isSteady ?? true,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterXs),
                        Text(
                          bandInfo.shortAdvice,
                          textAlign: TextAlign.center,
                          style: LeafiaTypography.titleMd,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterXs),
                        Text(
                          bandInfo.windowGuidance,
                          textAlign: TextAlign.center,
                          style: LeafiaTypography.bodySm,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterLg),
                        Row(
                          children: [
                            Expanded(
                              child: isHolding
                                  ? TactileButton.subtle(
                                      key: const ValueKey(
                                        'light-meter-cancel-hold-button',
                                      ),
                                      label: 'Cancel Hold',
                                      icon: Icons.close_rounded,
                                      expand: true,
                                      onPressed: () {
                                        _cancelStabilityHold();
                                        setState(() {});
                                      },
                                    )
                                  : _lockedLux != null
                                  ? TactileButton.subtle(
                                      key: const ValueKey(
                                        'light-meter-resume-live-button',
                                      ),
                                      label: _manualMode
                                          ? 'Reset Lock'
                                          : 'Resume Live',
                                      icon: Icons.refresh_rounded,
                                      expand: true,
                                      onPressed: _unlockReading,
                                    )
                                  : TactileButton(
                                      key: const ValueKey(
                                        'light-meter-hold-steady-button',
                                      ),
                                      label: 'Hold 3s Average',
                                      icon: Icons.timer_outlined,
                                      backgroundColor: context.leafia.forestGreen,
                                      foregroundColor:
                                          context.leafia.onForestGreen,
                                      lipColor: context.leafia.forestGreenLip,
                                      expand: true,
                                      onPressed: _startStabilityHold,
                                    ),
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                            Expanded(
                              child: TactileButton(
                                key: const ValueKey(
                                  'light-meter-save-space-button',
                                ),
                                label: 'Save to Space',
                                icon: Icons.bookmark_add_outlined,
                                backgroundColor: context.leafia.terracottaDeep,
                                foregroundColor: context.leafia.onTerracottaDeep,
                                lipColor: context.leafia.terracottaLip,
                                expand: true,
                                onPressed: isHolding
                                    ? null
                                    : _openSaveToSpaceSheet,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: LeafiaSpacing.gutterLg),

                  // Manual Lux Slider Fallback / Spot Simulator
                  if (_manualMode || !_hasHardwareSensor) ...[
                    _ManualLuxCard(
                      hasHardwareSensor: _hasHardwareSensor,
                      lux: lux,
                      onChangedLux: _setManualLux,
                      onSwitchToSensor: _hasHardwareSensor
                          ? () => _toggleManualMode(false)
                          : null,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                  ],

                  // Compact Lux Bands Reference
                  _LuxBandsGuideCard(activeLevel: bandInfo.level),
                  const SizedBox(height: LeafiaSpacing.gutterLg),

                  // Best Plants for This Spot Header
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Best Plants for This Spot',
                              style: LeafiaTypography.headlineMd,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Live match from your collection & offline encyclopedia',
                              style: LeafiaTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterSm),
                      FilterChip(
                        key: const ValueKey('light-meter-pet-safe-filter'),
                        label: const Text('Pet-Safe'),
                        selected: _petSafeOnly,
                        selectedColor: context.leafia.sageTint,
                        backgroundColor: context.leafia.surfaceCard,
                        checkmarkColor: context.leafia.forestGreen,
                        side: BorderSide(
                          color: _petSafeOnly
                              ? context.leafia.forestGreen
                              : context.leafia.outlineSubtle,
                        ),
                        labelStyle: LeafiaTypography.labelSm.copyWith(
                          color: _petSafeOnly
                              ? context.leafia.onSageTint
                              : context.leafia.onSurfaceSubtle,
                        ),
                        onSelected: (value) {
                          HapticFeedback.selectionClick();
                          setState(() => _petSafeOnly = value);
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: LeafiaSpacing.gutterMd),

                  // Collection matches
                  if (collectionMatches.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.local_florist_rounded,
                          size: 16,
                          color: context.leafia.forestGreen,
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        Text(
                          'From Your Collection (${collectionMatches.length})',
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelLg,
                          ).copyWith(color: context.leafia.forestGreen),
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    for (final match in collectionMatches) ...[
                      _CollectionMatchTile(
                        match: match,
                        onTap: () =>
                            context.push('/plants/${match.summary.plant.id}'),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                    ],
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                  ],

                  // Encyclopedia matches
                  Row(
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 16,
                        color: context.leafia.forestGreen,
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterXs),
                      Text(
                        'Thrives Here — Encyclopedia (${encyclopediaMatches.length})',
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelLg,
                        ).copyWith(color: context.leafia.onCanvas),
                      ),
                    ],
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  if (encyclopediaMatches.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: const Text(
                        'No matching encyclopedia plants for this exact filter. Try turning off Pet-Safe or adjusting the light level.',
                        style: LeafiaTypography.bodyMd,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    for (final match in encyclopediaMatches) ...[
                      _EncyclopediaMatchTile(
                        match: match,
                        isSavedToWishlist: wishlistKeys.contains(
                          match.entry.speciesKey,
                        ),
                        onTap: () =>
                            context.push('/explore/${match.entry.speciesKey}'),
                        onSaveWishlist: () => showSaveWishlistSheet(
                          context,
                          encyclopediaEntry: match.entry,
                        ),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                    ],
                ],
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _LuxBandsGuideCard extends StatelessWidget {
  const _LuxBandsGuideCard({required this.activeLevel});

  final LightLevel activeLevel;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      key: const ValueKey('light-meter-lux-guide'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.light_mode_outlined,
                size: 18,
                color: palette.sunAmber,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Text(
                'Lux Band Guide',
                style: LeafiaTypography.titleMd.copyWith(
                  color: palette.onSurfaceCard,
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          for (final level in LightLevel.values) ...[
            Builder(
              builder: (context) {
                final info = LightMeterService.bandInfoFor(level);
                final isCurrent = level == activeLevel;
                return Container(
                  margin: const EdgeInsets.only(bottom: LeafiaSpacing.gutterXs),
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterMd,
                    vertical: LeafiaSpacing.gutterSm,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent ? palette.sageTint : Colors.transparent,
                    borderRadius: LeafiaRadii.borderMd,
                    border: isCurrent
                        ? Border.all(color: palette.sageBorder)
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${level.displayName} · ${info.rangeLabel}',
                              style: LeafiaTypography.tabular(
                                LeafiaTypography.labelSm,
                              ).copyWith(
                                color: isCurrent
                                    ? palette.onSageTint
                                    : palette.onSurfaceCard,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              info.windowGuidance,
                              style: LeafiaTypography.bodySm.copyWith(
                                color: isCurrent
                                    ? palette.onSageTint
                                    : palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isCurrent)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: LeafiaSpacing.gutterSm,
                            top: 2,
                          ),
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: palette.forestGreen,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({
    required this.hasHardwareSensor,
    required this.manualMode,
    required this.onToggle,
  });

  final bool hasHardwareSensor;
  final bool manualMode;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final isLive = hasHardwareSensor && !manualMode;
    final label = isLive ? 'Live Sensor' : 'Manual Lux';
    final bg = isLive ? context.leafia.sageTint : context.leafia.surfaceSubtle;
    final fg = isLive ? context.leafia.onSageTint : context.leafia.onSurfaceSubtle;

    return Semantics(
      button: onToggle != null,
      label: onToggle != null ? 'Switch light input mode ($label)' : label,
      child: Material(
        color: bg,
        borderRadius: LeafiaRadii.borderFull,
        child: InkWell(
          key: const ValueKey('light-meter-source-toggle'),
          borderRadius: LeafiaRadii.borderFull,
          onTap: onToggle,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
              borderRadius: LeafiaRadii.borderFull,
              border: Border.all(
                color: isLive
                    ? context.leafia.sageBorder
                    : context.leafia.outlineSubtle,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isLive ? Icons.sensors_rounded : Icons.tune_rounded,
                  size: 16,
                  color: fg,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: LeafiaTypography.labelSm.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ManualLuxCard extends StatelessWidget {
  const _ManualLuxCard({
    required this.hasHardwareSensor,
    required this.lux,
    required this.onChangedLux,
    required this.onSwitchToSensor,
  });

  final bool hasHardwareSensor;
  final double lux;
  final ValueChanged<double> onChangedLux;
  final VoidCallback? onSwitchToSensor;

  static const List<(String, double)> _presets = [
    ('Low • 250', 250),
    ('Medium • 1.2k', 1200),
    ('Bright • 5.5k', 5500),
    ('Sunny • 15k', 15000),
  ];

  @override
  Widget build(BuildContext context) {
    final sliderValue = LightMeterService.luxToDialFraction(lux);

    return Container(
      key: const ValueKey('light-meter-manual-card'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.wb_sunny_outlined,
                size: 18,
                color: context.leafia.forestGreen,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  hasHardwareSensor
                      ? 'Manual Spot Simulator'
                      : 'Manual Lux Estimator (No Light Sensor)',
                  style: LeafiaTypography.titleMd,
                ),
              ),
              if (onSwitchToSensor != null)
                TextButton(
                  onPressed: onSwitchToSensor,
                  child: const Text('Use Sensor'),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            hasHardwareSensor
                ? 'Drag to preview what thrives at different window brightness levels.'
                : 'This device has no ambient Lux sensor. Slide or pick a preset to match your spot and find plants that thrive there.',
            style: LeafiaTypography.bodySm,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Slider(
            key: const ValueKey('light-meter-manual-slider'),
            value: sliderValue,
            activeColor: context.leafia.forestGreen,
            inactiveColor: context.leafia.outlineSubtle,
            onChanged: (fraction) {
              onChangedLux(LightMeterService.dialFractionToLux(fraction));
            },
          ),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              for (final (label, presetLux) in _presets)
                ActionChip(
                  key: ValueKey('lux-preset-${presetLux.round()}'),
                  label: Text(
                    label,
                    style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
                  ),
                  backgroundColor: context.leafia.surfaceSubtle,
                  side: BorderSide(color: context.leafia.outlineSubtle),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onChangedLux(presetLux);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CollectionMatchTile extends StatelessWidget {
  const _CollectionMatchTile({required this.match, required this.onTap});

  final CollectionSpotMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.leafia.surfaceCard,
      borderRadius: LeafiaRadii.borderLg,
      child: InkWell(
        borderRadius: LeafiaRadii.borderLg,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderLg,
            border: Border.all(
              color: match.isIdealMatch
                  ? context.leafia.sageBorder
                  : context.leafia.outlineSubtle,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: match.isIdealMatch
                      ? context.leafia.sageTint
                      : context.leafia.surfaceSubtle,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.eco_rounded,
                  size: 20,
                  color: match.isIdealMatch
                      ? context.leafia.forestGreen
                      : context.leafia.textMuted,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.summary.plant.nickname,
                      style: LeafiaTypography.titleMd,
                    ),
                    Text(
                      '${match.summary.plant.speciesName} • ${match.summary.space.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.bodySm,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      match.matchReason,
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: context.leafia.forestGreen),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.leafia.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EncyclopediaMatchTile extends StatelessWidget {
  const _EncyclopediaMatchTile({
    required this.match,
    required this.isSavedToWishlist,
    required this.onTap,
    required this.onSaveWishlist,
  });

  final EncyclopediaSpotMatch match;
  final bool isSavedToWishlist;
  final VoidCallback onTap;
  final VoidCallback onSaveWishlist;

  @override
  Widget build(BuildContext context) {
    final entry = match.entry;
    return Material(
      color: context.leafia.surfaceCard,
      borderRadius: LeafiaRadii.borderLg,
      child: InkWell(
        borderRadius: LeafiaRadii.borderLg,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderLg,
            border: Border.all(color: context.leafia.outlineSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.commonName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.titleMd,
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterSm),
                        if (entry.petSafe)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.leafia.sageTint,
                              borderRadius: LeafiaRadii.borderFull,
                            ),
                            child: Text(
                              'Pet-Safe',
                              style: LeafiaTypography.labelSm.copyWith(
                                fontSize: 10,
                                color: context.leafia.onSageTint,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      entry.speciesName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.bodySm.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      match.fitLabel,
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(
                        color: match.isExactLuxRange
                            ? context.leafia.forestGreen
                            : context.leafia.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isSavedToWishlist
                    ? 'Saved in Wishlist'
                    : 'Save to Wishlist',
                onPressed: onSaveWishlist,
                icon: Icon(
                  isSavedToWishlist
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isSavedToWishlist
                      ? context.leafia.terracottaDeep
                      : context.leafia.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveLuxToSpaceSheet extends ConsumerStatefulWidget {
  const _SaveLuxToSpaceSheet({
    required this.measuredLux,
    required this.classifiedLevel,
  });

  final int measuredLux;
  final LightLevel classifiedLevel;

  @override
  ConsumerState<_SaveLuxToSpaceSheet> createState() =>
      _SaveLuxToSpaceSheetState();
}

class _SaveLuxToSpaceSheetState extends ConsumerState<_SaveLuxToSpaceSheet> {
  final _newSpaceController = TextEditingController();
  int? _selectedSpaceId;
  bool _alsoUpdateLightLevel = true;
  bool _saving = false;

  @override
  void dispose() {
    _newSpaceController.dispose();
    super.dispose();
  }

  Future<void> _saveToSelectedSpace(List<Space> spaces) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final dao = ref.read(spacesDaoProvider);
      if (spaces.isEmpty) {
        final name = _newSpaceController.text.trim();
        if (name.isEmpty) {
          setState(() => _saving = false);
          return;
        }
        final id = await dao.createSpace(
          SpacesCompanion.insert(
            name: name,
            lightLevel: widget.classifiedLevel,
          ),
        );
        await dao.updateSpaceMeasuredLux(
          spaceId: id,
          measuredLux: widget.measuredLux,
          lightLevel: widget.classifiedLevel,
        );
        if (mounted) Navigator.of(context).pop(name);
        return;
      }

      final target = spaces.firstWhere(
        (s) => s.id == _selectedSpaceId,
        orElse: () => spaces.first,
      );
      await dao.updateSpaceMeasuredLux(
        spaceId: target.id,
        measuredLux: widget.measuredLux,
        lightLevel: _alsoUpdateLightLevel ? widget.classifiedLevel : null,
      );
      if (mounted) Navigator.of(context).pop(target.name);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spaces =
        ref.watch(spacesStreamProvider).asData?.value ?? const <Space>[];
    final activeSpaceId =
        _selectedSpaceId != null && spaces.any((s) => s.id == _selectedSpaceId)
        ? _selectedSpaceId
        : (spaces.isNotEmpty ? spaces.first.id : null);

    return Material(
      color: context.leafia.canvas,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LeafiaRadii.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterSm,
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.section + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.leafia.outlineSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              const Text(
                'Save Reading to Space',
                style: LeafiaTypography.headlineMd,
              ),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              Text(
                '${LightMeterService.formatLux(widget.measuredLux.toDouble())} • ${widget.classifiedLevel.displayName}',
                style: LeafiaTypography.tabular(
                  LeafiaTypography.labelLg,
                ).copyWith(color: context.leafia.forestGreen),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              if (spaces.isEmpty) ...[
                TextField(
                  key: const ValueKey('save-lux-new-space-field'),
                  controller: _newSpaceController,
                  decoration: const InputDecoration(
                    labelText: 'New Space Name',
                    hintText: 'e.g. East Window Sill',
                  ),
                ),
              ] else ...[
                for (final space in spaces) ...[
                  Material(
                    color: space.id == activeSpaceId
                        ? context.leafia.sageTint
                        : context.leafia.surfaceCard,
                    borderRadius: LeafiaRadii.borderLg,
                    child: InkWell(
                      key: ValueKey('save-lux-space-${space.id}'),
                      borderRadius: LeafiaRadii.borderLg,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSpaceId = space.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                        decoration: BoxDecoration(
                          borderRadius: LeafiaRadii.borderLg,
                          border: Border.all(
                            color: space.id == activeSpaceId
                                ? context.leafia.forestGreen
                                : context.leafia.outlineSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    space.name,
                                    style: LeafiaTypography.titleMd,
                                  ),
                                  Text(
                                    space.measuredLux != null
                                        ? '${space.lightLevel.displayName} • Previously ${LightMeterService.formatLux(space.measuredLux!.toDouble())}'
                                        : space.lightLevel.displayName,
                                    style: LeafiaTypography.tabular(
                                      LeafiaTypography.bodySm,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              space.id == activeSpaceId
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: space.id == activeSpaceId
                                  ? context.leafia.forestGreen
                                  : context.leafia.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                ],
                SwitchListTile.adaptive(
                  key: const ValueKey('save-lux-update-light-level-switch'),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: context.leafia.forestGreen,
                  title: Text(
                    'Update space light level to ${widget.classifiedLevel.displayName}',
                    style: LeafiaTypography.bodyMd,
                  ),
                  value: _alsoUpdateLightLevel,
                  onChanged: (value) {
                    setState(() => _alsoUpdateLightLevel = value);
                  },
                ),
              ],
              const SizedBox(height: LeafiaSpacing.gutterMd),
              TactileButton(
                key: const ValueKey('save-lux-confirm-button'),
                label: 'Save Reading',
                icon: Icons.check_rounded,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                expand: true,
                onPressed: _saving ? null : () => _saveToSelectedSpace(spaces),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
