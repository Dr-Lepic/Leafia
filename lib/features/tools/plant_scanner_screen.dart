import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_identification_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:leafia/features/explore/widgets/save_wishlist_sheet.dart';
import 'package:leafia/features/explore/widgets/toxicity_breakdown_card.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

enum _ScannerMode { photoScan, offlineMatcher }

/// FloraLens-inspired Smart Plant Identification screen (`/tools/identify`).
///
/// Combines optional OpenRouter BYOK Vision (`openrouter/free` or custom
/// `:free` vision slugs) with a 100% offline guided visual matcher over Leafia's
/// 90+ Houseplant Encyclopedia.
class PlantScannerScreen extends ConsumerStatefulWidget {
  const PlantScannerScreen({super.key});

  @override
  ConsumerState<PlantScannerScreen> createState() => _PlantScannerScreenState();
}

class _PlantScannerScreenState extends ConsumerState<PlantScannerScreen> {
  final _hintController = TextEditingController();
  final _offlineSearchController = TextEditingController();

  _ScannerMode _mode = _ScannerMode.photoScan;
  Uint8List? _capturedBytes;
  String? _savedRelativePhotoPath;
  bool _isScanning = false;

  PlantIdentificationResult? _aiResult;
  OfflineVisualAttributes _offlineAttributes = const OfflineVisualAttributes();

  @override
  void dispose() {
    _hintController.dispose();
    _offlineSearchController.dispose();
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

  Future<void> _pickAndScan(ImageSource source) async {
    if (_isScanning) return;
    HapticFeedback.selectionClick();

    final picker = ref.read(scannerPhotoPickerProvider);
    final picked = await picker(source);
    if (!mounted || picked == null) return;

    setState(() {
      _mode = _ScannerMode.photoScan;
      _capturedBytes = picked.bytes;
      _savedRelativePhotoPath = null;
      _aiResult = null;
    });

    await _runPhotoIdentification();
  }

  Future<void> _runPhotoIdentification() async {
    final bytes = _capturedBytes;
    if (bytes == null || bytes.isEmpty || _isScanning) return;

    setState(() => _isScanning = true);
    try {
      final service = ref.read(plantIdentificationServiceProvider);
      final result = await service.identifyFromPhoto(
        imageBytes: bytes,
        userHint: _hintController.text.trim(),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _aiResult = result;
      });
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<String?> _ensureSavedPhotoPath() async {
    if (_savedRelativePhotoPath != null) return _savedRelativePhotoPath;
    final bytes = _capturedBytes;
    if (bytes == null || bytes.isEmpty) return null;
    final storage = ref.read(photoStorageServiceProvider);
    final relative = await storage.savePhotoBytes(bytes, prefix: 'scan');
    _savedRelativePhotoPath = relative;
    return relative;
  }

  Future<void> _addCandidateToMyPlants(
    PlantIdentificationCandidate candidate,
  ) async {
    HapticFeedback.lightImpact();
    final coverPath = await _ensureSavedPhotoPath();
    if (!mounted) return;

    final addedId = await showAddEditPlantSheet(
      context,
      initialEncyclopediaEntry: candidate.encyclopediaMatch,
      initialNickname: candidate.commonName,
      initialSpeciesName: candidate.speciesName,
      initialCoverPhotoPath: coverPath,
      initialNotes: candidate.careSummary,
    );
    if (!mounted || addedId == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added ${candidate.commonName} to My Plants'),
          action: SnackBarAction(
            label: 'View',
            textColor: context.leafia.sageTint,
            onPressed: () => context.push('/plants/$addedId'),
          ),
        ),
      );
  }

  Future<void> _saveCandidateToWishlist(
    PlantIdentificationCandidate candidate,
  ) async {
    HapticFeedback.selectionClick();
    final savedId = await showSaveWishlistSheet(
      context,
      encyclopediaEntry: candidate.encyclopediaMatch,
      initialCommonName: candidate.commonName,
      initialSpeciesName: candidate.speciesName,
    );
    if (!mounted || savedId == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved ${candidate.commonName} to Wishlist'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final config =
        ref.watch(openRouterConfigProvider).asData?.value ??
        const OpenRouterConfig();
    final offlineCandidates = PlantIdentificationService.identifyOffline(
      _offlineAttributes,
      limit: 12,
    );

    final displayedCandidates = _mode == _ScannerMode.photoScan
        ? (_aiResult?.candidates ?? const <PlantIdentificationCandidate>[])
        : offlineCandidates;

    return Scaffold(
      backgroundColor: context.leafia.canvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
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
                    Semantics(
                      button: true,
                      label: 'Back',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('scanner-back-button'),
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
                      child: Text(
                        'Identify Plant',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd,
                      ),
                    ),
                    _AiStatusPill(
                      hasApiKey: config.hasApiKey,
                      onTap: () => context.push('/settings'),
                    ),
                  ],
                ),
              ),
            ),

            // Mode Segmented Control
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: _ScannerModeSwitch(
                  mode: _mode,
                  onChanged: (next) {
                    HapticFeedback.selectionClick();
                    setState(() => _mode = next);
                  },
                ),
              ),
            ),

            // Body Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              sliver: SliverList.list(
                children: [
                  if (_mode == _ScannerMode.photoScan) ...[
                    if (!config.hasApiKey) ...[
                      _NoKeyInfoBanner(
                        onOpenSettings: () => context.push('/settings'),
                        onUseOffline: () {
                          HapticFeedback.selectionClick();
                          setState(() => _mode = _ScannerMode.offlineMatcher);
                        },
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                    ],
                    _PhotoStageCard(
                      capturedBytes: _capturedBytes,
                      isScanning: _isScanning,
                      hintController: _hintController,
                      onCaptureCamera: () => _pickAndScan(ImageSource.camera),
                      onPickGallery: () => _pickAndScan(ImageSource.gallery),
                      onRescan: _capturedBytes != null && !_isScanning
                          ? _runPhotoIdentification
                          : null,
                    ),
                    if (_aiResult != null) ...[
                      const SizedBox(height: LeafiaSpacing.gutterLg),
                      _ResultSourceHeader(
                        result: _aiResult!,
                        onSwitchToOffline: () {
                          setState(() => _mode = _ScannerMode.offlineMatcher);
                        },
                      ),
                    ],
                  ] else ...[
                    _OfflineMatcherCard(
                      attributes: _offlineAttributes,
                      searchController: _offlineSearchController,
                      resultCount: offlineCandidates.length,
                      onChanged: (next) =>
                          setState(() => _offlineAttributes = next),
                      onClear: () {
                        _offlineSearchController.clear();
                        setState(
                          () => _offlineAttributes =
                              const OfflineVisualAttributes(),
                        );
                      },
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Text(
                      'Offline Matches (${offlineCandidates.length})',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.headlineMd,
                      ),
                    ),
                  ],

                  if (displayedCandidates.isNotEmpty) ...[
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    for (var i = 0; i < displayedCandidates.length; i++) ...[
                      _IdentificationCandidateCard(
                        key: ValueKey('id-candidate-card-$i'),
                        index: i,
                        candidate: displayedCandidates[i],
                        onAddToMyPlants: () =>
                            _addCandidateToMyPlants(displayedCandidates[i]),
                        onSaveToWishlist: () =>
                            _saveCandidateToWishlist(displayedCandidates[i]),
                        onOpenEncyclopedia:
                            displayedCandidates[i].encyclopediaMatch != null
                            ? () => context.push(
                                '/explore/${displayedCandidates[i].encyclopediaMatch!.speciesKey}',
                              )
                            : null,
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                    ],
                  ] else if (_mode == _ScannerMode.offlineMatcher) ...[
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Container(
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: const Text(
                        'No houseplants matched every selected attribute. Try removing one filter or searching by a leaf keyword.',
                        textAlign: TextAlign.center,
                        style: LeafiaTypography.bodyMd,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiStatusPill extends StatelessWidget {
  const _AiStatusPill({required this.hasApiKey, required this.onTap});

  final bool hasApiKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hasApiKey
          ? 'OpenRouter AI ready, open settings'
          : 'Configure OpenRouter API key in settings',
      child: Material(
        color: hasApiKey ? context.leafia.sageTint : context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
        child: InkWell(
          key: const ValueKey('scanner-ai-settings-pill'),
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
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
                      : Icons.vpn_key_outlined,
                  size: 15,
                  color: hasApiKey
                      ? context.leafia.forestGreen
                      : context.leafia.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  hasApiKey ? 'AI Ready' : 'Set Key',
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
    );
  }
}

class _ScannerModeSwitch extends StatelessWidget {
  const _ScannerModeSwitch({required this.mode, required this.onChanged});

  final _ScannerMode mode;
  final ValueChanged<_ScannerMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.pillShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeSegment(
              key: const ValueKey('scanner-mode-photo'),
              label: 'Photo Scan',
              icon: Icons.camera_alt_outlined,
              selected: mode == _ScannerMode.photoScan,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(_ScannerMode.photoScan),
            ),
          ),
          Expanded(
            child: _ModeSegment(
              key: const ValueKey('scanner-mode-offline'),
              label: 'Offline Matcher',
              icon: Icons.tune_rounded,
              selected: mode == _ScannerMode.offlineMatcher,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(_ScannerMode.offlineMatcher),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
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
      child: InkWell(
        borderRadius: LeafiaRadii.borderFull,
        onTap: onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : LeafiaMotion.tapPressDuration,
          curve: LeafiaMotion.tapPressCurve,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.gutterMd,
            vertical: LeafiaSpacing.gutterSm,
          ),
          decoration: BoxDecoration(
            color: selected ? context.leafia.forestGreen : Colors.transparent,
            borderRadius: LeafiaRadii.borderFull,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? context.leafia.onForestGreen
                    : context.leafia.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: selected
                        ? context.leafia.onForestGreen
                        : context.leafia.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoKeyInfoBanner extends StatelessWidget {
  const _NoKeyInfoBanner({
    required this.onOpenSettings,
    required this.onUseOffline,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onUseOffline;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('scanner-no-key-banner'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: context.leafia.sageTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: context.leafia.sageBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: context.leafia.forestGreen,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  'Optional OpenRouter API key not configured',
                  style: LeafiaTypography.labelLg.copyWith(
                    color: context.leafia.onSageTint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Add your free OpenRouter key in Settings for AI photo scanning, or identify any plant 100% offline using leaf attributes.',
            style: LeafiaTypography.bodySm.copyWith(
              color: context.leafia.onSageTint,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              TactileButton(
                label: 'Open Settings',
                compact: true,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                onPressed: onOpenSettings,
              ),
              TactileButton.subtle(
                label: 'Use Offline Matcher',
                compact: true,
                onPressed: onUseOffline,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoStageCard extends StatelessWidget {
  const _PhotoStageCard({
    required this.capturedBytes,
    required this.isScanning,
    required this.hintController,
    required this.onCaptureCamera,
    required this.onPickGallery,
    required this.onRescan,
  });

  final Uint8List? capturedBytes;
  final bool isScanning;
  final TextEditingController hintController;
  final VoidCallback onCaptureCamera;
  final VoidCallback onPickGallery;
  final VoidCallback? onRescan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: LeafiaRadii.borderLg,
            child: SizedBox(
              height: 220,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (capturedBytes != null)
                    Image.memory(
                      capturedBytes!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _PhotoPlaceholder(
                        label: 'Photo captured • Ready for botanical scan',
                      ),
                    )
                  else
                    const _PhotoPlaceholder(
                      label:
                          'Snap a crisp photo of a leaf or full potted plant',
                    ),
                  if (isScanning) const _BotanicalScanOverlay(),
                ],
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextField(
            key: const ValueKey('scanner-hint-field'),
            controller: hintController,
            decoration: InputDecoration(
              hintText: 'Optional note (e.g. velvety leaves, trailing stems)',
              prefixIcon: Icon(
                Icons.notes_rounded,
                size: 18,
                color: context.leafia.textMuted,
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: const ValueKey('scanner-take-photo-button'),
                  label: 'Take Photo',
                  icon: Icons.camera_alt_rounded,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: isScanning ? null : onCaptureCamera,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: TactileButton(
                  key: const ValueKey('scanner-gallery-button'),
                  label: 'Gallery',
                  icon: Icons.photo_library_outlined,
                  backgroundColor: context.leafia.waterBlueDeep,
                  foregroundColor: context.leafia.onWaterBlueDeep,
                  lipColor: context.leafia.waterBlueLip,
                  expand: true,
                  onPressed: isScanning ? null : onPickGallery,
                ),
              ),
            ],
          ),
          if (onRescan != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            TactileButton.subtle(
              key: const ValueKey('scanner-rescan-button'),
              label: 'Re-identify Photo',
              icon: Icons.refresh_rounded,
              compact: true,
              expand: true,
              onPressed: onRescan,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.leafia.sageTint,
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: context.leafia.surfaceCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.leafia.sageBorder),
                ),
                child: Icon(
                  Icons.center_focus_weak_rounded,
                  size: 30,
                  color: context.leafia.forestGreen,
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Text(
                label,
                textAlign: TextAlign.center,
                style: LeafiaTypography.bodyMd.copyWith(
                  color: context.leafia.onSageTint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotanicalScanOverlay extends StatefulWidget {
  const _BotanicalScanOverlay();

  @override
  State<_BotanicalScanOverlay> createState() => _BotanicalScanOverlayState();
}

class _BotanicalScanOverlayState extends State<_BotanicalScanOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.leafia.onCanvas.withValues(alpha: 0.45),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _ScanLinePainter(
                  progress: _controller.value,
                  lineColor: context.leafia.sageTint,
                  glowColor: context.leafia.forestGreen,
                ),
              ),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterLg,
                    vertical: LeafiaSpacing.gutterSm,
                  ),
                  decoration: BoxDecoration(
                    color: context.leafia.surfaceCard,
                    borderRadius: LeafiaRadii.borderFull,
                    boxShadow: context.leafia.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.leafia.forestGreen,
                        ),
                      ),
                      SizedBox(width: LeafiaSpacing.gutterSm),
                      Text(
                        'Identifying foliage…',
                        style: LeafiaTypography.labelLg,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScanLinePainter extends CustomPainter {
  const _ScanLinePainter({
    required this.progress,
    required this.lineColor,
    required this.glowColor,
  });

  final double progress;
  final Color lineColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = 16 + (size.height - 32) * progress;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5;
    canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), linePaint);

    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.25)
      ..strokeWidth = 10;
    canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), glowPaint);
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.glowColor != glowColor;
  }
}

class _ResultSourceHeader extends StatelessWidget {
  const _ResultSourceHeader({
    required this.result,
    required this.onSwitchToOffline,
  });

  final PlantIdentificationResult result;
  final VoidCallback onSwitchToOffline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (result.fallbackReason != null) ...[
          Container(
            key: const ValueKey('scanner-fallback-banner'),
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: context.leafia.terracottaTint,
              borderRadius: LeafiaRadii.borderLg,
              border: Border.all(color: context.leafia.terracottaClay),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 18,
                      color: context.leafia.terracottaDeep,
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        result.fallbackReason!,
                        style: LeafiaTypography.bodySm.copyWith(
                          color: context.leafia.onTerracottaTint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                TactileButton.subtle(
                  label: 'Refine with Offline Visual Filters',
                  compact: true,
                  onPressed: onSwitchToOffline,
                ),
              ],
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                result.isFromAi
                    ? 'Top Identification Matches'
                    : 'Offline Encyclopedia Suggestions',
                style: LeafiaTypography.headlineMd,
              ),
            ),
            if (result.modelUsed != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  result.modelUsed!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    fontSize: 11,
                    color: context.leafia.onSageTint,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OfflineMatcherCard extends StatelessWidget {
  const _OfflineMatcherCard({
    required this.attributes,
    required this.searchController,
    required this.resultCount,
    required this.onChanged,
    required this.onClear,
  });

  final OfflineVisualAttributes attributes;
  final TextEditingController searchController;
  final int resultCount;
  final ValueChanged<OfflineVisualAttributes> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('scanner-offline-matcher-card'),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Guided Visual Matcher',
                      style: LeafiaTypography.titleMd,
                    ),
                    Text(
                      '100% offline • Matches against 90+ indoor species',
                      style: LeafiaTypography.bodySm,
                    ),
                  ],
                ),
              ),
              if (!attributes.isEmpty)
                TextButton(
                  key: const ValueKey('offline-matcher-clear-button'),
                  onPressed: onClear,
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextField(
            key: const ValueKey('offline-matcher-search-field'),
            controller: searchController,
            onChanged: (value) => onChanged(attributes.copyWith(query: value)),
            decoration: InputDecoration(
              hintText: 'Search by leaf trait or name (e.g. monstera, velvety)',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: context.leafia.forestGreen,
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          const Text('Leaf Shape', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Wrap(
            spacing: LeafiaSpacing.gutterXs,
            runSpacing: LeafiaSpacing.gutterXs,
            children: LeafShapeFilter.values.map((shape) {
              final selected = attributes.leafShape == shape;
              return ChoiceChip(
                key: ValueKey('leaf-shape-${shape.name}'),
                label: Text(shape.label),
                selected: selected,
                selectedColor: context.leafia.sageTint,
                backgroundColor: context.leafia.surfaceSubtle,
                side: BorderSide(
                  color: selected
                      ? context.leafia.forestGreen
                      : context.leafia.outlineSubtle,
                ),
                labelStyle: LeafiaTypography.labelSm.copyWith(
                  color: selected
                      ? context.leafia.onSageTint
                      : context.leafia.onSurfaceSubtle,
                ),
                showCheckmark: false,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onChanged(
                    selected
                        ? attributes.copyWith(clearLeafShape: true)
                        : attributes.copyWith(leafShape: shape),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          const Text('Foliage Pattern', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Wrap(
            spacing: LeafiaSpacing.gutterXs,
            runSpacing: LeafiaSpacing.gutterXs,
            children: VariegationFilter.values.map((pattern) {
              final selected = attributes.variegation == pattern;
              return ChoiceChip(
                key: ValueKey('variegation-${pattern.name}'),
                label: Text(pattern.label),
                selected: selected,
                selectedColor: context.leafia.sageTint,
                backgroundColor: context.leafia.surfaceSubtle,
                side: BorderSide(
                  color: selected
                      ? context.leafia.forestGreen
                      : context.leafia.outlineSubtle,
                ),
                labelStyle: LeafiaTypography.labelSm.copyWith(
                  color: selected
                      ? context.leafia.onSageTint
                      : context.leafia.onSurfaceSubtle,
                ),
                showCheckmark: false,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onChanged(
                    selected
                        ? attributes.copyWith(clearVariegation: true)
                        : attributes.copyWith(variegation: pattern),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          const Text('Growth Habit', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Wrap(
            spacing: LeafiaSpacing.gutterXs,
            runSpacing: LeafiaSpacing.gutterXs,
            children: GrowthHabitFilter.values.map((habit) {
              final selected = attributes.growthHabit == habit;
              return ChoiceChip(
                key: ValueKey('growth-habit-${habit.name}'),
                label: Text(habit.label),
                selected: selected,
                selectedColor: context.leafia.sageTint,
                backgroundColor: context.leafia.surfaceSubtle,
                side: BorderSide(
                  color: selected
                      ? context.leafia.forestGreen
                      : context.leafia.outlineSubtle,
                ),
                labelStyle: LeafiaTypography.labelSm.copyWith(
                  color: selected
                      ? context.leafia.onSageTint
                      : context.leafia.onSurfaceSubtle,
                ),
                showCheckmark: false,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onChanged(
                    selected
                        ? attributes.copyWith(clearGrowthHabit: true)
                        : attributes.copyWith(growthHabit: habit),
                  );
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _IdentificationCandidateCard extends StatelessWidget {
  const _IdentificationCandidateCard({
    super.key,
    required this.index,
    required this.candidate,
    required this.onAddToMyPlants,
    required this.onSaveToWishlist,
    required this.onOpenEncyclopedia,
  });

  final int index;
  final PlantIdentificationCandidate candidate;
  final VoidCallback onAddToMyPlants;
  final VoidCallback onSaveToWishlist;
  final VoidCallback? onOpenEncyclopedia;

  @override
  Widget build(BuildContext context) {
    final tox = candidate.toxicity;
    final toxStyle = toxicityStyle(tox.worstLevel, context.leafia);
    final isWarning = !tox.isPetSafe || tox.worstLevel != ToxicityLevel.safe;

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(
          color: index == 0
              ? context.leafia.forestGreen.withValues(alpha: 0.4)
              : context.leafia.outlineSubtle,
        ),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: index == 0
                      ? context.leafia.forestGreen
                      : context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  '#${index + 1}',
                  style: LeafiaTypography.tabular(LeafiaTypography.labelSm)
                      .copyWith(
                        color: index == 0
                            ? context.leafia.onForestGreen
                            : context.leafia.onSurfaceSubtle,
                      ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(candidate.commonName, style: LeafiaTypography.titleMd),
                    Text(
                      candidate.speciesName,
                      style: LeafiaTypography.bodySm.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      '${candidate.family} • ${candidate.origin}',
                      style: LeafiaTypography.bodySm,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  '${candidate.confidencePercent}%',
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.labelSm,
                  ).copyWith(color: context.leafia.onSageTint),
                ),
              ),
            ],
          ),

          if (candidate.reasoning != null &&
              candidate.reasoning!.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Text(
              candidate.reasoning!,
              style: LeafiaTypography.bodySm.copyWith(
                color: context.leafia.onSurfaceSubtle,
              ),
            ),
          ],

          const SizedBox(height: LeafiaSpacing.gutterMd),

          // Care spec pills
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              _SpecChip(
                icon: Icons.wb_sunny_outlined,
                label: candidate.lightLevel.displayName,
              ),
              _SpecChip(
                icon: Icons.water_drop_outlined,
                label: 'Water ~${candidate.wateringDays}d',
                tabular: true,
              ),
              _SpecChip(
                icon: Icons.grass_outlined,
                label: candidate.recommendedSoilMix,
              ),
            ],
          ),

          const SizedBox(height: LeafiaSpacing.gutterMd),

          // Toxicity Warning / Safety Banner (tappable for full Cats/Dogs/Humans breakdown)
          Semantics(
            button: true,
            label: 'Inspect Cats, Dogs, and Humans toxicity breakdown',
            child: Material(
              color: toxStyle.bg,
              borderRadius: LeafiaRadii.borderMd,
              child: InkWell(
                key: ValueKey('id-toxicity-banner-$index'),
                borderRadius: LeafiaRadii.borderMd,
                onTap: () => showToxicityBreakdownSheet(
                  context,
                  plantTitle: candidate.commonName,
                  speciesSubtitle: candidate.speciesName,
                  profile: tox,
                  isEncyclopediaMatch: candidate.encyclopediaMatch != null,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterMd,
                    vertical: LeafiaSpacing.gutterSm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: LeafiaRadii.borderMd,
                    border: Border.all(
                      color: toxStyle.border.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(toxStyle.icon, size: 18, color: toxStyle.fg),
                      const SizedBox(width: LeafiaSpacing.gutterSm),
                      Expanded(
                        child: Text(
                          isWarning
                              ? 'Toxicity Warning: Cats ${tox.cats.displayName} • Dogs ${tox.dogs.displayName} • Humans ${tox.humans.displayName}'
                              : 'Pet & Home Safe: Cats, Dogs & Humans Safe',
                          style: LeafiaTypography.labelSm.copyWith(
                            color: toxStyle.fg,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: toxStyle.fg,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: LeafiaSpacing.gutterMd),

          // Primary 1-tap actions: Add to My Plants + Save to Wishlist
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: ValueKey('id-add-plant-$index'),
                  label: 'Add to My Plants',
                  icon: Icons.add_rounded,
                  compact: true,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: onAddToMyPlants,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: TactileButton.subtle(
                  key: ValueKey('id-save-wishlist-$index'),
                  label: 'Save to Wishlist',
                  icon: Icons.favorite_border_rounded,
                  compact: true,
                  expand: true,
                  onPressed: onSaveToWishlist,
                ),
              ),
            ],
          ),

          if (onOpenEncyclopedia != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterXs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: ValueKey('id-open-encyclopedia-$index'),
                onPressed: onOpenEncyclopedia,
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: const Text('Open Full Encyclopedia Profile'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  const _SpecChip({
    required this.icon,
    required this.label,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: context.leafia.forestGreen),
          const SizedBox(width: 4),
          Text(
            label,
            style: tabular
                ? LeafiaTypography.tabular(LeafiaTypography.labelSm)
                : LeafiaTypography.labelSm,
          ),
        ],
      ),
    );
  }
}
