// File description: Screen for selecting or capturing food photos and submitting them for calorie analysis.
// It validates images, chooses meal type, sends analysis requests, and saves results.

/*
  카메라/사진 업로드 및 AI 분석 결과 화면입니다.

  전체 흐름:
  1) 카메라로 촬영하거나 갤러리에서 선택
  2) 이미지를 서버에 업로드하고 AI 분석 요청(FoodService)
  3) 후보 결과 리스트를 보여주고(또는 수동 입력) 식단 기록으로 연결

  - `_CameraMode`로 화면 상태를 전환합니다(camera/result/manual).
  - 이미지 전처리(정사각 크롭/리사이즈)는 isolate에서 수행합니다.
*/

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/image/supported_image_format.dart';
import '../data/food_service.dart';
import '../data/home_refresh_notifier.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_logo.dart';
import '../widgets/common/app_snack_bar.dart';
import '../widgets/common/macro_chip.dart';

enum _CameraMode { camera, result, manual }

const int _manualResultId = -1;
const _servingOptions = [0.5, 1.0, 1.5, 2.0];
const int _foodAnalysisImageSize = 1024;
const int _heicFallbackImageSize = 768;
const double _pickerMaxDimension = 2048;
const int _pickerImageQuality = 92;
const int _manualRecentFoodLimit = 8;
const String _manualRecentFoodsKey = 'ocm_manual_recent_foods';
const String _unmatchedFoodMessage =
    '음식이 아니거나, 아직 등록되지 않은 음식이에요. 음식 이름으로 찾아볼게요.';

/// 카메라 탭 중앙 버튼으로 진입하는 화면.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

/// `CameraScreen`의 상태: 현재 모드와 선택된 이미지 파일을 관리합니다.
class _CameraScreenState extends State<CameraScreen> {
  _CameraMode _mode = _CameraMode.camera;
  XFile? _imageFile;
  bool _manualFromAnalysisFailure = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _mode == _CameraMode.camera
          ? AppColors.dark
          : AppColors.background,
      body: switch (_mode) {
        _CameraMode.camera => _CameraView(
          onCaptured: (file) => setState(() {
            _imageFile = file;
            _mode = _CameraMode.result;
          }),
          onManual: () => setState(() {
            _manualFromAnalysisFailure = false;
            _mode = _CameraMode.manual;
          }),
        ),
        _CameraMode.result => _ResultView(
          imageFile: _imageFile,
          onRetake: () => setState(() {
            _imageFile = null;
            _manualFromAnalysisFailure = false;
            _mode = _CameraMode.camera;
          }),
          onManual: () => setState(() {
            _manualFromAnalysisFailure = true;
            _mode = _CameraMode.manual;
          }),
        ),
        _CameraMode.manual => _ManualView(
          onCamera: () => setState(() {
            _manualFromAnalysisFailure = false;
            _mode = _CameraMode.camera;
          }),
          fromAnalysisFailure: _manualFromAnalysisFailure,
        ),
      },
    );
  }
}

Future<XFile> _processImageIsolate(String imagePath) async {
  final bytes = await File(imagePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    final imageFormat = SupportedImageFormat.fromBytes(bytes);
    if (imageFormat == null) return XFile(imagePath);

    final outPath = _tempFoodImagePath(imageFormat.extension);
    await File(outPath).writeAsBytes(bytes);
    return XFile(outPath, mimeType: imageFormat.mimeType);
  }

  final size = decoded.width < decoded.height ? decoded.width : decoded.height;
  final x = (decoded.width - size) ~/ 2;
  final y = (decoded.height - size) ~/ 2;
  final cropped = img.copyCrop(decoded, x: x, y: y, width: size, height: size);
  final normalized = size > _foodAnalysisImageSize
      ? img.copyResize(
          cropped,
          width: _foodAnalysisImageSize,
          height: _foodAnalysisImageSize,
        )
      : cropped;
  final outBytes = img.encodeJpg(normalized, quality: _pickerImageQuality);
  final outPath = _tempFoodImagePath(SupportedImageFormat.jpeg.extension);

  await File(outPath).writeAsBytes(outBytes);
  return XFile(outPath, mimeType: SupportedImageFormat.jpeg.mimeType);
}

Future<XFile> _prepareImageForAnalysis(XFile file) async {
  final processed = await compute(_processImageIsolate, file.path);
  if (await _isSupportedUploadImage(processed)) return processed;

  final platformConverted = await _convertWithPlatformDecoder(file);
  return platformConverted ?? processed;
}

Future<bool> _isSupportedUploadImage(XFile file) async {
  final bytes = await File(file.path).readAsBytes();
  return SupportedImageFormat.fromBytes(bytes) != null;
}

Future<XFile?> _convertWithPlatformDecoder(XFile file) async {
  try {
    final bytes = await File(file.path).readAsBytes();
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: _heicFallbackImageSize,
    );
    final frame = await codec.getNextFrame();
    final byteData = await frame.image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    frame.image.dispose();
    codec.dispose();
    if (byteData == null) return null;

    final outPath = _tempFoodImagePath(SupportedImageFormat.png.extension);
    await File(outPath).writeAsBytes(byteData.buffer.asUint8List());
    return XFile(outPath, mimeType: SupportedImageFormat.png.mimeType);
  } catch (error) {
    debugPrint('Platform image conversion error: $error');
    return null;
  }
}

String _tempFoodImagePath(String extension) {
  final timestamp = DateTime.now().microsecondsSinceEpoch;
  return '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'ocm_food_$timestamp.$extension';
}

MealType _defaultMealTypeForNow() {
  final hour = DateTime.now().hour;
  if (hour < 11) return MealType.breakfast;
  if (hour < 16) return MealType.lunch;
  if (hour < 21) return MealType.dinner;
  return MealType.snack;
}

/// 카메라 프리뷰/촬영 UI를 담당하는 화면 조각.
class _CameraView extends StatefulWidget {
  final ValueChanged<XFile> onCaptured;
  final VoidCallback onManual;

  const _CameraView({required this.onCaptured, required this.onManual});

  @override
  State<_CameraView> createState() => _CameraViewState();
}

/// `_CameraView`의 상태: 카메라 컨트롤러 초기화/촬영/처리 로직을 관리합니다.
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

      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();

      if (!mounted) return;
      setState(() {
        _controller = controller;
        _isCameraInitialized = true;
      });
    } catch (error) {
      debugPrint('Camera init error: $error');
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
      final file = await _controller!.takePicture();
      final processed = await _prepareImageForAnalysis(file);
      widget.onCaptured(processed);
    } catch (error) {
      debugPrint('Take picture error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickGalleryImage() async {
    if (_isProcessing) return;
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _pickerMaxDimension,
        maxHeight: _pickerMaxDimension,
        imageQuality: _pickerImageQuality,
      );
      if (image == null) return;
      setState(() => _isProcessing = true);
      final processed = await _prepareImageForAnalysis(image);
      widget.onCaptured(processed);
    } catch (error) {
      debugPrint('Gallery picker error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafePadding = MediaQuery.of(context).viewPadding.bottom;

    return Stack(
      children: [
        Positioned.fill(
          child: _isCameraInitialized && _controller != null
              ? CameraPreview(_controller!)
              : const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF24332B), Color(0xFF111814)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.18),
            ),
          ),
        ),
        const _CameraTopBar(),
        Center(
          child: Container(
            width: 306,
            height: 306,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: AppRadius.bXxl,
            ),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: AppRadius.bFull,
                ),
                child: const Text(
                  '음식이 프레임 안에 오게 맞춰주세요',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            bottom: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.xxxl + bottomSafePadding,
              ),
              decoration: const BoxDecoration(
                color: AppColors.dark,
                borderRadius: BorderRadius.vertical(top: AppRadius.xxl),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ModeSwitch(activeCamera: true, onManual: widget.onManual),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _RoundToolButton(
                        icon: Icons.photo_library_outlined,
                        label: '갤러리',
                        onTap: _pickGalleryImage,
                      ),
                      Semantics(
                        button: true,
                        label: '촬영하기',
                        child: InkWell(
                          onTap: _takePicture,
                          borderRadius: AppRadius.bFull,
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 5),
                            ),
                            child: Center(
                              child: Container(
                                width: 58,
                                height: 58,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _RoundToolButton(
                        icon: Icons.edit_note_rounded,
                        label: '수동',
                        onTap: widget.onManual,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isProcessing)
          Positioned.fill(
            child: Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            ),
          ),
      ],
    );
  }
}

/// 카메라 화면 상단 컨트롤(닫기/플래시 등)을 담당하는 UI.
class _CameraTopBar extends StatelessWidget {
  const _CameraTopBar();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Row(
            children: [
              const AppLogo(size: 34),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                '음식 촬영',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: AppTypography.sizeTitle,
                  fontWeight: AppTypography.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              IconButton.filled(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
                icon: const Icon(Icons.close_rounded),
                tooltip: '닫기',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 촬영 후 결과 화면(분석 로딩/결과/에러) 컨테이너.
class _ResultView extends StatefulWidget {
  final XFile? imageFile;
  final VoidCallback onRetake;
  final VoidCallback onManual;

  const _ResultView({
    required this.imageFile,
    required this.onRetake,
    required this.onManual,
  });

  @override
  State<_ResultView> createState() => _ResultViewState();
}

/// `_ResultView`의 상태: 서버 분석 요청과 결과 표시 상태를 관리합니다.
class _ResultViewState extends State<_ResultView> {
  int? _selectedId;
  int? _aiLogId;
  String? _imageKey;
  int _servingIdx = 1;
  int _loadingElapsedSeconds = 0;
  List<AiResult> _results = [];
  MealType _selectedMealType = _defaultMealTypeForNow();
  bool _isLoading = false;
  bool _needsManualInput = false;
  bool _isSaving = false;
  String? _errorMessage;
  Timer? _loadingMessageTimer;

  AiResult? get _selected {
    for (final result in _results) {
      if (result.id == _selectedId) return result;
    }
    return null;
  }

  double get _multiplier => _servingOptions[_servingIdx];

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  @override
  void dispose() {
    _stopLoadingMessages();
    super.dispose();
  }

  void _startLoadingMessages() {
    _stopLoadingMessages();
    _loadingElapsedSeconds = 0;
    _loadingMessageTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isLoading) return;
      setState(() => _loadingElapsedSeconds += 1);
    });
  }

  void _stopLoadingMessages() {
    _loadingMessageTimer?.cancel();
    _loadingMessageTimer = null;
  }

  Future<void> _analyzeImage() async {
    if (widget.imageFile == null) return;
    final image = File(widget.imageFile!.path);

    _startLoadingMessages();
    setState(() {
      _isLoading = true;
      _loadingElapsedSeconds = 0;
      _needsManualInput = false;
      _isSaving = false;
      _errorMessage = null;
      _results = [];
      _selectedId = null;
      _imageKey = null;
    });

    final response = await FoodService.analyzeFoodImage(image);

    if (!mounted) return;

    if (response['success'] == true) {
      _applyAnalysisSuccess(response);
      return;
    }

    _stopLoadingMessages();
    setState(() {
      _isLoading = false;
      _needsManualInput = true;
      _errorMessage = '사진만으로는 정확히 찾기 어려웠어요. 음식 이름으로 찾아볼게요.';
    });
  }

  void _applyAnalysisSuccess(Map<String, dynamic> response) {
    final results = List<AiResult>.from(response['data'] as List);
    if (results.isEmpty) {
      _stopLoadingMessages();
      setState(() {
        _isLoading = false;
        _needsManualInput = true;
        _errorMessage = '사진만으로는 정확히 찾기 어려웠어요. 음식 이름으로 찾아볼게요.';
      });
      return;
    }

    _stopLoadingMessages();
    final topResult = results.first;
    if (_isUnmatchedAnalysisResult(topResult)) {
      setState(() {
        _aiLogId = response['aiLogId'] as int?;
        _imageKey = response['imageKey'] as String?;
        _isLoading = false;
        _needsManualInput = true;
        _isSaving = false;
        _results = [];
        _selectedId = null;
        _errorMessage = _unmatchedFoodMessage;
      });
      return;
    }

    setState(() {
      _aiLogId = response['aiLogId'] as int?;
      _imageKey = response['imageKey'] as String? ?? topResult.imageKey;
      _results = [topResult];
      _selectedId = topResult.id;
      _servingIdx = 1;
      _isLoading = false;
      _needsManualInput = false;
      _errorMessage = null;
    });
  }

  bool _isUnmatchedAnalysisResult(AiResult result) {
    return result.dataSource?.trim().toUpperCase() == 'UNMATCHED';
  }

  Future<void> _saveSelectedResult() async {
    final selected = _selected;
    if (selected == null) {
      _showSnackBar('기록할 음식을 선택해주세요.');
      return;
    }

    setState(() => _isSaving = true);

    FoodRecordRequest? request;
    if (selected.kcal == null) {
      final lookup = await FoodService.searchManualFoods(selected.foodName);
      if (!mounted) return;

      if (lookup['success'] == true) {
        final foods = List<ManualFood>.from(lookup['data'] as List);
        if (foods.isNotEmpty) {
          final food = foods.first;
          request = FoodRecordRequest(
            aiLogId: _aiLogId,
            imageKey: selected.imageKey ?? _imageKey,
            foodId: food.foodId,
            foodName: food.name,
            eatenDate: DateTime.now(),
            mealType: _selectedMealType,
            calories: food.kcal * _multiplier,
            carbohydrate: food.carb * _multiplier,
            protein: food.protein * _multiplier,
            fat: food.fat * _multiplier,
            sourceType: food.sourceType,
          );
        }
      }

      if (request == null) {
        setState(() => _isSaving = false);
        _showSnackBar(
          lookup['unsupported'] == true
              ? '아직 기록할 수 없는 음식이에요.'
              : lookup['message'] as String? ?? '아직 기록할 수 없는 음식이에요.',
        );
        return;
      }
    } else {
      request = FoodRecordRequest(
        aiLogId: _aiLogId,
        imageKey: selected.imageKey ?? _imageKey,
        foodId: selected.foodId,
        foodName: selected.foodName,
        eatenDate: DateTime.now(),
        mealType: _selectedMealType,
        calories: selected.kcal! * _multiplier,
        carbohydrate: selected.carbohydrate == null
            ? null
            : selected.carbohydrate! * _multiplier,
        protein: selected.protein == null
            ? null
            : selected.protein! * _multiplier,
        fat: selected.fat == null ? null : selected.fat! * _multiplier,
        sourceType: selected.sourceType,
      );
    }

    final result = await FoodService.saveFoodRecord(request);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      HomeRefreshNotifier.notifyFoodRecordChanged();
      context.go('/');
      return;
    }

    _showSnackBar(result['message'] as String? ?? '식사 기록을 저장하지 못했어요.');
  }

  void _showSnackBar(String message) {
    showAppSnackBar(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _ResultHero(imageFile: widget.imageFile, onClose: widget.onRetake),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: _isLoading
              ? _AnalysisLoading(elapsedSeconds: _loadingElapsedSeconds)
              : _needsManualInput
              ? _ManualInputRequest(
                  message:
                      _errorMessage ?? '사진만으로는 정확히 찾기 어려웠어요. 음식 이름으로 찾아볼게요.',
                  onManual: widget.onManual,
                  onRetry: _analyzeImage,
                )
              : _errorMessage != null
              ? _AnalysisError(
                  message: _errorMessage!,
                  onRetry: _analyzeImage,
                  onManual: widget.onManual,
                )
              : _AnalysisResult(
                  results: _results,
                  selectedId: _selectedId,
                  servingIdx: _servingIdx,
                  multiplier: _multiplier,
                  selected: _selected,
                  mealType: _selectedMealType,
                  isSaving: _isSaving,
                  onSelect: (id) {
                    if (id == _manualResultId) {
                      widget.onManual();
                    } else {
                      setState(() => _selectedId = id);
                    }
                  },
                  onServingChanged: (index) =>
                      setState(() => _servingIdx = index),
                  onMealTypeChanged: (mealType) =>
                      setState(() => _selectedMealType = mealType),
                  onRecord: _saveSelectedResult,
                ),
        ),
      ],
    );
  }
}

/// 결과 화면 상단의 대표 카드(이미지 미리보기 + 요약 텍스트 등).
class _ResultHero extends StatelessWidget {
  final XFile? imageFile;
  final VoidCallback onClose;

  const _ResultHero({required this.imageFile, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          height: 284,
          decoration: BoxDecoration(
            color: AppColors.dark,
            image: imageFile == null
                ? null
                : DecorationImage(
                    image: FileImage(File(imageFile!.path)),
                    fit: BoxFit.cover,
                  ),
            borderRadius: const BorderRadius.vertical(bottom: AppRadius.xxl),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + AppSpacing.md,
          right: AppSpacing.screen,
          child: IconButton.filled(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            tooltip: '다시 촬영',
          ),
        ),
      ],
    );
  }
}

/// AI 분석 중 로딩 UI.
class _AnalysisLoading extends StatelessWidget {
  final int elapsedSeconds;

  const _AnalysisLoading({required this.elapsedSeconds});

  String get _title {
    if (elapsedSeconds >= 45) return '응답이 조금 늦어지고 있어요';
    if (elapsedSeconds >= 25) return '거의 다 확인했어요';
    if (elapsedSeconds >= 12) return '음식 정보를 맞춰보고 있어요';
    if (elapsedSeconds >= 5) return '조금 더 자세히 확인하고 있어요';
    return '음식을 찾고 있어요';
  }

  String get _description {
    if (elapsedSeconds >= 45) {
      return '사진을 계속 확인하고 있어요. 잠시만 더 기다려주세요.';
    }
    if (elapsedSeconds >= 25) {
      return '조금만 더 기다리면 결과를 보여드릴게요.';
    }
    if (elapsedSeconds >= 12) {
      return '칼로리와 영양 정보를 함께 확인하는 중이에요.';
    }
    if (elapsedSeconds >= 5) {
      return '비슷한 음식이 많아서 한 번 더 비교하고 있어요.';
    }
    return '사진 속 음식을 살펴보고 있어요.';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text(_title, style: AppTypography.title, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _description,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          const _RecognitionPipeline(),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _RecognitionPipeline extends StatelessWidget {
  const _RecognitionPipeline();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PipelineStep(
          icon: Icons.camera_alt_rounded,
          label: '사진 촬영',
          state: _PipelineStepState.done,
        ),
        _PipelineStep(
          icon: Icons.image_search_rounded,
          label: '이미지 인식',
          state: _PipelineStepState.busy,
        ),
        const _PipelineStep(
          icon: Icons.check_circle_rounded,
          label: '기록 완료',
          state: _PipelineStepState.idle,
        ),
      ],
    );
  }
}

enum _PipelineStepState { idle, busy, done }

class _PipelineStep extends StatelessWidget {
  final IconData icon;
  final String label;
  final _PipelineStepState state;

  const _PipelineStep({
    required this.icon,
    required this.label,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = switch (state) {
      _PipelineStepState.done => AppColors.primary,
      _PipelineStepState.busy => AppColors.info,
      _PipelineStepState.idle => AppColors.textHint,
    };
    final IconData statusIcon = switch (state) {
      _PipelineStepState.done => Icons.check_rounded,
      _PipelineStepState.busy => Icons.more_horiz_rounded,
      _PipelineStepState.idle => Icons.circle_outlined,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: AppTypography.body)),
          Icon(statusIcon, size: 20, color: color),
        ],
      ),
    );
  }
}

class _ManualInputRequest extends StatelessWidget {
  final String message;
  final VoidCallback onManual;
  final VoidCallback onRetry;

  const _ManualInputRequest({
    required this.message,
    required this.onManual,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.warning,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('수동 입력이 필요해요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: '음식 이름으로 찾기',
            fullWidth: true,
            icon: const Icon(Icons.search_rounded),
            onPressed: onManual,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: '다시 분석하기',
            variant: ButtonVariant.ghost,
            fullWidth: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// AI 분석 실패/에러 UI.
class _AnalysisError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onManual;

  const _AnalysisError({
    required this.message,
    required this.onRetry,
    required this.onManual,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppColors.danger,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('분석하지 못했어요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(label: '다시 분석하기', fullWidth: true, onPressed: onRetry),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: '음식 이름으로 찾기',
            variant: ButtonVariant.ghost,
            fullWidth: true,
            onPressed: onManual,
          ),
        ],
      ),
    );
  }
}

/// AI 분석 성공 시 후보 리스트 UI.
class _AnalysisResult extends StatelessWidget {
  final List<AiResult> results;
  final int? selectedId;
  final int servingIdx;
  final double multiplier;
  final AiResult? selected;
  final MealType mealType;
  final bool isSaving;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onServingChanged;
  final ValueChanged<MealType> onMealTypeChanged;
  final VoidCallback onRecord;

  const _AnalysisResult({
    required this.results,
    required this.selectedId,
    required this.servingIdx,
    required this.multiplier,
    required this.selected,
    required this.mealType,
    required this.isSaving,
    required this.onSelect,
    required this.onServingChanged,
    required this.onMealTypeChanged,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
    const sourceLabel = '이미지 인식 결과';
    const sourceIcon = Icons.image_search_rounded;
    final servingBasisLabel = _servingBasisLabel(selected);
    final servingBasisPrefix = FoodSourceType.servingBasisLabel(
      selected?.sourceType,
    );
    final selectedSummary = _selectedSummary(
      selected,
      multiplier,
      servingBasisPrefix,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: AppRadius.bLg,
              ),
              child: Icon(sourceIcon, color: AppColors.primaryDark, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(sourceLabel, style: AppTypography.h2)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('가장 비슷한 음식을 선택하면 식사 기록에 저장돼요.', style: AppTypography.bodyMuted),
        const SizedBox(height: AppSpacing.lg),
        ...results.map(
          (result) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _AiResultTile(
              result: result,
              selected: selectedId == result.id,
              onTap: () => onSelect(result.id),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (selected != null) ...[
          Text('끼니', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          _MealTypeSelector(value: mealType, onChanged: onMealTypeChanged),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('섭취량', style: AppTypography.title),
              if (servingBasisLabel != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    '($servingBasisPrefix $servingBasisLabel)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: AppTypography.medium,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: _servingOptions.asMap().entries.map((entry) {
              final active = servingIdx == entry.key;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: entry.key == _servingOptions.length - 1
                        ? 0
                        : AppSpacing.sm,
                  ),
                  child: InkWell(
                    onTap: () => onServingChanged(entry.key),
                    borderRadius: AppRadius.bLg,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.surface,
                        borderRadius: AppRadius.bLg,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _servingOptionLabel(entry.value, selected?.sourceType),
                        style: AppTypography.body.copyWith(
                          color: active ? Colors.white : AppColors.textPrimary,
                          fontWeight: AppTypography.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            variant: CardVariant.tinted,
            shadow: false,
            child: Row(
              children: [
                Expanded(
                  child: Text(selectedSummary, style: AppTypography.body),
                ),
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: isSaving ? '기록 중...' : '식사 기록에 저장',
            fullWidth: true,
            size: ButtonSize.lg,
            enabled: !isSaving,
            onPressed: onRecord,
          ),
        ],
      ],
    );
  }

  String _servingOptionLabel(double value, String? sourceType) {
    return FoodSourceType.quantityLabel(value, sourceType);
  }

  String _selectedSummary(
    AiResult? selected,
    double multiplier,
    String servingBasisPrefix,
  ) {
    if (selected == null) return '';
    if (selected.kcal == null) {
      return '${selected.foodName} · $servingBasisPrefix ${selected.servingDisplay}';
    }

    final kcalLabel = FoodSourceType.kcalLabel(
      selected.kcal! * multiplier,
      selected.sourceType,
      approximate: true,
    );
    return '${selected.foodName} · $kcalLabel';
  }

  String? _servingBasisLabel(AiResult? result) {
    final raw = result?.servingUnitLabel?.trim();
    if (raw == null || raw.isEmpty) return null;

    final match = RegExp(r'^(\d+(?:\.\d+)?)\s*([a-zA-Z가-힣]+)$').firstMatch(raw);
    if (match == null) return raw;

    final amount = match.group(1);
    final unit = match.group(2);
    if (amount == null || unit == null) return raw;
    return '$amount $unit';
  }
}

/// AI 후보 1개를 표시하는 리스트 타일.
class _AiResultTile extends StatelessWidget {
  final AiResult result;
  final bool selected;
  final VoidCallback onTap;

  const _AiResultTile({
    required this.result,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      color: selected ? AppColors.primarySoft : AppColors.surface,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surfaceChip,
              shape: BoxShape.circle,
            ),
            child: Icon(
              result.id == _manualResultId
                  ? Icons.search_rounded
                  : Icons.restaurant_rounded,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(result.foodName, style: AppTypography.body)],
            ),
          ),
          if (selected)
            const Icon(Icons.check_circle_rounded, color: AppColors.primary),
        ],
      ),
    );
  }
}

/// 수동 입력 모드 화면(검색/직접 추가).
class _ManualView extends StatefulWidget {
  final VoidCallback onCamera;
  final bool fromAnalysisFailure;

  const _ManualView({
    required this.onCamera,
    required this.fromAnalysisFailure,
  });

  @override
  State<_ManualView> createState() => _ManualViewState();
}

/// `_ManualView`의 상태: 검색어/선택 항목 등을 관리합니다.
class _ManualViewState extends State<_ManualView> {
  final _searchController = TextEditingController();
  List<ManualFood> _searchResults = [];
  List<String> _recentFoods = [];
  ManualFood? _selectedFood;
  MealType _selectedMealType = _defaultMealTypeForNow();
  double _qty = 1.0;
  bool _isSearching = false;
  bool _isSaving = false;
  bool _hasSearched = false;
  bool _unsupported = false;
  String? _lookupMessage;

  @override
  void initState() {
    super.initState();
    _loadRecentFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _canSearch =>
      _searchController.text.trim().isNotEmpty && !_isSearching && !_isSaving;

  Future<void> _searchFoods() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      _showSnackBar('음식 이름을 입력해주세요.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _unsupported = false;
      _lookupMessage = null;
      _searchResults = [];
      _selectedFood = null;
      _qty = 1.0;
    });

    await _rememberRecentManualFood(query);
    final result = await FoodService.searchManualFoods(query);

    if (!mounted) return;

    if (result['success'] == true) {
      final foods = List<ManualFood>.from(result['data'] as List);
      setState(() {
        _isSearching = false;
        _searchResults = foods;
        _unsupported = foods.isEmpty;
        _lookupMessage = foods.isEmpty ? '아직 기록할 수 없는 음식이에요.' : null;
      });
      return;
    }

    final unsupported = result['unsupported'] == true;
    setState(() {
      _isSearching = false;
      _unsupported = unsupported;
      _lookupMessage =
          result['message'] as String? ??
          (unsupported ? '아직 기록할 수 없는 음식이에요.' : '음식 정보를 찾지 못했어요.');
    });
  }

  Future<void> _saveManualFood(ManualFood food) async {
    setState(() => _isSaving = true);
    final result = await FoodService.saveFoodRecord(
      FoodRecordRequest(
        foodId: food.foodId,
        foodName: food.name,
        eatenDate: DateTime.now(),
        mealType: _selectedMealType,
        calories: food.kcal * _qty,
        carbohydrate: food.carb * _qty,
        protein: food.protein * _qty,
        fat: food.fat * _qty,
        sourceType: food.sourceType,
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      await _rememberRecentManualFood(food.name);
      HomeRefreshNotifier.notifyFoodRecordChanged();
      if (!mounted) return;
      context.go('/');
      return;
    }

    _showSnackBar(result['message'] as String? ?? '식사 기록을 저장하지 못했어요.');
  }

  void _showSnackBar(String message) {
    showAppSnackBar(context, message);
  }

  Future<void> _loadRecentFoods() async {
    final prefs = await SharedPreferences.getInstance();
    final foods =
        prefs
            .getStringList(_manualRecentFoodsKey)
            ?.where((food) => food.trim().isNotEmpty)
            .take(_manualRecentFoodLimit)
            .toList() ??
        const <String>[];
    if (!mounted) return;
    setState(() => _recentFoods = foods);
  }

  Future<void> _rememberRecentManualFood(String foodName) async {
    final normalizedName = foodName.trim();
    if (normalizedName.isEmpty) return;

    final nextFoods = <String>[
      normalizedName,
      ..._recentFoods.where(
        (food) => food.trim().toLowerCase() != normalizedName.toLowerCase(),
      ),
    ].take(_manualRecentFoodLimit).toList();

    if (mounted) {
      setState(() => _recentFoods = nextFoods);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_manualRecentFoodsKey, nextFoods);
  }

  void _searchRecentFood(String foodName) {
    _searchController.text = foodName;
    _searchController.selection = TextSelection.collapsed(
      offset: foodName.length,
    );
    if (_canSearch) _searchFoods();
  }

  Future<void> _deleteRecentFood(String foodName) async {
    final nextFoods =
        _recentFoods.where((f) => f != foodName).toList();
    setState(() => _recentFoods = nextFoods);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_manualRecentFoodsKey, nextFoods);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('음식 찾아보기', style: AppTypography.h2)),
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  widget.fromAnalysisFailure
                      ? '사진으로 못 찾았다면 음식 이름을 입력해 주세요.'
                      : '음식 이름을 입력하면 등록된 음식을 찾아드려요.',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                _ModeSwitch(activeCamera: false, onCamera: widget.onCamera),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    if (_canSearch) _searchFoods();
                  },
                  onChanged: (_) => setState(() {
                    _selectedFood = null;
                    _unsupported = false;
                    _lookupMessage = null;
                  }),
                  decoration: const InputDecoration(
                    hintText: '예: 김치찌개',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                if (_recentFoods.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _RecentManualFoodKeywords(
                    foods: _recentFoods,
                    enabled: !_isSearching && !_isSaving,
                    onSelected: _searchRecentFood,
                    onDeleted: _deleteRecentFood,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: _isSearching ? '찾는 중...' : '음식 찾기',
                  fullWidth: true,
                  enabled: _canSearch,
                  icon: const Icon(Icons.storage_rounded),
                  onPressed: _searchFoods,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isSearching
                ? const _ManualLookupLoading()
                : _lookupMessage != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xxl,
                    ),
                    child: _unsupported
                        ? _UnsupportedFoodCard(
                            query: _searchController.text.trim(),
                          )
                        : _LookupMessageCard(message: _lookupMessage!),
                  )
                : !_hasSearched
                ? const SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xxl,
                    ),
                    child: _ManualLookupGuide(),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xxl,
                    ),
                    itemCount: _searchResults.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final food = _searchResults[index];
                      final selected = _selectedFood?.id == food.id;
                      return _FoodSearchItem(
                        food: food,
                        selected: selected,
                        qty: _qty,
                        mealType: _selectedMealType,
                        isSaving: _isSaving,
                        onSelect: () => setState(() {
                          _selectedFood = selected ? null : food;
                          _qty = 1.0;
                        }),
                        onQtyChange: (qty) => setState(() => _qty = qty),
                        onMealTypeChanged: (mealType) =>
                            setState(() => _selectedMealType = mealType),
                        onRecord: () => _saveManualFood(food),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecentManualFoodKeywords extends StatelessWidget {
  final List<String> foods;
  final bool enabled;
  final ValueChanged<String> onSelected;
  final ValueChanged<String> onDeleted;

  const _RecentManualFoodKeywords({
    required this.foods,
    required this.enabled,
    required this.onSelected,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.56,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('최근 입력', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final food in foods)
                _RecentKeywordChip(
                  food: food,
                  enabled: enabled,
                  onSelected: onSelected,
                  onDeleted: onDeleted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 잉크/리플 효과 없이 순수하게 동작하는 최근 키워드 칩.
class _RecentKeywordChip extends StatelessWidget {
  final String food;
  final bool enabled;
  final ValueChanged<String> onSelected;
  final ValueChanged<String> onDeleted;

  const _RecentKeywordChip({
    required this.food,
    required this.enabled,
    required this.onSelected,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? () => onSelected(food) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              food,
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? () => onDeleted(food) : null,
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualLookupLoading extends StatelessWidget {
  const _ManualLookupLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }
}

class _ManualLookupGuide extends StatelessWidget {
  const _ManualLookupGuide();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.storage_rounded, color: AppColors.primary, size: 34),
          const SizedBox(height: AppSpacing.md),
          Text('음식 이름으로 찾아보세요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '음식 이름을 입력하면 칼로리와 영양 정보를 보여드릴게요.',
            style: AppTypography.bodyMuted,
          ),
        ],
      ),
    );
  }
}

class _UnsupportedFoodCard extends StatelessWidget {
  final String query;

  const _UnsupportedFoodCard({required this.query});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      color: AppColors.dangerLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.no_food_rounded, color: AppColors.danger, size: 34),
          const SizedBox(height: AppSpacing.md),
          Text('아직 기록할 수 없는 음식이에요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            query.isEmpty
                ? '일치하는 음식 정보를 찾지 못했어요.'
                : '$query은(는) 아직 등록된 음식이 아니에요.',
            style: AppTypography.bodyMuted,
          ),
        ],
      ),
    );
  }
}

class _LookupMessageCard extends StatelessWidget {
  final String message;

  const _LookupMessageCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.info),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: AppTypography.bodyMuted)),
        ],
      ),
    );
  }
}

class _MealTypeSelector extends StatelessWidget {
  final MealType value;
  final ValueChanged<MealType> onChanged;

  const _MealTypeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: MealType.values.map((mealType) {
        final active = value == mealType;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: mealType == MealType.values.last ? 0 : AppSpacing.sm,
            ),
            child: InkWell(
              onTap: () => onChanged(mealType),
              borderRadius: AppRadius.bLg,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.surface,
                  borderRadius: AppRadius.bLg,
                  border: Border.all(
                    color: active ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  _mealTypeLabel(mealType),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: active ? Colors.white : AppColors.textPrimary,
                    fontWeight: AppTypography.bold,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

String _mealTypeLabel(MealType mealType) {
  return switch (mealType) {
    MealType.breakfast => '아침',
    MealType.lunch => '점심',
    MealType.dinner => '저녁',
    MealType.snack => '간식',
  };
}

/// 수동 검색 결과 아이템 UI.
class _FoodSearchItem extends StatelessWidget {
  final ManualFood food;
  final bool selected;
  final double qty;
  final MealType mealType;
  final bool isSaving;
  final VoidCallback onSelect;
  final ValueChanged<double> onQtyChange;
  final ValueChanged<MealType> onMealTypeChanged;
  final VoidCallback onRecord;

  const _FoodSearchItem({
    required this.food,
    required this.selected,
    required this.qty,
    required this.mealType,
    required this.isSaving,
    required this.onSelect,
    required this.onQtyChange,
    required this.onMealTypeChanged,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
    final recordKcalLabel = FoodSourceType.kcalLabel(
      food.kcal * qty,
      food.sourceType,
      approximate: true,
    );

    return AppCard(
      shadow: false,
      color: selected ? AppColors.primaryTint : AppColors.surface,
      onTap: onSelect,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(food.name, style: AppTypography.body),
                    Text(
                      '${FoodSourceType.kcalLabel(food.kcal, food.sourceType)} · '
                      '${FoodSourceType.servingBasisLabel(food.sourceType)} ${food.unit}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded, color: AppColors.primary)
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textHint,
                ),
            ],
          ),
          if (selected) ...[
            const SizedBox(height: AppSpacing.lg),
            _MealTypeSelector(value: mealType, onChanged: onMealTypeChanged),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                MacroChip(
                  label: '탄수',
                  value: food.carb,
                  color: AppColors.macroCarb,
                ),
                const SizedBox(width: AppSpacing.sm),
                MacroChip(
                  label: '단백질',
                  value: food.protein,
                  color: AppColors.macroProtein,
                ),
                const SizedBox(width: AppSpacing.sm),
                MacroChip(
                  label: '지방',
                  value: food.fat,
                  color: AppColors.macroFat,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: () => onQtyChange((qty - 0.5).clamp(0.5, 99.0)),
                  icon: const Icon(Icons.remove_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  child: Column(
                    children: [
                      Text(
                        FoodSourceType.quantityLabel(qty, food.sourceType),
                        style: AppTypography.h2,
                      ),
                      Text(
                        '${FoodSourceType.servingBasisLabel(food.sourceType)} ${food.unit}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: () => onQtyChange(qty + 0.5),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: isSaving ? '저장 중...' : '$recordKcalLabel 기록',
              fullWidth: true,
              enabled: !isSaving,
              onPressed: onRecord,
            ),
          ],
        ],
      ),
    );
  }
}

/// 카메라/수동 모드 전환 스위치 UI.
class _ModeSwitch extends StatelessWidget {
  final bool activeCamera;
  final VoidCallback? onCamera;
  final VoidCallback? onManual;

  const _ModeSwitch({required this.activeCamera, this.onCamera, this.onManual});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: activeCamera
            ? Colors.white.withValues(alpha: 0.12)
            : AppColors.surfaceChip,
        borderRadius: AppRadius.bFull,
      ),
      child: Row(
        children: [
          _segment('촬영', activeCamera, onCamera),
          _segment('수동 입력', !activeCamera, onManual),
        ],
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: active ? null : onTap,
        borderRadius: AppRadius.bFull,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: AppRadius.bFull,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: AppTypography.sizeMd,
              fontWeight: AppTypography.bold,
              color: active ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// 둥근 형태의 툴 버튼 UI(아이콘 버튼 공용).
class _RoundToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoundToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.bLg,
        child: SizedBox(
          width: 72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: AppRadius.bLg,
                ),
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
