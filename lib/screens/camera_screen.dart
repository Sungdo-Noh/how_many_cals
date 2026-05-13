/*
  카메라/사진 업로드 및 AI 분석 결과 화면입니다.

  전체 흐름:
  1) 카메라로 촬영하거나 갤러리에서 선택
  2) 이미지를 서버에 업로드하고 AI 분석 요청(FoodService)
  3) 후보 결과 리스트를 보여주고(또는 수동 입력) 식단 기록으로 연결

  - `_CameraMode`로 화면 상태를 전환합니다(camera/result/manual).
  - 이미지 전처리(정사각 크롭/리사이즈)는 isolate에서 수행합니다.
*/

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../data/food_service.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/macro_chip.dart';

enum _CameraMode { camera, result, manual }

const _servingOptions = [0.5, 1.0, 1.5, 2.0];
const _manualCategories = ['전체'];
const List<ManualFood> _manualFoods = [];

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
          onManual: () => setState(() => _mode = _CameraMode.manual),
        ),
        _CameraMode.result => _ResultView(
          imageFile: _imageFile,
          onRetake: () => setState(() {
            _imageFile = null;
            _mode = _CameraMode.camera;
          }),
          onManual: () => setState(() => _mode = _CameraMode.manual),
        ),
        _CameraMode.manual => _ManualView(
          onCamera: () => setState(() => _mode = _CameraMode.camera),
        ),
      },
    );
  }
}

Future<XFile> _processImageIsolate(String imagePath) async {
  final bytes = await File(imagePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return XFile(imagePath);

  final size = decoded.width < decoded.height ? decoded.width : decoded.height;
  final x = (decoded.width - size) ~/ 2;
  final y = (decoded.height - size) ~/ 2;
  final cropped = img.copyCrop(decoded, x: x, y: y, width: size, height: size);
  final resized = img.copyResize(cropped, width: 160, height: 160);
  final outBytes = img.encodeJpg(resized, quality: 86);
  final outPath =
      '${Directory.systemTemp.path}/ocm_food_${DateTime.now().millisecondsSinceEpoch}.jpg';

  await File(outPath).writeAsBytes(outBytes);
  return XFile(outPath);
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
      final processed = await compute(_processImageIsolate, file.path);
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
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;
      setState(() => _isProcessing = true);
      final processed = await compute(_processImageIsolate, image.path);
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
              Image.asset('assets/logo/logo.png', width: 34, height: 34),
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
  int _servingIdx = 1;
  List<AiResult> _results = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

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

  Future<void> _analyzeImage() async {
    if (widget.imageFile == null) return;
    setState(() => _isLoading = true);

    final response = await FoodService.analyzeFoodImage(
      File(widget.imageFile!.path),
    );

    if (!mounted) return;

    if (response['success'] == true) {
      final results = List<AiResult>.from(response['data'] as List);
      setState(() {
        _aiLogId = response['aiLogId'] as int?;
        _results = [
          ...results,
          const AiResult(id: 0, foodName: '직접 입력', isTopResult: false),
        ];
        _selectedId = _results
            .firstWhere((r) => r.isTopResult, orElse: () => _results.first)
            .id;
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = false;
      _errorMessage = response['message'] as String? ?? '분석에 실패했어요.';
    });
  }

  Future<void> _saveSelectedResult() async {
    final selected = _selected;
    if (selected == null || selected.kcal == null) {
      _showSnackBar('칼로리 정보가 있는 음식을 선택해주세요.');
      return;
    }

    setState(() => _isSaving = true);
    final result = await FoodService.saveFoodRecord(
      FoodRecordRequest(
        aiLogId: _aiLogId,
        foodId: selected.foodId,
        foodName: selected.foodName,
        eatenDate: DateTime.now(),
        mealType: _defaultMealTypeForNow(),
        calories: selected.kcal! * _multiplier,
        carbohydrate: selected.carbohydrate == null
            ? null
            : selected.carbohydrate! * _multiplier,
        protein: selected.protein == null
            ? null
            : selected.protein! * _multiplier,
        fat: selected.fat == null ? null : selected.fat! * _multiplier,
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      _showSnackBar(result['message'] as String? ?? '식사 기록이 저장되었어요.');
      context.go('/');
      return;
    }

    _showSnackBar(result['message'] as String? ?? '식사 기록을 저장하지 못했어요.');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
              ? const _AnalysisLoading()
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
                  isSaving: _isSaving,
                  onSelect: (id) {
                    if (id == 0) {
                      widget.onManual();
                    } else {
                      setState(() => _selectedId = id);
                    }
                  },
                  onServingChanged: (index) =>
                      setState(() => _servingIdx = index),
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
  const _AnalysisLoading();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text('AI가 음식을 분석하고 있어요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '잠시만 기다리면 후보 음식을 보여드릴게요.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.md),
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
            label: '직접 입력하기',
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
  final bool isSaving;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onServingChanged;
  final VoidCallback onRecord;

  const _AnalysisResult({
    required this.results,
    required this.selectedId,
    required this.servingIdx,
    required this.multiplier,
    required this.selected,
    required this.isSaving,
    required this.onSelect,
    required this.onServingChanged,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('분석 결과', style: AppTypography.h2),
        const SizedBox(height: AppSpacing.xs),
        Text('가장 비슷한 음식을 선택해주세요.', style: AppTypography.bodyMuted),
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
          Text('섭취량', style: AppTypography.title),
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
                        '${entry.value}x',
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
                  child: Text(
                    selected!.kcal == null
                        ? '${selected!.foodName} · ${selected!.servingDisplay}'
                        : '${selected!.foodName} · 약 ${(selected!.kcal! * multiplier).round()} kcal',
                    style: AppTypography.body,
                  ),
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
            label: isSaving ? '저장 중...' : '기록하기',
            fullWidth: true,
            size: ButtonSize.lg,
            enabled: !isSaving,
            onPressed: onRecord,
          ),
        ],
      ],
    );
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
    final pct = result.confidencePct;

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
              result.id == 0 ? Icons.edit_rounded : Icons.restaurant_rounded,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.foodName, style: AppTypography.body),
                if (pct != null)
                  Text('일치도 $pct%', style: AppTypography.caption),
              ],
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

  const _ManualView({required this.onCamera});

  @override
  State<_ManualView> createState() => _ManualViewState();
}

/// `_ManualView`의 상태: 검색어/선택 항목 등을 관리합니다.
class _ManualViewState extends State<_ManualView> {
  final _searchController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _carbController = TextEditingController();
  final _proteinController = TextEditingController();
  final _fatController = TextEditingController();
  String _activeCategory = _manualCategories.first;
  ManualFood? _selectedFood;
  double _qty = 1.0;
  bool _isSaving = false;

  List<ManualFood> get _filtered {
    final query = _searchController.text.trim();
    if (query.isEmpty) return _manualFoods;
    return _manualFoods.where((food) => food.name.contains(query)).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _caloriesController.dispose();
    _carbController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  bool get _canSaveCustomFood {
    return _searchController.text.trim().isNotEmpty &&
        _readDouble(_caloriesController.text) != null &&
        !_isSaving;
  }

  double? _readDouble(String text) {
    final value = double.tryParse(text.trim());
    if (value == null || value < 0) return null;
    return value;
  }

  Future<void> _saveCustomFood() async {
    final foodName = _searchController.text.trim();
    final calories = _readDouble(_caloriesController.text);
    if (foodName.isEmpty || calories == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('음식명과 칼로리를 입력해주세요.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final result = await FoodService.saveFoodRecord(
      FoodRecordRequest(
        foodName: foodName,
        eatenDate: DateTime.now(),
        mealType: _defaultMealTypeForNow(),
        calories: calories,
        carbohydrate: _readDouble(_carbController.text),
        protein: _readDouble(_proteinController.text),
        fat: _readDouble(_fatController.text),
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message'] as String? ??
              (result['success'] == true
                  ? '식사 기록이 저장되었어요.'
                  : '식사 기록을 저장하지 못했어요.'),
        ),
      ),
    );

    if (result['success'] == true) {
      context.go('/');
    }
  }

  Future<void> _saveManualFood(ManualFood food) async {
    setState(() => _isSaving = true);
    final result = await FoodService.saveFoodRecord(
      FoodRecordRequest(
        foodId: food.id,
        foodName: food.name,
        eatenDate: DateTime.now(),
        mealType: _defaultMealTypeForNow(),
        calories: food.kcal * _qty,
        carbohydrate: food.carb * _qty,
        protein: food.protein * _qty,
        fat: food.fat * _qty,
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message'] as String? ??
              (result['success'] == true
                  ? '식사 기록이 저장되었어요.'
                  : '식사 기록을 저장하지 못했어요.'),
        ),
      ),
    );

    if (result['success'] == true) {
      context.go('/');
    }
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
                    Expanded(child: Text('직접 입력', style: AppTypography.h2)),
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
                Text('음식 이름을 검색하고 섭취량을 선택하세요.', style: AppTypography.bodyMuted),
                const SizedBox(height: AppSpacing.lg),
                _ModeSwitch(activeCamera: false, onCamera: widget.onCamera),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() => _selectedFood = null),
                  decoration: const InputDecoration(
                    hintText: '음식 이름 검색',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
              ),
              itemBuilder: (_, index) {
                final category = _manualCategories[index];
                final active = _activeCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: active,
                  onSelected: (_) => setState(() => _activeCategory = category),
                );
              },
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemCount: _manualCategories.length,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _filtered.isEmpty
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xxl,
                    ),
                    child: _CustomFoodInputCard(
                      foodName: _searchController.text.trim(),
                      caloriesController: _caloriesController,
                      carbController: _carbController,
                      proteinController: _proteinController,
                      fatController: _fatController,
                      isSaving: _isSaving,
                      canSave: _canSaveCustomFood,
                      onChanged: () => setState(() {}),
                      onSave: _saveCustomFood,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xxl,
                    ),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final food = _filtered[index];
                      final selected = _selectedFood?.id == food.id;
                      return _FoodSearchItem(
                        food: food,
                        selected: selected,
                        qty: _qty,
                        isSaving: _isSaving,
                        onSelect: () => setState(() {
                          _selectedFood = selected ? null : food;
                          _qty = 1.0;
                        }),
                        onQtyChange: (qty) => setState(() => _qty = qty),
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

class _CustomFoodInputCard extends StatelessWidget {
  final String foodName;
  final TextEditingController caloriesController;
  final TextEditingController carbController;
  final TextEditingController proteinController;
  final TextEditingController fatController;
  final bool isSaving;
  final bool canSave;
  final VoidCallback onChanged;
  final VoidCallback onSave;

  const _CustomFoodInputCard({
    required this.foodName,
    required this.caloriesController,
    required this.carbController,
    required this.proteinController,
    required this.fatController,
    required this.isSaving,
    required this.canSave,
    required this.onChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            foodName.isEmpty ? '직접 입력할 음식명' : foodName,
            style: AppTypography.title,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('음식 DB에 없어도 직접 기록할 수 있어요.', style: AppTypography.bodyMuted),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: caloriesController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: '칼로리',
              suffixText: 'kcal',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MacroInputField(
                  controller: carbController,
                  label: '탄수화물',
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MacroInputField(
                  controller: proteinController,
                  label: '단백질',
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MacroInputField(
                  controller: fatController,
                  label: '지방',
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: isSaving ? '저장 중...' : '직접 기록하기',
            fullWidth: true,
            enabled: canSave,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}

class _MacroInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  const _MacroInputField({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(labelText: label, suffixText: 'g'),
    );
  }
}

/// 수동 검색 결과 아이템 UI.
class _FoodSearchItem extends StatelessWidget {
  final ManualFood food;
  final bool selected;
  final double qty;
  final bool isSaving;
  final VoidCallback onSelect;
  final ValueChanged<double> onQtyChange;
  final VoidCallback onRecord;

  const _FoodSearchItem({
    required this.food,
    required this.selected,
    required this.qty,
    required this.isSaving,
    required this.onSelect,
    required this.onQtyChange,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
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
                      '${food.kcal} kcal · ${food.unit}',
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
                      Text('$qty', style: AppTypography.h2),
                      Text(food.unit, style: AppTypography.caption),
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
              label: isSaving
                  ? '저장 중...'
                  : '약 ${(food.kcal * qty).round()} kcal 기록',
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
