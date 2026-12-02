import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/feedback_panel.dart';
import '../widgets/skeleton_painter.dart';

class CameraScreen extends StatefulWidget {
  final Exercise exercise;
  const CameraScreen({super.key, required this.exercise});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _ctrl;
  Timer? _captureTimer;

  bool _isAnalyzing = false;
  bool _isActive = false;

  AnalysisResponse? _lastResult;

  int _repCount = 0;
  double? _lastRepAngle;
  bool _repGoingDown = false;

  static const int _captureMs = 1200;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _captureTimer?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _captureTimer?.cancel();
      _ctrl?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    final cam = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _ctrl = CameraController(
      cam,
      ResolutionPreset.low,
      enableAudio: false,
    );

    await _ctrl!.initialize();

    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    if (_ctrl == null || !_ctrl!.value.isInitialized) return;

    setState(() {
      _isActive = true;
      _repCount = 0;
      _lastResult = null;
    });

    _captureTimer?.cancel();

    _captureTimer = Timer.periodic(
      const Duration(milliseconds: _captureMs),
      (_) async {
        if (!_isActive) return;
        if (_isAnalyzing) return;
        if (_ctrl == null || !_ctrl!.value.isInitialized) return;
        if (_ctrl!.value.isTakingPicture) return;

        _isAnalyzing = true;

        try {
          final file = await _ctrl!.takePicture();
          final bytes = await file.readAsBytes();

          final result = await ApiService.analyzeFrame(
            exerciseId: widget.exercise.id,
            frameBytes: bytes,
          );

          _updateReps(result.repAngle);

          if (mounted && _isActive) {
            setState(() {
              _lastResult = result;
            });
          }
        } catch (e) {
          debugPrint('Capture error: $e');
        } finally {
          _isAnalyzing = false;
        }
      },
    );
  }

  void _stop() {
    _captureTimer?.cancel();
    _captureTimer = null;

    setState(() {
      _isActive = false;
      _lastResult = null;
    });
  }

  void _updateReps(double? angle) {
    if (angle == null) return;

    _lastRepAngle ??= angle;

    if (!_repGoingDown && angle < 80) {
      _repGoingDown = true;
    } else if (_repGoingDown && angle > 140) {
      _repGoingDown = false;
      if (mounted) {
        setState(() {
          _repCount++;
        });
      }
    }

    _lastRepAngle = angle;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildCamera(),

          if (_lastResult?.landmarks != null && _lastResult!.ruleResults != null)
            Positioned.fill(
              child: CustomPaint(
                painter: SkeletonPainter(
                  landmarks: _lastResult!.landmarks!,
                  ruleResults: _lastResult!.ruleResults!,
                ),
              ),
            ),

          Positioned(top: 0, left: 0, right: 0, child: _buildTopBar()),

          if (_isActive) Positioned(top: 80, right: 12, child: _buildLegend()),

          if (!_isActive) Center(child: _buildReadyCard()),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_lastResult != null)
                  FeedbackPanel(
                    postureCorrect: _lastResult!.postureCorrect,
                    feedback: _lastResult!.feedback,
                    ruleResults: _lastResult!.ruleResults ?? [],
                    repCount: _repCount,
                  ),
                _buildControlBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCamera() {
    if (_ctrl == null || !_ctrl!.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryBlue),
        ),
      );
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _ctrl!.value.previewSize!.height,
          height: _ctrl!.value.previewSize!.width,
          child: CameraPreview(_ctrl!),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 8,
        12,
        12,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              _stop();
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.cardColor.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.textWhite,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.exercise.exerciseName,
                  style: const TextStyle(
                    color: AppTheme.textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${widget.exercise.exerciseCode} · ${widget.exercise.bodyPart}',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _isActive
                  ? AppTheme.successGreen.withValues(alpha: 0.15)
                  : AppTheme.cardColor.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isActive
                    ? AppTheme.successGreen.withValues(alpha: 0.5)
                    : AppTheme.borderColor,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isActive ? AppTheme.successGreen : AppTheme.textGrey,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _isActive ? 'LIVE' : 'OFF',
                  style: TextStyle(
                    color: _isActive ? AppTheme.successGreen : AppTheme.textGrey,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.borderColor.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _legendItem(AppTheme.successGreen, 'Correct'),
          const SizedBox(height: 5),
          _legendItem(AppTheme.errorRed, 'Incorrect'),
          const SizedBox(height: 5),
          _legendItem(AppTheme.primaryBlue, 'Neutral'),
          const SizedBox(height: 8),
          const Text(
            '◑  = angle arc',
            style: TextStyle(color: AppTheme.textGrey, fontSize: 9),
          ),
          const Text(
            '●  = joint vertex',
            style: TextStyle(color: AppTheme.textGrey, fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) => Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: AppTheme.textWhite, fontSize: 10),
          ),
        ],
      );

  Widget _buildReadyCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(
        color: AppTheme.bgColor.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.sports_gymnastics,
            color: AppTheme.primaryBlue,
            size: 44,
          ),
          const SizedBox(height: 10),
          Text(
            widget.exercise.exerciseName,
            style: const TextStyle(
              color: AppTheme.textWhite,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.exercise.description,
            style: const TextStyle(color: AppTheme.textGrey, fontSize: 12),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          const Text(
            'Stand in frame · Tap ▶ to start',
            style: TextStyle(
              color: AppTheme.primaryBlue,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      color: AppTheme.cardColor.withValues(alpha: 0.95),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'REPS',
                  style: TextStyle(
                    color: AppTheme.textGrey,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '$_repCount',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          GestureDetector(
            onTap: _isActive ? _stop : _start,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isActive ? AppTheme.errorRed : AppTheme.primaryBlue,
                boxShadow: [
                  BoxShadow(
                    color: (_isActive ? AppTheme.errorRed : AppTheme.primaryBlue)
                        .withValues(alpha: 0.45),
                    blurRadius: 20,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(
                _isActive ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),

          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _repCount = 0;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: AppTheme.textGrey,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}