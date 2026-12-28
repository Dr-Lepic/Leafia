import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Settings card for optional OpenRouter BYOK plant identification & vision AI.
///
/// Stores the API key in encrypted device storage (`flutter_secure_storage`)
/// strictly outside SQLite and exported `.zip` backups.
class OpenRouterSettingsSection extends ConsumerStatefulWidget {
  const OpenRouterSettingsSection({super.key});

  @override
  ConsumerState<OpenRouterSettingsSection> createState() =>
      _OpenRouterSettingsSectionState();
}

class _OpenRouterSettingsSectionState
    extends ConsumerState<OpenRouterSettingsSection> {
  final _apiKeyController = TextEditingController();
  final _modelSlugController = TextEditingController();

  bool _hydratedSlug = false;
  bool _obscureKey = true;
  bool _savingKey = false;
  bool _savingSlug = false;
  bool _testingConnection = false;
  OpenRouterConnectionResult? _lastTestResult;

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelSlugController.dispose();
    super.dispose();
  }

  void _syncSlugIfNeeded(OpenRouterConfig config) {
    if (!_hydratedSlug) {
      _modelSlugController.text = config.normalizedModelSlug;
      _hydratedSlug = true;
    }
  }

  Future<void> _saveApiKey() async {
    if (_savingKey) return;
    final raw = _apiKeyController.text.trim();
    if (raw.isEmpty) return;

    setState(() {
      _savingKey = true;
      _lastTestResult = null;
    });
    try {
      await ref.read(openRouterConfigProvider.notifier).saveApiKey(raw);
      _apiKeyController.clear();
      if (!mounted) return;
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('OpenRouter API key saved to encrypted storage'),
          ),
        );
    } finally {
      if (mounted) setState(() => _savingKey = false);
    }
  }

  Future<void> _confirmClearApiKey() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: LeafiaColors.surfaceCard,
          shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
          title: const Text(
            'Remove OpenRouter API Key?',
            style: LeafiaTypography.headlineMd,
          ),
          content: const Text(
            'Leafia will delete your saved key from encrypted storage and continue using the built-in offline plant matcher.',
            style: LeafiaTypography.bodyMd,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const ValueKey('openrouter-confirm-clear-key'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: LeafiaColors.terracottaDeep,
              ),
              child: const Text('Remove Key'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    await ref.read(openRouterConfigProvider.notifier).clearApiKey();
    _apiKeyController.clear();
    if (!mounted) return;
    setState(() => _lastTestResult = null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('OpenRouter API key removed')),
      );
  }

  Future<void> _saveModelSlug([String? overrideSlug]) async {
    if (_savingSlug) return;
    final target = (overrideSlug ?? _modelSlugController.text).trim();
    final normalized = target.isEmpty
        ? OpenRouterService.defaultModelSlug
        : target;

    setState(() => _savingSlug = true);
    try {
      await ref
          .read(openRouterConfigProvider.notifier)
          .saveModelSlug(normalized);
      _modelSlugController.text = normalized;
      if (!mounted) return;
      HapticFeedback.selectionClick();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Vision model set to $normalized')),
        );
    } finally {
      if (mounted) setState(() => _savingSlug = false);
    }
  }

  Future<void> _testConnection() async {
    if (_testingConnection) return;
    setState(() {
      _testingConnection = true;
      _lastTestResult = null;
    });
    try {
      final pendingInput = _apiKeyController.text.trim();
      final result = await ref
          .read(openRouterConfigProvider.notifier)
          .testConnection(
            apiKeyOverride: pendingInput.isNotEmpty ? pendingInput : null,
          );
      if (!mounted) return;
      setState(() => _lastTestResult = result);
    } finally {
      if (mounted) setState(() => _testingConnection = false);
    }
  }

  Future<void> _openFreeVisionModelsSheet(String currentSlug) async {
    final chosenSlug = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FreeVisionModelsSheet(currentSlug: currentSlug),
    );
    if (!mounted || chosenSlug == null) return;
    await _saveModelSlug(chosenSlug);
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(openRouterConfigProvider);
    final config = configAsync.asData?.value ?? const OpenRouterConfig();
    if (configAsync.hasValue) {
      _syncSlugIfNeeded(config);
    }

    return Container(
      key: const ValueKey('settings-openrouter-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: LeafiaShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: LeafiaColors.sageTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.document_scanner_outlined,
                  size: 20,
                  color: LeafiaColors.forestGreen,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI & Scanner (OpenRouter)',
                      style: LeafiaTypography.titleMd,
                    ),
                    Text(
                      'Optional BYOK vision identification • 100% offline fallback',
                      style: LeafiaTypography.bodySm,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: config.hasApiKey
                      ? LeafiaColors.sageTint
                      : LeafiaColors.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  config.hasApiKey ? 'Key Saved' : 'Offline Only',
                  style: LeafiaTypography.labelSm.copyWith(
                    color: config.hasApiKey
                        ? LeafiaColors.onSageTint
                        : LeafiaColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),

          // Security & Backup Exclusion Note
          Container(
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: LeafiaColors.surfaceSubtle,
              borderRadius: LeafiaRadii.borderMd,
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: LeafiaColors.forestGreen,
                ),
                SizedBox(width: LeafiaSpacing.gutterSm),
                Expanded(
                  child: Text(
                    'Your OpenRouter API key is stored in encrypted device storage and is strictly excluded from SQLite and exported ZIP backups.',
                    style: LeafiaTypography.bodySm,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: LeafiaSpacing.gutterMd),

          if (config.hasApiKey) ...[
            Container(
              key: const ValueKey('openrouter-saved-key-banner'),
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterMd,
                vertical: LeafiaSpacing.gutterSm,
              ),
              decoration: BoxDecoration(
                color: LeafiaColors.sageTint,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(color: LeafiaColors.sageBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.vpn_key_outlined,
                    size: 18,
                    color: LeafiaColors.forestGreen,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      'Saved key: ${config.maskedApiKey}',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: LeafiaColors.onSageTint),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('openrouter-clear-key-button'),
                    onPressed: _confirmClearApiKey,
                    style: TextButton.styleFrom(
                      foregroundColor: LeafiaColors.terracottaDeep,
                    ),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
          ],

          TextField(
            key: const ValueKey('openrouter-api-key-field'),
            controller: _apiKeyController,
            obscureText: _obscureKey,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: config.hasApiKey
                  ? 'Replace OpenRouter API Key'
                  : 'OpenRouter API Key (sk-or-...)',
              hintText: 'sk-or-v1-...',
              suffixIcon: IconButton(
                tooltip: _obscureKey ? 'Show key' : 'Hide key',
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
                icon: Icon(
                  _obscureKey
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),

          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: const ValueKey('openrouter-save-key-button'),
                  label: _savingKey ? 'Saving...' : 'Save Key',
                  icon: Icons.save_outlined,
                  compact: true,
                  backgroundColor: LeafiaColors.forestGreen,
                  foregroundColor: LeafiaColors.onForestGreen,
                  lipColor: LeafiaColors.forestGreenLip,
                  expand: true,
                  onPressed: _savingKey ? null : _saveApiKey,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: TactileButton.subtle(
                  key: const ValueKey('openrouter-test-connection-button'),
                  label: _testingConnection ? 'Testing...' : 'Test Connection',
                  icon: Icons.wifi_tethering_rounded,
                  compact: true,
                  expand: true,
                  onPressed: _testingConnection ? null : _testConnection,
                ),
              ),
            ],
          ),

          if (_lastTestResult != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              key: const ValueKey('openrouter-test-result-banner'),
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: _lastTestResult!.ok
                    ? LeafiaColors.sageTint
                    : LeafiaColors.terracottaTint,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(
                  color: _lastTestResult!.ok
                      ? LeafiaColors.sageBorder
                      : LeafiaColors.terracottaClay,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _lastTestResult!.ok
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    size: 18,
                    color: _lastTestResult!.ok
                        ? LeafiaColors.forestGreen
                        : LeafiaColors.terracottaDeep,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      _lastTestResult!.message,
                      style: LeafiaTypography.bodySm.copyWith(
                        color: _lastTestResult!.ok
                            ? LeafiaColors.onSageTint
                            : LeafiaColors.onTerracottaTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: LeafiaSpacing.gutterLg),
          const Divider(height: 1, color: LeafiaColors.outlineSubtle),
          const SizedBox(height: LeafiaSpacing.gutterMd),

          const Text(
            'Vision Model Slug',
            style: LeafiaTypography.labelLg,
          ),
          const SizedBox(height: 2),
          const Text(
            'Defaults to openrouter/free auto-router. Custom :free slugs automatically fail over to openrouter/free on 429 rate limits.',
            style: LeafiaTypography.bodySm,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),

          TextField(
            key: const ValueKey('openrouter-model-slug-field'),
            controller: _modelSlugController,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              hintText: OpenRouterService.defaultModelSlug,
              suffixIcon: IconButton(
                key: const ValueKey('openrouter-reset-slug-button'),
                tooltip: 'Reset to openrouter/free',
                onPressed: () =>
                    _saveModelSlug(OpenRouterService.defaultModelSlug),
                icon: const Icon(Icons.restart_alt_rounded, size: 20),
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),

          Row(
            children: [
              Expanded(
                child: TactileButton.subtle(
                  key: const ValueKey('openrouter-save-slug-button'),
                  label: _savingSlug ? 'Saving...' : 'Save Model',
                  icon: Icons.check_rounded,
                  compact: true,
                  expand: true,
                  onPressed: _savingSlug ? null : () => _saveModelSlug(),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: TactileButton(
                  key: const ValueKey('openrouter-browse-models-button'),
                  label: 'Browse Free Vision',
                  icon: Icons.auto_awesome_outlined,
                  compact: true,
                  backgroundColor: LeafiaColors.waterBlueDeep,
                  foregroundColor: LeafiaColors.onWaterBlueDeep,
                  lipColor: LeafiaColors.waterBlueLip,
                  expand: true,
                  onPressed: () =>
                      _openFreeVisionModelsSheet(config.normalizedModelSlug),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FreeVisionModelsSheet extends ConsumerStatefulWidget {
  const _FreeVisionModelsSheet({required this.currentSlug});

  final String currentSlug;

  @override
  ConsumerState<_FreeVisionModelsSheet> createState() =>
      _FreeVisionModelsSheetState();
}

class _FreeVisionModelsSheetState
    extends ConsumerState<_FreeVisionModelsSheet> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<OpenRouterModelOption> _models = const [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadModels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadModels() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref
          .read(openRouterConfigProvider.notifier)
          .fetchFreeVisionModels();
      if (!mounted) return;
      setState(() {
        _models = list;
        _loading = false;
      });
    } on OpenRouterException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load free vision models right now.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? _models
        : _models.where((m) {
            return m.id.toLowerCase().contains(normalized) ||
                m.name.toLowerCase().contains(normalized);
          }).toList();

    return Material(
      color: LeafiaColors.creamCanvas,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LeafiaRadii.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterSm,
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LeafiaColors.outlineSubtle,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Free Vision Models',
                            style: LeafiaTypography.headlineMd,
                          ),
                          Text(
                            'Live catalog filtered to \$0 prompt + image input',
                            style: LeafiaTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh models',
                      onPressed: _loading ? null : _loadModels,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: LeafiaColors.forestGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                TextField(
                  key: const ValueKey('free-models-search-field'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Filter by model name or slug...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: LeafiaColors.forestGreen,
                    ),
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: LeafiaColors.forestGreen,
                          ),
                        )
                      : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 36,
                                color: LeafiaColors.textMuted,
                              ),
                              const SizedBox(height: LeafiaSpacing.gutterSm),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: LeafiaTypography.bodyMd,
                              ),
                              const SizedBox(height: LeafiaSpacing.gutterMd),
                              TactileButton.subtle(
                                label: 'Retry',
                                compact: true,
                                onPressed: _loadModels,
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: LeafiaSpacing.gutterSm),
                          itemBuilder: (context, index) {
                            final model = filtered[index];
                            final selected = model.id == widget.currentSlug;
                            return Material(
                              color: selected
                                  ? LeafiaColors.sageTint
                                  : LeafiaColors.surfaceCard,
                              borderRadius: LeafiaRadii.borderLg,
                              child: InkWell(
                                key: ValueKey('free-model-option-${model.id}'),
                                borderRadius: LeafiaRadii.borderLg,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  Navigator.of(context).pop(model.id);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(
                                    LeafiaSpacing.gutterMd,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: LeafiaRadii.borderLg,
                                    border: Border.all(
                                      color: selected
                                          ? LeafiaColors.forestGreen
                                          : LeafiaColors.outlineSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              model.name,
                                              style: LeafiaTypography.titleMd,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              model.id,
                                              style: LeafiaTypography.bodySm
                                                  .copyWith(
                                                    color: LeafiaColors
                                                        .forestGreen,
                                                  ),
                                            ),
                                            if (model.contextLength != null)
                                              Text(
                                                'Context: ${model.contextLength} tokens',
                                                style: LeafiaTypography.tabular(
                                                  LeafiaTypography.bodySm,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        selected
                                            ? Icons.check_circle_rounded
                                            : Icons.chevron_right_rounded,
                                        color: selected
                                            ? LeafiaColors.forestGreen
                                            : LeafiaColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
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
