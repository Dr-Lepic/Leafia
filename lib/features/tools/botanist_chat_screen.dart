import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/botanist_chat_service.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_doctor_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Overridable context-aware AI Botanist ("Dr. Flora") service provider.
final botanistChatServiceProvider = Provider<BotanistChatService>(
  (ref) => BotanistChatService(
    openRouterService: ref.watch(openRouterServiceProvider),
    clock: ref.watch(todayClockProvider),
  ),
);

final _plantRecentCareLogsProvider = StreamProvider.autoDispose
    .family<List<CareLog>, int>((ref, plantId) {
      final db = ref.watch(appDatabaseProvider);
      return (db.select(db.careLogs)
            ..where((t) => t.plantId.equals(plantId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.loggedAt),
              (t) => OrderingTerm.desc(t.id),
            ])
            ..limit(20))
          .watch();
    });

final _plantDiagnosesProvider = StreamProvider.autoDispose
    .family<List<HealthDiagnose>, int>((ref, plantId) {
      return ref
          .watch(healthDiagnosesDaoProvider)
          .watchDiagnosesForPlant(plantId);
    });

const List<String> _starterQuestions = [
  'Why are leaves yellowing?',
  'Best watering cadence?',
  'Soil mix & repotting tips',
  'Is this pet-safe?',
];

/// Context-aware AI Botanist Q&A screen (`/tools/botanist`).
///
/// Scopes conversation to either General Advice or a real Drift plant (injecting
/// its [PlantPassportData], recent [CareLog] entries including Still Damp
/// snoozes, and active [HealthDiagnose] records into [PlantDoctorContext]).
/// Degrades cleanly to deterministic offline botanical guidance when offline,
/// unconfigured, or rate-limited.
class BotanistChatScreen extends ConsumerStatefulWidget {
  const BotanistChatScreen({super.key, this.initialPlantId});

  final int? initialPlantId;

  @override
  ConsumerState<BotanistChatScreen> createState() => _BotanistChatScreenState();
}

class _BotanistChatScreenState extends ConsumerState<BotanistChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();

  final List<BotanistChatMessage> _messages = <BotanistChatMessage>[];
  int? _selectedPlantId;
  bool _isSending = false;
  int _chatSessionEpoch = 0;

  @override
  void initState() {
    super.initState();
    _selectedPlantId = widget.initialPlantId;
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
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

  void _openSettings() {
    HapticFeedback.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/settings');
    }
  }

  void _selectPlant(int? plantId) {
    if (_selectedPlantId == plantId) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPlantId = plantId;
    });
  }

  void _clearChat() {
    if (_messages.isEmpty && !_isSending) return;
    HapticFeedback.selectionClick();
    setState(() {
      _chatSessionEpoch++;
      _messages.clear();
      _isSending = false;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: LeafiaMotion.accordionToggleDuration,
          curve: LeafiaMotion.accordionToggleCurve,
        );
      }
    });
  }

  PlantDoctorContext? _buildPlantDoctorContext({
    required int? selectedPlantId,
    required List<PlantSummary> summaries,
    required PlantPassportData? passport,
    required List<CareLog> recentLogs,
    required List<HealthDiagnose> diagnoses,
    required DateTime now,
  }) {
    if (selectedPlantId == null) return null;

    PlantSummary? summaryMatch;
    for (final summary in summaries) {
      if (summary.plant.id == selectedPlantId) {
        summaryMatch = summary;
        break;
      }
    }

    final plant = passport?.plant ?? summaryMatch?.plant;
    final space = passport?.space ?? summaryMatch?.space;
    final soilMix = passport?.soilMix ?? summaryMatch?.soilMix;
    if (plant == null || space == null) return null;

    final stillDampCount = recentLogs
        .where((log) => log.action == CareLogAction.stillDampSnoozed)
        .length;

    final recentCareSummary = _formatRecentCareSummary(
      logs: recentLogs,
      primaryWaterSchedule:
          passport?.primaryWaterSchedule ?? summaryMatch?.nextWaterSchedule,
      now: now,
    );

    final activeDiagnoses = diagnoses
        .where((d) => d.status != HealthDiagnosisStatus.recovered)
        .toList();
    final activeDiagnosesSummary = activeDiagnoses.isEmpty
        ? null
        : activeDiagnoses
              .take(3)
              .map(
                (d) =>
                    '${d.diagnosisTitle} (${d.status.displayName.toLowerCase()}, ${d.severity})',
              )
              .join('; ');

    return PlantDoctorContext(
      plantId: plant.id,
      nickname: plant.nickname,
      speciesName: plant.speciesName,
      potMaterial: plant.potMaterial,
      potSizeInches: plant.potSizeInches,
      hasDrainage: plant.hasDrainage,
      soilMixName: soilMix?.name,
      spaceName: space.name,
      lightLevel: space.lightLevel,
      measuredLux: space.measuredLux,
      recentCareSummary: recentCareSummary,
      stillDampCount: stillDampCount,
      activeDiagnosesSummary: activeDiagnosesSummary,
    );
  }

  Future<void> _sendMessage({
    String? presetQuestion,
    required PlantDoctorContext? plantContext,
  }) async {
    if (_isSending) return;
    final question = (presetQuestion ?? _inputController.text).trim();
    if (question.isEmpty) return;

    HapticFeedback.lightImpact();
    final priorHistory = List<BotanistChatMessage>.unmodifiable(_messages);
    final now = ref.read(todayClockProvider)();
    final epoch = _chatSessionEpoch;

    if (presetQuestion == null) {
      _inputController.clear();
    }

    setState(() {
      _messages.add(
        BotanistChatMessage(
          role: BotanistChatMessage.roleUser,
          content: question,
          timestamp: now,
        ),
      );
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final service = ref.read(botanistChatServiceProvider);
      final reply = await service.ask(
        question: question,
        history: priorHistory,
        plantContext: plantContext,
      );
      if (!mounted || _chatSessionEpoch != epoch) return;
      HapticFeedback.selectionClick();
      setState(() {
        _messages.add(reply);
        _isSending = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted || _chatSessionEpoch != epoch) return;
      final fallbackTimestamp = ref.read(todayClockProvider)();
      setState(() {
        _messages.add(
          BotanistChatMessage(
            role: BotanistChatMessage.roleAssistant,
            content: BotanistChatService.buildOfflineReply(
              question: question,
              plantContext: plantContext,
              fallbackReason: 'Unexpected error while contacting AI Botanist.',
            ),
            timestamp: fallbackTimestamp,
            isOfflineFallback: true,
          ),
        );
        _isSending = false;
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final config =
        ref.watch(openRouterConfigProvider).asData?.value ??
        const OpenRouterConfig();
    final summaries =
        ref.watch(plantSummariesStreamProvider).asData?.value ??
        const <PlantSummary>[];
    final now = ref.watch(todayClockProvider)();

    final selectedId = _selectedPlantId;
    final passport = selectedId != null
        ? ref.watch(plantPassportStreamProvider(selectedId)).asData?.value
        : null;
    final recentLogs = selectedId != null
        ? (ref.watch(_plantRecentCareLogsProvider(selectedId)).asData?.value ??
              const <CareLog>[])
        : const <CareLog>[];
    final diagnoses = selectedId != null
        ? (ref.watch(_plantDiagnosesProvider(selectedId)).asData?.value ??
              const <HealthDiagnose>[])
        : const <HealthDiagnose>[];

    final activeDiagnosesCount = diagnoses
        .where((d) => d.status != HealthDiagnosisStatus.recovered)
        .length;

    final plantContext = _buildPlantDoctorContext(
      selectedPlantId: selectedId,
      summaries: summaries,
      passport: passport,
      recentLogs: recentLogs,
      diagnoses: diagnoses,
      now: now,
    );

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: context.leafia.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterSm,
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('botanist-back-button'),
                        customBorder: const CircleBorder(),
                        onTap: _handleBack,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: context.leafia.surfaceCard,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.leafia.outlineSubtle,
                                ),
                                boxShadow: context.leafia.pillShadow,
                              ),
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: context.leafia.forestGreen,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Botanist',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.headlineMd,
                        ),
                        Text(
                          'Plant-aware indoor care Q&A',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  _BotanistAiStatusPill(
                    hasApiKey: config.hasApiKey,
                    onTap: _openSettings,
                  ),
                ],
              ),
            ),

            // Plant Context Selector Bar
            SizedBox(
              height: 52,
              child: ListView.separated(
                key: const ValueKey('botanist-plant-selector-bar'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.pageMargin,
                  vertical: 2,
                ),
                itemCount: summaries.length + 1,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _PlantContextChip(
                      key: const ValueKey('botanist-plant-chip-general'),
                      label: 'General Advice',
                      icon: Icons.spa_outlined,
                      selected: _selectedPlantId == null,
                      disableAnimations: disableAnimations,
                      onTap: () => _selectPlant(null),
                    );
                  }
                  final summary = summaries[index - 1];
                  return _PlantContextChip(
                    key: ValueKey('botanist-plant-chip-${summary.plant.id}'),
                    label: summary.plant.nickname,
                    icon: Icons.eco_outlined,
                    selected: _selectedPlantId == summary.plant.id,
                    disableAnimations: disableAnimations,
                    onTap: () => _selectPlant(summary.plant.id),
                  );
                },
              ),
            ),

            // Compact Context Summary Strip when a plant is selected
            if (plantContext != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterSm,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterXs,
                ),
                child: _PlantContextSummaryStrip(
                  contextData: plantContext,
                  activeDiagnosesCount: activeDiagnosesCount,
                ),
              ),

            // Chat Message List or Empty Welcome + Starter Chips
            Expanded(
              child: _messages.isEmpty && !_isSending
                  ? _EmptyChatWelcome(
                      plantContext: plantContext,
                      hasApiKey: config.hasApiKey,
                      onSelectStarter: (question) => _sendMessage(
                        presetQuestion: question,
                        plantContext: plantContext,
                      ),
                    )
                  : ListView.separated(
                      key: const ValueKey('botanist-message-list'),
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(
                        LeafiaSpacing.pageMargin,
                        LeafiaSpacing.gutterMd,
                        LeafiaSpacing.pageMargin,
                        LeafiaSpacing.gutterLg,
                      ),
                      itemCount: _messages.length + (_isSending ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                      itemBuilder: (context, index) {
                        if (index == _messages.length) {
                          return _TypingIndicatorBubble(
                            disableAnimations: disableAnimations,
                          );
                        }
                        return _ChatMessageBubble(
                          key: ValueKey('botanist-message-$index'),
                          message: _messages[index],
                        );
                      },
                    ),
            ),

            // Bottom Composer Bar (respects SafeArea bottom insets)
            _BotanistComposerBar(
              controller: _inputController,
              focusNode: _inputFocusNode,
              isSending: _isSending,
              hasMessages: _messages.isNotEmpty,
              selectedPlantNickname: plantContext?.nickname,
              disableAnimations: disableAnimations,
              onSend: () => _sendMessage(plantContext: plantContext),
              onClearChat: _clearChat,
            ),
          ],
        ),
      ),
    );
  }
}

class _BotanistAiStatusPill extends StatelessWidget {
  const _BotanistAiStatusPill({required this.hasApiKey, required this.onTap});

  final bool hasApiKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hasApiKey
          ? 'OpenRouter AI ready, open settings'
          : 'Offline tips mode, open settings to configure OpenRouter AI',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('botanist-ai-settings-pill'),
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterMd,
                  vertical: LeafiaSpacing.gutterXs,
                ),
                decoration: BoxDecoration(
                  color: hasApiKey
                      ? context.leafia.sageTint
                      : context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                  border: Border.all(
                    color: hasApiKey
                        ? context.leafia.sageBorder
                        : context.leafia.outlineSubtle,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasApiKey
                          ? Icons.auto_awesome_rounded
                          : Icons.menu_book_outlined,
                      size: 15,
                      color: hasApiKey
                          ? context.leafia.forestGreen
                          : context.leafia.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasApiKey ? 'AI Ready' : 'Offline Tips',
                      style: LeafiaTypography.labelSm.copyWith(
                        color: hasApiKey
                            ? context.leafia.onSageTint
                            : context.leafia.onSurfaceSubtle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlantContextChip extends StatelessWidget {
  const _PlantContextChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : LeafiaMotion.tapPressDuration,
            curve: LeafiaMotion.tapPressCurve,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? context.leafia.forestGreen
                  : context.leafia.surfaceCard,
              borderRadius: LeafiaRadii.borderFull,
              border: Border.all(
                color: selected
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
              boxShadow: selected ? const [] : context.leafia.pillShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected
                      ? context.leafia.onForestGreen
                      : context.leafia.forestGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: selected
                        ? context.leafia.onForestGreen
                        : context.leafia.onSurfaceCard,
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

class _PlantContextSummaryStrip extends StatelessWidget {
  const _PlantContextSummaryStrip({
    required this.contextData,
    required this.activeDiagnosesCount,
  });

  final PlantDoctorContext contextData;
  final int activeDiagnosesCount;

  @override
  Widget build(BuildContext context) {
    final potParts = <String>[];
    if (contextData.potMaterial != null) {
      potParts.add(contextData.potMaterial!.displayName);
    }
    if (contextData.potSizeInches != null && contextData.potSizeInches! > 0) {
      potParts.add('${_formatPotSize(contextData.potSizeInches!)} in');
    }
    final potLabel = potParts.join(' • ');

    final lightParts = <String>[];
    if (contextData.lightLevel != null) {
      lightParts.add(contextData.lightLevel!.displayName);
    }
    if (contextData.measuredLux != null && contextData.measuredLux! >= 0) {
      lightParts.add('${_formatIntWithCommas(contextData.measuredLux!)} lux');
    }
    final lightLabel = lightParts.join(' • ');

    final species = contextData.speciesName?.trim() ?? '';
    final soilMix = contextData.soilMixName?.trim() ?? '';

    return Container(
      key: const ValueKey('botanist-context-summary'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: context.leafia.sageTint,
        borderRadius: LeafiaRadii.borderMd,
        border: Border.all(color: context.leafia.sageBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.badge_outlined,
                size: 15,
                color: context.leafia.forestGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  species.isNotEmpty
                      ? species
                      : (contextData.nickname ?? 'Selected plant'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: context.leafia.onSageTint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (contextData.spaceName != null &&
                  contextData.spaceName!.trim().isNotEmpty) ...[
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Text(
                  contextData.spaceName!.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.bodySm.copyWith(
                    color: context.leafia.onSageTint,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: 6,
            children: [
              if (potLabel.isNotEmpty)
                _ContextMetricBadge(
                  icon: Icons.yard_outlined,
                  label: potLabel,
                  tabular: true,
                ),
              if (contextData.hasDrainage == false)
                _ContextMetricBadge(
                  icon: Icons.warning_amber_rounded,
                  label: 'No drainage',
                  backgroundColor: context.leafia.terracottaTint,
                  foregroundColor: context.leafia.onTerracottaTint,
                ),
              if (soilMix.isNotEmpty)
                _ContextMetricBadge(icon: Icons.layers_outlined, label: soilMix),
              if (lightLabel.isNotEmpty)
                _ContextMetricBadge(
                  icon: Icons.wb_sunny_outlined,
                  label: lightLabel,
                  tabular: true,
                ),
              if (contextData.stillDampCount > 0)
                _ContextMetricBadge(
                  icon: Icons.water_drop_outlined,
                  label: '${contextData.stillDampCount} Still Damp',
                  backgroundColor: context.leafia.waterTint,
                  foregroundColor: context.leafia.onWaterTint,
                  tabular: true,
                ),
              if (activeDiagnosesCount > 0)
                _ContextMetricBadge(
                  icon: Icons.healing_outlined,
                  label: activeDiagnosesCount == 1
                      ? '1 active issue'
                      : '$activeDiagnosesCount active issues',
                  backgroundColor: context.leafia.terracottaTint,
                  foregroundColor: context.leafia.onTerracottaTint,
                  tabular: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContextMetricBadge extends StatelessWidget {
  const _ContextMetricBadge({
    required this.icon,
    required this.label,
    this.backgroundColor,
    this.foregroundColor,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final bg = backgroundColor ?? palette.surfaceCard;
    final fg = foregroundColor ?? palette.onSageTint;
    final baseStyle = LeafiaTypography.labelSm.copyWith(
      fontSize: 11,
      color: fg,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: tabular ? LeafiaTypography.tabular(baseStyle) : baseStyle,
          ),
        ],
      ),
    );
  }
}

class _EmptyChatWelcome extends StatelessWidget {
  const _EmptyChatWelcome({
    required this.plantContext,
    required this.hasApiKey,
    required this.onSelectStarter,
  });

  final PlantDoctorContext? plantContext;
  final bool hasApiKey;
  final ValueChanged<String> onSelectStarter;

  @override
  Widget build(BuildContext context) {
    final subtitle = plantContext != null
        ? 'Ask anything about ${plantContext!.displayLabel}. Dr. Flora automatically uses its pot, soil mix, light spot, care history, and active diagnoses.'
        : 'Ask anything about watering schedules, yellowing leaves, soil blends, propagation, or pet safety for your indoor plants.';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        LeafiaSpacing.pageMargin,
        LeafiaSpacing.gutterLg,
        LeafiaSpacing.pageMargin,
        LeafiaSpacing.section,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.leafia.sageTint,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.leafia.sageBorder),
                      ),
                      child: Icon(
                        Icons.spa_rounded,
                        color: context.leafia.forestGreen,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ask Dr. Flora',
                            style: LeafiaTypography.titleMd,
                          ),
                          Text(
                            hasApiKey
                                ? 'Powered by OpenRouter + offline fallback'
                                : '100% offline encyclopedia & care tips active',
                            style: LeafiaTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Text(subtitle, style: LeafiaTypography.bodyMd),
              ],
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterXl),
          const Text(
            'Quick starter questions',
            style: LeafiaTypography.labelSm,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              for (var i = 0; i < _starterQuestions.length; i++)
                _StarterQuestionChip(
                  key: ValueKey('botanist-starter-chip-$i'),
                  label: _starterQuestions[i],
                  onTap: () => onSelectStarter(_starterQuestions[i]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StarterQuestionChip extends StatelessWidget {
  const _StarterQuestionChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              borderRadius: LeafiaRadii.borderFull,
              border: Border.all(color: context.leafia.outlineSubtle),
              boxShadow: context.leafia.pillShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 15,
                  color: context.leafia.forestGreen,
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Flexible(
                  child: Text(
                    label,
                    style: LeafiaTypography.labelSm.copyWith(
                      color: context.leafia.onSurfaceCard,
                    ),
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

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({super.key, required this.message});

  final BotanistChatMessage message;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.84;
    final formattedTime = _formatTime12h(message.timestamp);

    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.gutterLg,
              LeafiaSpacing.gutterMd,
              LeafiaSpacing.gutterLg,
              LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: context.leafia.forestGreen,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(LeafiaRadii.lg),
                topRight: Radius.circular(LeafiaRadii.lg),
                bottomLeft: Radius.circular(LeafiaRadii.lg),
                bottomRight: Radius.circular(LeafiaRadii.sm),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  message.content,
                  style: LeafiaTypography.bodyMd.copyWith(
                    color: context.leafia.onForestGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formattedTime,
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.bodySm.copyWith(
                      fontSize: 11,
                      color: context.leafia.onForestGreen.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isOffline = message.isOfflineFallback;
    final modelBadgeLabel = isOffline
        ? 'Offline Tip'
        : ((message.modelUsed != null && message.modelUsed!.trim().isNotEmpty)
              ? message.modelUsed!.trim()
              : 'OpenRouter AI');

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.gutterLg,
            LeafiaSpacing.gutterMd,
            LeafiaSpacing.gutterLg,
            LeafiaSpacing.gutterSm,
          ),
          decoration: BoxDecoration(
            color: context.leafia.surfaceCard,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(LeafiaRadii.lg),
              topRight: Radius.circular(LeafiaRadii.lg),
              bottomLeft: Radius.circular(LeafiaRadii.sm),
              bottomRight: Radius.circular(LeafiaRadii.lg),
            ),
            border: Border.all(color: context.leafia.outlineSubtle),
            boxShadow: context.leafia.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: context.leafia.sageTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.spa_rounded,
                      size: 14,
                      color: context.leafia.forestGreen,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  const Text('Dr. Flora', style: LeafiaTypography.labelSm),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeafiaSpacing.gutterSm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isOffline
                            ? context.leafia.terracottaTint
                            : context.leafia.sageTint,
                        borderRadius: LeafiaRadii.borderFull,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOffline
                                ? Icons.eco_outlined
                                : Icons.auto_awesome_rounded,
                            size: 11,
                            color: isOffline
                                ? context.leafia.onTerracottaTint
                                : context.leafia.onSageTint,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              modelBadgeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LeafiaTypography.labelSm.copyWith(
                                fontSize: 11,
                                color: isOffline
                                    ? context.leafia.onTerracottaTint
                                    : context.leafia.onSageTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              Text(message.content, style: LeafiaTypography.bodyMd),
              const SizedBox(height: 6),
              Text(
                formattedTime,
                style: LeafiaTypography.tabular(
                  LeafiaTypography.bodySm.copyWith(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  const _TypingIndicatorBubble({required this.disableAnimations});

  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        key: const ValueKey('botanist-loading-indicator'),
        padding: const EdgeInsets.symmetric(
          horizontal: LeafiaSpacing.gutterLg,
          vertical: LeafiaSpacing.gutterMd,
        ),
        decoration: BoxDecoration(
          color: context.leafia.surfaceCard,
          borderRadius: LeafiaRadii.borderLg,
          border: Border.all(color: context.leafia.outlineSubtle),
          boxShadow: context.leafia.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (disableAnimations)
              Icon(
                Icons.spa_rounded,
                size: 16,
                color: context.leafia.forestGreen,
              )
            else
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.leafia.forestGreen,
                ),
              ),
            const SizedBox(width: LeafiaSpacing.gutterSm),
            Text(
              'Dr. Flora is checking notes...',
              style: LeafiaTypography.bodySm.copyWith(
                color: context.leafia.onSurfaceSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotanistComposerBar extends StatelessWidget {
  const _BotanistComposerBar({
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.hasMessages,
    required this.selectedPlantNickname,
    required this.disableAnimations,
    required this.onSend,
    required this.onClearChat,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final bool hasMessages;
  final String? selectedPlantNickname;
  final bool disableAnimations;
  final VoidCallback onSend;
  final VoidCallback onClearChat;

  @override
  Widget build(BuildContext context) {
    final trimmedNick = selectedPlantNickname?.trim() ?? '';
    final hintText = trimmedNick.isNotEmpty
        ? 'Ask about $trimmedNick...'
        : 'Ask Dr. Flora about plant care...';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        border: Border(top: BorderSide(color: context.leafia.outlineSubtle)),
        boxShadow: context.leafia.pillShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterSm,
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterSm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (hasMessages) ...[
                Semantics(
                  button: true,
                  label: 'Reset chat',
                  child: Material(
                    color: context.leafia.surfaceSubtle,
                    shape: const CircleBorder(),
                    child: InkWell(
                      key: const ValueKey('botanist-clear-button'),
                      customBorder: const CircleBorder(),
                      onTap: onClearChat,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: context.leafia.outlineSubtle),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: context.leafia.onSurfaceSubtle,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
              ],
              Expanded(
                child: TextField(
                  key: const ValueKey('botanist-input-field'),
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: LeafiaTypography.bodyMd,
                  decoration: InputDecoration(
                    hintText: hintText,
                    filled: true,
                    fillColor: context.leafia.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterLg,
                      vertical: LeafiaSpacing.gutterMd,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: LeafiaRadii.borderXl,
                      borderSide: BorderSide(
                        color: context.leafia.outlineSubtle,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: LeafiaRadii.borderXl,
                      borderSide: BorderSide(
                        color: context.leafia.outlineSubtle,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: LeafiaRadii.borderXl,
                      borderSide: BorderSide(
                        color: context.leafia.forestGreen,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final canSend = !isSending && value.text.trim().isNotEmpty;
                  return Semantics(
                    button: true,
                    enabled: canSend,
                    label: isSending ? 'Sending question' : 'Send question',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('botanist-send-button'),
                        customBorder: const CircleBorder(),
                        onTap: canSend ? onSend : null,
                        child: AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : LeafiaMotion.tapPressDuration,
                          curve: LeafiaMotion.tapPressCurve,
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: (canSend || isSending)
                                ? context.leafia.forestGreen
                                : context.leafia.surfaceSubtle,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (canSend || isSending)
                                  ? context.leafia.forestGreen
                                  : context.leafia.outlineSubtle,
                            ),
                          ),
                          child: Center(
                            child: isSending
                                ? (disableAnimations
                                      ? Icon(
                                          Icons.more_horiz_rounded,
                                          size: 20,
                                          color: context.leafia.onForestGreen,
                                        )
                                      : SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: context.leafia.onForestGreen,
                                          ),
                                        ))
                                : Icon(
                                    Icons.send_rounded,
                                    size: 20,
                                    color: canSend
                                        ? context.leafia.onForestGreen
                                        : context.leafia.textMuted,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _formatRecentCareSummary({
  required List<CareLog> logs,
  required CareSchedule? primaryWaterSchedule,
  required DateTime now,
}) {
  if (logs.isNotEmpty) {
    final items = logs.take(4).map((log) {
      final daysAgo = DateTime(
        now.year,
        now.month,
        now.day,
      ).difference(
        DateTime(log.loggedAt.year, log.loggedAt.month, log.loggedAt.day),
      ).inDays;
      final whenLabel = switch (daysAgo) {
        <= 0 => 'today',
        1 => '1d ago',
        _ => '${daysAgo}d ago',
      };
      return '${log.taskType.displayName} (${log.action.displayName}, $whenLabel)';
    });
    return items.join(', ');
  }

  if (primaryWaterSchedule != null) {
    return 'Watering schedule every ${primaryWaterSchedule.intervalDays}d';
  }
  return null;
}

String _formatPotSize(double inches) {
  return inches == inches.roundToDouble()
      ? inches.round().toString()
      : inches.toStringAsFixed(1);
}

String _formatIntWithCommas(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(raw[i]);
  }
  return buffer.toString();
}

String _formatTime12h(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}
