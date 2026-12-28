import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/features/settings/widgets/city_search_sheet.dart';
import 'package:leafia/features/settings/widgets/settings_section_card.dart';
import 'package:material_ui/material_ui.dart';

/// Section 2 of Settings: Weather & Daylight Arc location selection, cached
/// temperature/humidity, sunrise/sunset display, refresh, and offline reset.
class WeatherLocationSection extends ConsumerStatefulWidget {
  const WeatherLocationSection({super.key});

  @override
  ConsumerState<WeatherLocationSection> createState() =>
      _WeatherLocationSectionState();
}

class _WeatherLocationSectionState
    extends ConsumerState<WeatherLocationSection> {
  bool _isRefreshing = false;

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openCityPicker(WeatherLocation? activeLocation) async {
    HapticFeedback.selectionClick();
    final selected = await showCitySearchSheet(
      context,
      activeLocation: activeLocation,
    );
    if (selected != null && mounted) {
      _showSnackBar('Weather location set to ${selected.displayLabel}');
    }
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    HapticFeedback.selectionClick();
    setState(() => _isRefreshing = true);
    try {
      final snapshot = await ref
          .read(weatherSnapshotProvider.notifier)
          .refreshWeather();
      if (snapshot.isOfflineFallback) {
        _showSnackBar('Offline — showing local astronomical daylight');
      } else {
        _showSnackBar(
          'Weather updated: ${snapshot.temperatureC}°C • ${snapshot.humidityPercent}%',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _handleResetOffline() async {
    if (_isRefreshing) return;
    HapticFeedback.selectionClick();
    setState(() => _isRefreshing = true);
    try {
      await ref.read(weatherSnapshotProvider.notifier).clearLocation();
      _showSnackBar('Reset to offline default daylight (6:00 AM – 6:00 PM)');
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(weatherSnapshotProvider);
    final now = ref.watch(todayClockProvider)();
    final defaultDaylight = SolarDaylightCalculator.defaultDaylight(now);

    final snapshot =
        snapshotAsync.asData?.value ??
        CachedWeatherSnapshot(
          temperatureC: WeatherDaylightService.defaultTemperatureC,
          humidityPercent: WeatherDaylightService.defaultHumidityPercent,
          sunrise: defaultDaylight.sunrise,
          sunset: defaultDaylight.sunset,
          fetchedAt: now,
          location: null,
          isOfflineFallback: true,
        );

    final location = snapshot.location;
    final locationLabel =
        location?.displayLabel ?? 'Offline Default (6:00 AM – 6:00 PM)';
    final isCachedOnline = !snapshot.isOfflineFallback;
    final sunriseLabel = formatClockTime(
      snapshot.sunrise.hour,
      snapshot.sunrise.minute,
    );
    final sunsetLabel = formatClockTime(
      snapshot.sunset.hour,
      snapshot.sunset.minute,
    );

    return SettingsSectionCard(
      key: const ValueKey('settings-weather-section'),
      icon: Icons.wb_sunny_outlined,
      iconBackground: context.leafia.terracottaTint,
      iconColor: context.leafia.sunAmber,
      title: 'Weather & Daylight Arc',
      subtitle: 'Drives Today header & sunrise-to-sunset curve',
      trailing: _WeatherStatusPill(
        key: const ValueKey('weather-status-pill'),
        isCachedOnline: isCachedOnline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
            decoration: BoxDecoration(
              color: context.leafia.surfaceSubtle,
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(color: context.leafia.outlineSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: context.leafia.forestGreen,
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterXs),
                    Expanded(
                      child: Text(
                        locationLabel,
                        key: const ValueKey('weather-active-location'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.labelLg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Text(
                  '${snapshot.temperatureC}°C • ${snapshot.humidityPercent}%',
                  key: const ValueKey('weather-temp-humidity'),
                  style: LeafiaTypography.tabular(LeafiaTypography.headlineMd),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Wrap(
                  spacing: LeafiaSpacing.gutterLg,
                  runSpacing: LeafiaSpacing.gutterXs,
                  children: [
                    _DaylightMetric(
                      icon: Icons.wb_twilight_rounded,
                      label: 'Sunrise $sunriseLabel',
                    ),
                    _DaylightMetric(
                      icon: Icons.nights_stay_outlined,
                      label: 'Sunset $sunsetLabel',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: const ValueKey('choose-city-button'),
                  label: 'Choose City',
                  icon: Icons.travel_explore_rounded,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: _isRefreshing
                      ? null
                      : () => _openCityPicker(location),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Semantics(
                button: true,
                label: 'Refresh weather',
                child: Material(
                  color: context.leafia.surfaceSubtle,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const ValueKey('refresh-weather-button'),
                    customBorder: const CircleBorder(),
                    onTap: _isRefreshing ? null : _handleRefresh,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: Center(
                        child: _isRefreshing
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.leafia.forestGreen,
                                ),
                              )
                            : Icon(
                                Icons.refresh_rounded,
                                size: 22,
                                color: context.leafia.forestGreen,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (location != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            TactileButton.subtle(
              key: const ValueKey('reset-offline-weather-button'),
              label: 'Reset to Offline',
              icon: Icons.cloud_off_rounded,
              expand: true,
              onPressed: _isRefreshing ? null : _handleResetOffline,
            ),
          ],
        ],
      ),
    );
  }
}

class _WeatherStatusPill extends StatelessWidget {
  const _WeatherStatusPill({super.key, required this.isCachedOnline});

  final bool isCachedOnline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: isCachedOnline
            ? context.leafia.sageTint
            : context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(
          color: isCachedOnline
              ? context.leafia.sageBorder
              : context.leafia.outlineSubtle,
        ),
      ),
      child: Text(
        isCachedOnline ? 'Cached Open-Meteo' : 'Offline Daylight',
        style: LeafiaTypography.labelSm.copyWith(
          color: isCachedOnline
              ? context.leafia.onSageTint
              : context.leafia.onSurfaceSubtle,
        ),
      ),
    );
  }
}

class _DaylightMetric extends StatelessWidget {
  const _DaylightMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: context.leafia.sunAmber),
        const SizedBox(width: LeafiaSpacing.gutterXs),
        Text(
          label,
          style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
        ),
      ],
    );
  }
}
