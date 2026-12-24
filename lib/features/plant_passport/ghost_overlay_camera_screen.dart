import 'dart:io';

import 'package:camera/camera.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Ghost-Overlay camera capture screen for aligned growth-journal photos.
///
/// Uses a live [CameraController] preview when hardware is available, and falls
/// back gracefully to a viewfinder + Gallery picker + Placeholder capture on
/// desktop/test environments without a camera.
class GhostOverlayCameraScreen extends ConsumerStatefulWidget {
  const GhostOverlayCameraScreen({
    super.key,
    required this.plantId,
    this.camerasProvider,
    this.imagePicker,
  });

  final int plantId;

  /// Optional override for testing camera availability without platform channels.
  final Future<List<CameraDescription>> Function()? camerasProvider;
  final ImagePicker? imagePicker;

  @override
  ConsumerState<GhostOverlayCameraScreen> createState() =>
      _GhostOverlayCameraScreenState();
}

class _GhostOverlayCameraScreenState
    extends ConsumerState<GhostOverlayCameraScreen> {
  static const double _minOpacity = 0.0;
  static const double _maxOpacity = 0.70;
  static const double _defaultOpacity = 0.35;

  /// Minimal valid 1x1 PNG used for offline/desktop placeholder captures.
  static final Uint8List _placeholderPngBytes = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
    0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
    0x54, 0x08, 0xD7, 0x63, 0x68, 0xA8, 0x98, 0x00,
    0x00, 0x01, 0xD3, 0x00, 0xE5, 0xFA, 0x8F, 0x6E,
    0xA5, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
    0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  CameraController? _cameraController;
  bool _initializingCamera = true;
  bool _cameraUnavailable = false;
  bool _capturing = false;
  double _ghostOpacity = _defaultOpacity;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
    _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    final usesDefaultProvider = widget.camerasProvider == null;
    if (usesDefaultProvider &&
        (kIsWeb || (!Platform.isAndroid && !Platform.isIOS))) {
      if (mounted) {
        setState(() {
          _initializingCamera = false;
          _cameraUnavailable = true;
        });
      }
      return;
    }

    try {
      final cameras = await (widget.camerasProvider ?? availableCameras)();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() {
          _initializingCamera = false;
          _cameraUnavailable = true;
        });
        return;
      }

      final preferred = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        preferred,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _initializingCamera = false;
        _cameraUnavailable = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initializingCamera = false;
        _cameraUnavailable = true;
      });
    }
  }

  Future<void> _captureFromCamera() async {
    final controller = _cameraController;
    if (_capturing || controller == null || !controller.value.isInitialized) {
      return;
    }
    setState(() => _capturing = true);
    try {
      final shot = await controller.takePicture();
      final storage = ref.read(photoStorageServiceProvider);
      final savedPath = await storage.savePhoto(
        File(shot.path),
        prefix: 'growth_${widget.plantId}',
      );
      await _persistGrowthPhoto(savedPath);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Could not capture photo from camera'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final storage = ref.read(photoStorageServiceProvider);
      final savedPath = await storage.savePhoto(
        File(picked.path),
        prefix: 'growth_${widget.plantId}',
      );
      await _persistGrowthPhoto(savedPath);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Gallery picker unavailable on this device'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _capturePlaceholder() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final storage = ref.read(photoStorageServiceProvider);
      final now = ref.read(todayClockProvider)();
      String savedPath;
      try {
        savedPath = await storage.savePhotoBytes(
          _placeholderPngBytes,
          prefix: 'growth_${widget.plantId}',
        );
      } catch (_) {
        savedPath =
            'leafia_photos/placeholder_${widget.plantId}_${now.microsecondsSinceEpoch}.png';
      }
      await _persistGrowthPhoto(savedPath);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _persistGrowthPhoto(String storedPath) async {
    final now = ref.read(todayClockProvider)();
    final note = _noteController.text.trim();
    await ref.read(plantsDaoProvider).addGrowthPhoto(
      GrowthPhotosCompanion.insert(
        plantId: widget.plantId,
        filePath: storedPath,
        takenAt: Value(now),
        note: Value(note.isEmpty ? null : note),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Saved to Growth Journal')),
      );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/plants/${widget.plantId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final passportAsync = ref.watch(plantPassportStreamProvider(widget.plantId));
    final passport = passportAsync.asData?.value;
    final latestGrowthPhoto =
        passport != null && passport.growthPhotos.isNotEmpty
            ? passport.growthPhotos.last
            : null;
    final ghostPath =
        latestGrowthPhoto?.filePath ?? passport?.plant.coverPhotoPath;
    final plantName = passport?.plant.nickname ?? 'Growth Photo';
    final opacityPercent = (_ghostOpacity * 100).round();
    final hasLiveCamera =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Scaffold(
      backgroundColor: LeafiaColors.creamCanvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.gutterSm,
                LeafiaSpacing.gutterSm,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterSm,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/plants/${widget.plantId}');
                      }
                    },
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: LeafiaColors.forestGreen,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ghost-Overlay Camera',
                          style: LeafiaTypography.titleMd,
                        ),
                        Text(
                          plantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterMd,
                      vertical: LeafiaSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: LeafiaColors.sageTint,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                    child: Text(
                      '$opacityPercent%',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: LeafiaColors.onSageTint),
                    ),
                  ),
                ],
              ),
            ),

            // Viewfinder + Ghost overlay stack
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.pageMargin,
                ),
                child: ClipRRect(
                  borderRadius: LeafiaRadii.borderXl,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasLiveCamera)
                        CameraPreview(_cameraController!)
                      else
                        _CameraFallbackViewfinder(
                          isInitializing: _initializingCamera,
                          isUnavailable: _cameraUnavailable,
                        ),
                      // Ghost overlay of previous growth photo
                      if (_ghostOpacity > 0)
                        IgnorePointer(
                          child: Opacity(
                            opacity: _ghostOpacity,
                            child: PlantPhotoBox(
                              photoPath: ghostPath,
                              fallbackColor: LeafiaColors.sageTint,
                              fallbackIconColor: LeafiaColors.forestGreen,
                              fallbackIconSize: 72,
                              fallbackLabel: latestGrowthPhoto != null
                                  ? 'Align with ${formatShortMonthDay(latestGrowthPhoto.takenAt)}'
                                  : 'Framing guide',
                            ),
                          ),
                        ),
                      // Subtle alignment corners
                      const IgnorePointer(
                        child: CustomPaint(painter: _AlignmentGuidePainter()),
                      ),
                      Positioned(
                        left: LeafiaSpacing.gutterMd,
                        bottom: LeafiaSpacing.gutterMd,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterMd,
                            vertical: LeafiaSpacing.gutterXs,
                          ),
                          decoration: BoxDecoration(
                            color: LeafiaColors.onCreamCanvas
                                .withValues(alpha: 0.72),
                            borderRadius: LeafiaRadii.borderFull,
                          ),
                          child: Text(
                            latestGrowthPhoto != null
                                ? 'Ghost: ${formatShortMonthDay(latestGrowthPhoto.takenAt)}'
                                : 'First growth snapshot',
                            style: LeafiaTypography.tabular(
                              LeafiaTypography.labelSm,
                            ).copyWith(color: LeafiaColors.surfaceCard),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Controls panel
            Container(
              margin: const EdgeInsets.all(LeafiaSpacing.pageMargin),
              padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
              decoration: BoxDecoration(
                color: LeafiaColors.surfaceCard,
                borderRadius: LeafiaRadii.borderXl,
                boxShadow: LeafiaShadows.card,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.opacity_rounded,
                        size: 18,
                        color: LeafiaColors.forestGreen,
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterSm),
                      const Expanded(
                        child: Text(
                          'Ghost Overlay Opacity',
                          style: LeafiaTypography.labelLg,
                        ),
                      ),
                      Text(
                        '$opacityPercent%',
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelLg,
                        ).copyWith(color: LeafiaColors.forestGreen),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '0%',
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelSm,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          key: const Key('ghost-opacity-slider'),
                          value: _ghostOpacity,
                          min: _minOpacity,
                          max: _maxOpacity,
                          activeColor: LeafiaColors.forestGreen,
                          inactiveColor: LeafiaColors.outlineSubtle,
                          onChanged: (value) {
                            setState(() => _ghostOpacity = value);
                          },
                        ),
                      ),
                      Text(
                        '70%',
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelSm,
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Optional note (e.g., New unfurling leaf)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  if (hasLiveCamera) ...[
                    TactileButton(
                      label: _capturing ? 'Saving...' : 'Snap Growth Photo',
                      icon: Icons.camera_alt_rounded,
                      backgroundColor: LeafiaColors.forestGreen,
                      foregroundColor: LeafiaColors.onForestGreen,
                      lipColor: LeafiaColors.forestGreenLip,
                      expand: true,
                      onPressed: _capturing ? null : _captureFromCamera,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    TactileButton.subtle(
                      label: 'Pick from Gallery',
                      icon: Icons.photo_library_rounded,
                      expand: true,
                      onPressed: _capturing ? null : _pickFromGallery,
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton.subtle(
                            label: 'Pick from Gallery',
                            icon: Icons.photo_library_rounded,
                            expand: true,
                            onPressed: _capturing ? null : _pickFromGallery,
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterSm),
                        Expanded(
                          child: TactileButton(
                            label: _capturing
                                ? 'Saving...'
                                : 'Capture Placeholder',
                            icon: Icons.add_a_photo_rounded,
                            backgroundColor: LeafiaColors.forestGreen,
                            foregroundColor: LeafiaColors.onForestGreen,
                            lipColor: LeafiaColors.forestGreenLip,
                            expand: true,
                            onPressed: _capturing ? null : _capturePlaceholder,
                          ),
                        ),
                      ],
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

class _CameraFallbackViewfinder extends StatelessWidget {
  const _CameraFallbackViewfinder({
    required this.isInitializing,
    required this.isUnavailable,
  });

  final bool isInitializing;
  final bool isUnavailable;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: LeafiaColors.onCreamCanvas,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(LeafiaSpacing.section),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          if (isInitializing)
            const CircularProgressIndicator(color: LeafiaColors.sageTint)
          else ...[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: LeafiaColors.surfaceCard.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.videocam_off_rounded,
                color: LeafiaColors.sageTint,
                size: 28,
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Text(
              isUnavailable
                  ? 'Camera preview unavailable'
                  : 'Preparing camera...',
              style: LeafiaTypography.titleMd.copyWith(
                color: LeafiaColors.surfaceCard,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: LeafiaSpacing.gutterXs),
            Text(
              'Pick a photo from your gallery or capture a placeholder snapshot below.',
              style: LeafiaTypography.bodySm.copyWith(
                color: LeafiaColors.sageTint,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
      ),
    );
  }
}

class _AlignmentGuidePainter extends CustomPainter {
  const _AlignmentGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LeafiaColors.surfaceCard.withValues(alpha: 0.55)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const inset = 20.0;
    const arm = 22.0;

    // Top-left
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + arm, inset),
      paint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset, inset + arm),
      paint,
    );

    // Top-right
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset - arm, inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset, inset + arm),
      paint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset + arm, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset, size.height - inset - arm),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset - arm, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset, size.height - inset - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
