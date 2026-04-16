// ─────────────────────────────────────────────────────────────────────────────
// CameraScreen
// Frame: "Camera" — independent screen frame
// Layers: CameraView / ResultView / ManualView
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../data/mock_data.dart';
import '../data/models.dart';
import '../data/food_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';

enum _CameraMode { camera, result, manual }

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  _CameraMode _mode = _CameraMode.camera;
  XFile? _imageFile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: switch (_mode) {
        _CameraMode.camera => _CameraView(
          onShutter: (file) => setState(() {
            _imageFile = file;
            _mode = _CameraMode.result;
          }),
          onSwitchManual: () => setState(() => _mode = _CameraMode.manual),
        ),
        _CameraMode.result => _ResultView(
          imageFile: _imageFile,
          onBack: () => setState(() {
            _mode = _CameraMode.camera;
            _imageFile = null;
          }),
        ),
        _CameraMode.manual => _ManualView(
          onSwitchCamera: () => setState(() => _mode = _CameraMode.camera),
        ),
      },
    );
  }
}

// ── Isolate Processing Function ─────────────────────────────────────────────
Future<XFile> _processImageIsolate(String imagePath) async {
  final bytes = await File(imagePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return XFile(imagePath);

  // 1:1 Crop from center
  final size = decoded.width < decoded.height ? decoded.width : decoded.height;
  final x = (decoded.width - size) ~/ 2;
  final y = (decoded.height - size) ~/ 2;
  final cropped = img.copyCrop(decoded, x: x, y: y, width: size, height: size);

  // Resize to 160x160
  final resized = img.copyResize(cropped, width: 160, height: 160);

  final outBytes = img.encodeJpg(resized, quality: 85);
  final tempDir = Directory.systemTemp;
  final outPath = '${tempDir.path}/ai_crop_${DateTime.now().millisecondsSinceEpoch}.jpg';
  
  await File(outPath).writeAsBytes(outBytes);
  return XFile(outPath);
}

// ─────────────────────────────────────────────────────────────────────────────
// CameraView
// ─────────────────────────────────────────────────────────────────────────────
class _CameraView extends StatefulWidget {
  final ValueChanged<XFile> onShutter;
  final VoidCallback onSwitchManual;

  const _CameraView({required this.onShutter, required this.onSwitchManual});

  @override
  State<_CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<_CameraView> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_controller!.value.isTakingPicture || _isProcessing) return;

    try {
      setState(() => _isProcessing = true);
      final XFile file = await _controller!.takePicture();
      final processedFile = await compute(_processImageIsolate, file.path);
      widget.onShutter(processedFile);
    } catch (e) {
      debugPrint('Take picture error: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickGalleryImage() async {
    if (_isProcessing) return;
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _isProcessing = true);
        final processedFile = await compute(_processImageIsolate, image.path);
        widget.onShutter(processedFile);
      }
    } catch (e) {
      debugPrint('Gallery picker error: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Camera Preview
        if (_isCameraInitialized && _controller != null)
          Positioned.fill(
            child: CameraPreview(_controller!),
          )
        else
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2A2A2A), Color(0xFF1A1A1A), Color(0xFF2C2C2C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        
        // Processing Overlay
        if (_isProcessing)
          Positioned.fill(
            child: Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ),
        
        // Grid overlay
        Opacity(
          opacity: 0.08,
          child: Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/grid.png'),
                repeat: ImageRepeat.repeat,
              ),
            ),
          ),
        ),

        // TopBar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset('assets/logo/logo.png', width: 28, height: 28),
                      const SizedBox(width: 8),
                      const Text(
                        '오칼몇',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.sizeH2,
                          fontWeight: AppTypography.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/');
                      }
                    },
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // CropFrame
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 330,
                height: 330,
                child: Stack(
                  children: [
                    // Corner brackets
                    ...[
                      Alignment.topLeft,
                      Alignment.topRight,
                      Alignment.bottomLeft,
                      Alignment.bottomRight,
                    ].map(
                      (a) => Align(
                        alignment: a,
                        child: CustomPaint(
                          size: const Size(28, 28),
                          painter: _CornerPainter(alignment: a),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: AppRadius.bFull,
                ),
                child: const Text(
                  '음식을 네모 안에 맞춰주세요',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.sizeBase,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Controls
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: AppColors.dark,
              border: Border(top: BorderSide(color: Color(0x1AFFFFFF))),
            ),
              child: Column(
                children: [
                  // Tab segment
                  _TabSegment(active: '촬영', onSwitch: widget.onSwitchManual),
                  const SizedBox(height: AppSpacing.xxl),
                  // Shutter row
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Gallery Left
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: _pickGalleryImage,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: AppRadius.bLg,
                            ),
                            child: const Icon(
                              Icons.image_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      // Shutter Center
                      Align(
                        alignment: Alignment.center,
                        child: GestureDetector(
                          onTap: _takePicture,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x4DFFFFFF),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                                BoxShadow(
                                  color: Color(0x66000000),
                                  blurRadius: 24,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ResultView
// ─────────────────────────────────────────────────────────────────────────────
class _ResultView extends StatefulWidget {
  final VoidCallback onBack;
  final XFile? imageFile;
  const _ResultView({required this.onBack, this.imageFile});

  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  int? _selectedId;
  int _servingIdx = 1;
  List<AiResult> _results = [];
  bool _isLoading = false;
  String? _errorMessage;

  AiResult? get _selected =>
      _results.where((r) => r.id == _selectedId).firstOrNull;
  double get _mult => MockData.servingOptions[_servingIdx];

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    if (widget.imageFile == null) return;
    setState(() => _isLoading = true);
    
    final response = await FoodService.analyzeFoodImage(File(widget.imageFile!.path));
    
    if (mounted) {
      if (response['success'] == true) {
        setState(() {
          _results = List<AiResult>.from(response['data']);
          // '직접 입력' 항목 수동 추가 (ID: 0으로 설정)
          _results.add(const AiResult(
            id: 0,
            foodName: '직접 입력',
            isTopResult: false,
          ));
          if (_results.isNotEmpty) {
            _selectedId = _results.firstWhere((r) => r.isTopResult, orElse: () => _results.first).id;
          }
          _isLoading = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = response['message'] as String? ?? '알 수 없는 오류가 발생했어요.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      body: ListView(
        children: [
          // HeroImage
          Stack(
            children: [
              Container(
                height: 280,
                decoration: BoxDecoration(
                  gradient: widget.imageFile == null ? const LinearGradient(
                    colors: [Color(0xFF3A3A3A), Color(0xFF1A1A1A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ) : null,
                  image: widget.imageFile != null
                      ? DecorationImage(
                          image: FileImage(File(widget.imageFile!.path)),
                          fit: BoxFit.cover,
                        )
                      : null,
                  borderRadius: const BorderRadius.vertical(bottom: AppRadius.xxl),
                ),
                child: widget.imageFile == null
                    ? const Center(
                        child: Text('🍳', style: TextStyle(fontSize: 64)),
                      )
                    : null,
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + AppSpacing.lg,
                right: AppSpacing.xl,
                child: GestureDetector(
                  onTap: widget.onBack,
                  child: const Icon(Icons.close, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: _isLoading
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 40),
                    const CircularProgressIndicator(color: AppColors.primary),
                    const SizedBox(height: 20),
                    const Text(
                      'AI 분석 중이에요...',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.sizeMd,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '스스로 AI 서버와 통신하고 있어요.',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.sizeBase,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                )
              : _errorMessage != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 40),
                        const Text('⚠️', style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: AppTypography.sizeMd,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _errorMessage = null;
                              _isLoading = true;
                            });
                            _analyzeImage();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.bFull,
                            ),
                            child: const Text(
                              '다시 시도',
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.sizeMd,
                                fontWeight: AppTypography.semibold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    )
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI가 인식한 음식이에요',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.sizeTitle,
                    fontWeight: AppTypography.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '정확한 항목을 선택해주세요',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.sizeMd,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // AI result list
                ..._results.map((r) {
                  final isSelected = _selectedId == r.id;
                  final isDirect = r.id == 0;
                  return Column(
                    children: [
                      GestureDetector(
                        onTap: () => setState(
                          () => _selectedId = isSelected ? null : r.id,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryLight
                                : AppColors.surface,
                            borderRadius: AppRadius.bXl,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          isDirect
                                              ? '✏️ ${r.foodName}'
                                              : r.foodName,
                                          style: const TextStyle(
                                            fontFamily:
                                                AppTypography.fontFamily,
                                            fontSize: AppTypography.sizeSub,
                                            fontWeight: AppTypography.semibold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (r.confidencePct != null) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: r.isTopResult
                                                  ? AppColors.primaryLight
                                                  : AppColors.surfaceChip,
                                              borderRadius: AppRadius.bFull,
                                            ),
                                            child: Text(
                                              '${r.confidencePct}%',
                                              style: TextStyle(
                                                fontFamily:
                                                    AppTypography.fontFamily,
                                                fontSize: AppTypography.sizeXs,
                                                fontWeight:
                                                    AppTypography.semibold,
                                                color: r.isTopResult
                                                    ? AppColors.primary
                                                    : AppColors.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (!isDirect && (r.servingUnit != null || r.serving != null))
                                      Text(
                                        r.servingDisplay,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: AppTypography.sizeBase,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    if (isDirect)
                                      const Text(
                                        '음식명을 직접 입력하세요',
                                        style: TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: AppTypography.sizeBase,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Expanded serving picker
                      if (isSelected && !isDirect)
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '섭취량 선택',
                                style: TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: AppTypography.sizeMd,
                                  fontWeight: AppTypography.semibold,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: MockData.servingOptions
                                    .asMap()
                                    .entries
                                    .map((e) {
                                      final active = _servingIdx == e.key;
                                      return Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: GestureDetector(
                                            onTap: () => setState(
                                              () => _servingIdx = e.key,
                                            ),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: active
                                                    ? AppColors.primary
                                                    : AppColors.surfaceAlt,
                                                borderRadius: AppRadius.bLg,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '${e.value}공기',
                                                  style: TextStyle(
                                                    fontFamily: AppTypography
                                                        .fontFamily,
                                                    fontSize:
                                                        AppTypography.sizeBody,
                                                    fontWeight:
                                                        AppTypography.semibold,
                                                    color: active
                                                        ? Colors.white
                                                        : AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    })
                                    .toList(),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceAlt,
                                  borderRadius: AppRadius.bMd,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      '예상 칼로리',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: AppTypography.sizeMd,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '${((_selected?.kcal ?? 0) * _mult).round()} kcal',
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: AppTypography.sizeH2,
                                        fontWeight: AppTypography.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppButton(
                                label: '기록하기',
                                variant: ButtonVariant.primary,
                                fullWidth: true,
                                size: ButtonSize.lg,
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ManualView
// ─────────────────────────────────────────────────────────────────────────────
class _ManualView extends StatefulWidget {
  final VoidCallback onSwitchCamera;
  const _ManualView({required this.onSwitchCamera});

  @override
  State<_ManualView> createState() => _ManualViewState();
}

class _ManualViewState extends State<_ManualView> {
  final _searchCtrl = TextEditingController();
  ManualFood? _selectedFood;
  double _qty = 1.0;
  String _activeCategory = MockData.quickCategories[0];

  List<ManualFood> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return MockData.manualFoods;
    return MockData.manualFoods.where((f) => f.name.contains(q)).toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      body: Column(
        children: [
          // TopBar
          Container(
            color: AppColors.dark,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              MediaQuery.of(context).padding.top + AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '오칼몇',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.sizeH3,
                        fontWeight: AppTypography.bold,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _TabSegment(
                  active: '수동',
                  onSwitch: () => widget.onSwitchCamera(),
                ),
              ],
            ),
          ),

          // SearchBar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.bLg,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {
                        _selectedFood = null;
                      }),
                      decoration: const InputDecoration.collapsed(
                        hintText: '음식 이름을 입력하세요',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.sizeSub,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (_searchCtrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(() {
                        _searchCtrl.clear();
                        _selectedFood = null;
                      }),
                      child: const Icon(
                        Icons.close,
                        color: AppColors.textHint,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Category chips
          if (_searchCtrl.text.isEmpty)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                itemCount: MockData.quickCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = MockData.quickCategories[i];
                  final active = _activeCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _activeCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.surface,
                        borderRadius: AppRadius.bFull,
                        border: active
                            ? null
                            : Border.all(
                                color: AppColors.borderMid,
                                width: 1.5,
                              ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.sizeBase,
                          fontWeight: active
                              ? AppTypography.bold
                              : AppTypography.medium,
                          color: active
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: AppSpacing.md),

          // Food list
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔍', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 10),
                        const Text(
                          '검색 결과가 없어요',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: AppTypography.sizeSub,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.bFull,
                            ),
                            child: Text(
                              '+ "${_searchCtrl.text}" 직접 추가',
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.sizeBody,
                                fontWeight: AppTypography.semibold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final food = _filtered[i];
                      final isSelected = _selectedFood?.id == food.id;
                      return _FoodSearchItem(
                        food: food,
                        selected: isSelected,
                        qty: _qty,
                        onSelect: () => setState(() {
                          _selectedFood = isSelected ? null : food;
                          _qty = 1.0;
                        }),
                        onQtyChange: (q) => setState(() => _qty = q),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── FoodSearchItem ─────────────────────────────────────────────────────────────
class _FoodSearchItem extends StatelessWidget {
  final ManualFood food;
  final bool selected;
  final double qty;
  final VoidCallback onSelect;
  final ValueChanged<double> onQtyChange;

  const _FoodSearchItem({
    required this.food,
    required this.selected,
    required this.qty,
    required this.onSelect,
    required this.onQtyChange,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onSelect,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryLight : AppColors.surface,
              borderRadius: AppRadius.bLg,
              border: Border.all(
                color: selected ? AppColors.primary : Colors.transparent,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            food.name,
                            style: const TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: AppTypography.sizeSub,
                              fontWeight: AppTypography.semibold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceChip,
                              borderRadius: AppRadius.bSm,
                            ),
                            child: Text(
                              food.unit,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.sizeXs,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            '${food.kcal} kcal',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: AppTypography.sizeMd + 3,
                              fontWeight: AppTypography.bold,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            '탄 ${food.carb}g · 단 ${food.protein}g · 지 ${food.fat}g',
                            style: const TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: AppTypography.sizeBase,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 15,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.textHint,
                  ),
              ],
            ),
          ),
        ),

        if (selected)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '섭취량 선택',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.sizeMd,
                    fontWeight: AppTypography.semibold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => onQtyChange((qty - 0.5).clamp(0.5, 99.0)),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceChip,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.remove,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    Column(
                      children: [
                        Text(
                          '$qty',
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 28,
                            fontWeight: AppTypography.black,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          food.unit,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: AppTypography.sizeBase,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    GestureDetector(
                      onTap: () => onQtyChange(qty + 0.5),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: AppRadius.bMd,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '예상 칼로리',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.sizeMd,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '${(food.kcal * qty).round()} kcal',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.sizeH2,
                          fontWeight: AppTypography.black,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: '기록하기',
                  variant: ButtonVariant.primary,
                  fullWidth: true,
                  size: ButtonSize.lg,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── TabSegment ────────────────────────────────────────────────────────────────
class _TabSegment extends StatelessWidget {
  final String active; // '촬영' | '수동'
  final VoidCallback onSwitch; // toggles to the other

  const _TabSegment({required this.active, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: AppRadius.bFull,
      ),
      child: Row(
        children: ['촬영', '수동'].map((t) {
          final isActive = active == t;
          return Expanded(
            child: GestureDetector(
              onTap: isActive ? null : onSwitch,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.surface : Colors.transparent,
                  borderRadius: AppRadius.bFull,
                ),
                child: Center(
                  child: Text(
                    t,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: AppTypography.sizeMd,
                      fontWeight: isActive
                          ? AppTypography.bold
                          : AppTypography.regular,
                      color: isActive
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── CornerPainter (CropFrame) ─────────────────────────────────────────────────
class _CornerPainter extends CustomPainter {
  final Alignment alignment;
  const _CornerPainter({required this.alignment});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final x =
        alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
        ? 0.0
        : size.width;
    final y = alignment == Alignment.topLeft || alignment == Alignment.topRight
        ? 0.0
        : size.height;
    final dx =
        alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
        ? size.width
        : -size.width;
    final dy = alignment == Alignment.topLeft || alignment == Alignment.topRight
        ? size.height
        : -size.height;
    canvas.drawLine(Offset(x, y), Offset(x + dx, y), p);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy), p);
  }

  @override
  bool shouldRepaint(_CornerPainter _) => false;
}
