import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the modal bottom sheet for searching global cities (Open-Meteo) or
/// choosing an instant offline preset location.
Future<WeatherLocation?> showCitySearchSheet(
  BuildContext context, {
  WeatherLocation? activeLocation,
}) {
  return showModalBottomSheet<WeatherLocation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CitySearchSheet(activeLocation: activeLocation),
  );
}

class CitySearchSheet extends ConsumerStatefulWidget {
  const CitySearchSheet({super.key, this.activeLocation});

  final WeatherLocation? activeLocation;

  @override
  ConsumerState<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends ConsumerState<CitySearchSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<WeatherLocation> _results = WeatherLocation.presetLocations;
  bool _isSearching = false;
  bool _isSaving = false;
  int _searchGeneration = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isSearching = false;
        _results = WeatherLocation.presetLocations;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 220), () {
      _runSearch(trimmed);
    });
    setState(() {});
  }

  Future<void> _runSearch(String query) async {
    final generation = ++_searchGeneration;
    setState(() => _isSearching = true);
    try {
      final matches = await ref
          .read(weatherDaylightServiceProvider)
          .searchCities(query);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _results = matches;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _results = WeatherLocation.presetLocations;
        _isSearching = false;
      });
    }
  }

  Future<void> _selectCity(WeatherLocation location) async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    setState(() => _isSaving = true);
    try {
      await ref.read(weatherSnapshotProvider.notifier).selectLocation(location);
      if (mounted) {
        Navigator.of(context).pop(location);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasQuery = _searchController.text.trim().isNotEmpty;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: context.leafia.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LeafiaRadii.xl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.leafia.outlineSubtle,
                borderRadius: LeafiaRadii.borderFull,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.gutterXl,
              LeafiaSpacing.gutterLg,
              LeafiaSpacing.gutterXl,
              LeafiaSpacing.gutterMd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose City',
                  style: LeafiaTypography.headlineMd,
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                const Text(
                  'Search via Open-Meteo or select an offline city preset for sunrise & sunset.',
                  style: LeafiaTypography.bodySm,
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                TextField(
                  key: const ValueKey('city-search-input'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (value) {
                    _debounce?.cancel();
                    _runSearch(value.trim());
                  },
                  decoration: InputDecoration(
                    hintText: 'Search city (e.g., Dhaka, Tokyo, London)',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: context.leafia.forestGreen,
                    ),
                    suffixIcon: hasQuery
                        ? IconButton(
                            key: const ValueKey('city-search-clear'),
                            tooltip: 'Clear search',
                            icon: Icon(
                              Icons.close_rounded,
                              color: context.leafia.textMuted,
                            ),
                            onPressed: () {
                              _debounce?.cancel();
                              _searchController.clear();
                              setState(() {
                                _isSearching = false;
                                _results = WeatherLocation.presetLocations;
                              });
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Row(
                  children: [
                    Text(
                      hasQuery ? 'Matching Cities' : 'Offline Curated Cities',
                      style: LeafiaTypography.labelSm,
                    ),
                    const Spacer(),
                    if (_isSearching || _isSaving)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.leafia.forestGreen,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Flexible(
            child: _results.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      LeafiaSpacing.gutterXl,
                      LeafiaSpacing.gutterMd,
                      LeafiaSpacing.gutterXl,
                      LeafiaSpacing.section,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderLg,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'No matching cities found',
                            style: LeafiaTypography.labelLg,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterXs),
                          const Text(
                            'Try another spelling or clear search to pick from offline presets.',
                            style: LeafiaTypography.bodySm,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                      LeafiaSpacing.gutterXl,
                      0,
                      LeafiaSpacing.gutterXl,
                      LeafiaSpacing.section,
                    ),
                    itemCount: _results.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: LeafiaSpacing.gutterSm),
                    itemBuilder: (context, index) {
                      final city = _results[index];
                      final isSelected = city == widget.activeLocation;
                      return _CityOptionTile(
                        key: ValueKey('city-option-${city.cityName}'),
                        location: city,
                        isSelected: isSelected,
                        disabled: _isSaving,
                        onTap: () => _selectCity(city),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CityOptionTile extends StatelessWidget {
  const _CityOptionTile({
    super.key,
    required this.location,
    required this.isSelected,
    required this.disabled,
    required this.onTap,
  });

  final WeatherLocation location;
  final bool isSelected;
  final bool disabled;
  final VoidCallback onTap;

  String _formatCoords(WeatherLocation loc) {
    final latHem = loc.latitude >= 0 ? 'N' : 'S';
    final lonHem = loc.longitude >= 0 ? 'E' : 'W';
    final lat = loc.latitude.abs().toStringAsFixed(1);
    final lon = loc.longitude.abs().toStringAsFixed(1);
    return '$lat°$latHem, $lon°$lonHem';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: location.displayLabel,
      child: Material(
        color: isSelected ? context.leafia.sageTint : context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderMd,
        child: InkWell(
          borderRadius: LeafiaRadii.borderMd,
          onTap: disabled ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterLg,
              vertical: LeafiaSpacing.gutterMd,
            ),
            decoration: BoxDecoration(
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(
                color: isSelected
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: isSelected
                      ? context.leafia.forestGreen
                      : context.leafia.textMuted,
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.displayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.labelLg.copyWith(
                          color: isSelected
                              ? context.leafia.onSageTint
                              : context.leafia.onSurfaceCard,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatCoords(location),
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodySm,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: context.leafia.forestGreen,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
