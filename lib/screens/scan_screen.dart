import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/gemini_vision_service.dart';
import '../services/firestore_service.dart';
import '../services/local_image_storage.dart';
import '../services/achievements_service.dart';
import '../utils/cooldown_manager.dart';
import '../utils/image_compressor.dart';
import '../utils/limits_manager.dart';
import '../models/user_profile.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isCooldownActive = false;
  int _cooldownRemaining = 0;
  String? _errorMessage;

  final CooldownManager _cooldownManager = CooldownManager();
  final FirestoreService _firestoreService = FirestoreService();
  final LocalImageStorage _imageStorage = LocalImageStorage();
  GeminiVisionService? _geminiService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _initializeServices();
    _checkCooldown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() => _errorMessage = 'No cameras available');
        return;
      }

      _cameraController = CameraController(
        _cameras!.first,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      
      if (mounted) {
        setState(() => _isInitialized = true);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to initialize camera: $e');
    }
  }

  void _initializeServices() {
    try {
      _geminiService = GeminiVisionService();
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    }
  }

  Future<void> _checkCooldown() async {
    final isActive = await _cooldownManager.isCooldownActive();
    if (isActive) {
      setState(() => _isCooldownActive = true);
      _startCooldownTimer();
    }
  }

  void _startCooldownTimer() async {
    await for (final remaining in _cooldownManager.cooldownStream) {
      if (mounted) {
        setState(() {
          _cooldownRemaining = remaining;
          _isCooldownActive = remaining > 0;
        });
      }
    }
  }

  Future<void> _captureAndAnalyze() async {
    if (_isProcessing || _isCooldownActive || _cameraController == null) return;
    if (_geminiService == null) {
      _showSnackBar('Gemini API not configured', isError: true);
      return;
    }

    // Check daily limits
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showSnackBar('Please sign in first', isError: true);
      return;
    }

    final profile = await _firestoreService.getUserProfile(uid);
    if (profile != null) {
      final limitStatus = LimitsManager.checkLimits(profile);
      if (!limitStatus.isAllowed) {
        _showSnackBar(limitStatus.message ?? 'Daily limit reached', isError: true);
        return;
      }
    }

    setState(() => _isProcessing = true);

    try {
      // Capture image
      final XFile image = await _cameraController!.takePicture();
      final Uint8List imageBytes = await image.readAsBytes();

      // Compress image
      final compressedBytes = await ImageCompressor.compress(imageBytes);

      // Check for duplicate image using local storage comparison
      final isDuplicate = await _imageStorage.isDuplicate(compressedBytes);
      if (isDuplicate) {
        _showSnackBar(
          '🚫 Duplicate image detected! Please scan a new item.',
          isError: true,
        );
        setState(() => _isProcessing = false);
        return;
      }

      // Analyze with Gemini
      final result = await _geminiService!.analyzeWasteImage(compressedBytes);

      if (result.isError) {
        String errorMsg;
        if (result.error == 'NON_WASTE_DETECTED') {
          errorMsg = '🚫 No recyclable waste detected. Try again with recyclable items!';
        } else if (result.error == 'INVALID_IMAGE_NOT_LIVE_ACTION') {
          errorMsg = '📸 Please show a LIVE action: hand throwing waste into a bin!';
        } else {
          errorMsg = result.error ?? 'Analysis failed';
        }
        
        _showSnackBar(errorMsg, isError: true);
        setState(() => _isProcessing = false);
        return;
      }

      // Save image locally for future comparison
      await _imageStorage.saveImage(compressedBytes);

      // Record scan in Firestore (no imageHash needed anymore)
      final txResult = await _firestoreService.recordScan(
        uid: uid,
        scanResult: result,
        imageHash: '', // Empty hash since we're using local storage
      );

      if (!txResult.success) {
        _showSnackBar(txResult.error ?? 'Failed to record scan', isError: true);
        setState(() => _isProcessing = false);
        return;
      }

      // Start cooldown
      await _cooldownManager.recordScan();
      _startCooldownTimer();

      // Check and award achievements
      final updatedProfile = await _firestoreService.getUserProfile(uid);
      if (updatedProfile != null) {
        final achievementsService = AchievementsService();
        final achievements = await achievementsService.checkAndAwardAchievements(
          userId: uid,
          profile: updatedProfile,
        );
        
        // Show achievement notification if any were awarded
        if (achievements.isNotEmpty && mounted) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (!mounted) return;
            for (final achievement in achievements) {
              _showSnackBar('🏆 Achievement Unlocked: ${achievement.title}!', isError: false);
            }
          });
        }
      }

      // Show success dialog
      if (mounted) {
        _showSuccessDialog(
          pointsAwarded: txResult.pointsAwarded,
          itemsScanned: txResult.itemsScanned,
          funFact: result.funFact,
          campusTip: result.campusTip,
          wasCapped: txResult.wasCapped,
        );
      }
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog({
    required int pointsAwarded,
    required int itemsScanned,
    required String funFact,
    required String campusTip,
    required bool wasCapped,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success Animation
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              builder: (context, value, child) => Transform.scale(
                scale: value,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Points Earned
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: pointsAwarded),
              duration: const Duration(milliseconds: 800),
              builder: (context, value, child) => Text(
                '+$value',
                style: GoogleFonts.outfit(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ),
            Text(
              'points earned!',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: colorScheme.onSurface.withOpacity(0.7),
              ),
            ),

            if (wasCapped) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Points capped for fair play',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Items scanned
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.recycling_rounded, color: colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  '$itemsScanned item${itemsScanned > 1 ? 's' : ''} recycled',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Fun Fact
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb_rounded, 
                           size: 18, color: colorScheme.secondary),
                      const SizedBox(width: 8),
                      Text(
                        'Fun Fact',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    funFact,
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Campus Tip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, 
                           size: 18, color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Campus Tip',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    campusTip,
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Awesome!',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Scan Waste',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          // Daily limits indicator
          StreamBuilder<UserProfile?>(
            stream: _firestoreService.userProfileStream(
              FirebaseAuth.instance.currentUser?.uid ?? '',
            ),
            builder: (context, snapshot) {
              final profile = snapshot.data;
              if (profile == null) return const SizedBox();
              
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    LimitsManager.formatLimitsDisplay(profile),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _errorMessage != null
          ? _buildErrorView(colorScheme)
          : _buildCameraView(colorScheme),
    );
  }

  Widget _buildErrorView(ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Setup Required',
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => _errorMessage = null);
                _initializeCamera();
                _initializeServices();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView(ColorScheme colorScheme) {
    if (!_isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        // Camera Preview
        Positioned.fill(
          child: ClipRRect(
            child: CameraPreview(_cameraController!),
          ),
        ),

        // Scan Frame Overlay
        Center(
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              border: Border.all(
                color: _isProcessing
                    ? colorScheme.secondary
                    : Colors.white.withOpacity(0.8),
                width: 3,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: _isProcessing
                ? Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                : null,
          ),
        ),

        // Bottom Controls
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.7),
                ],
              ),
            ),
            child: Column(
              children: [
                // Instructions
                Text(
                  _isCooldownActive
                      ? 'Wait $_cooldownRemaining seconds...'
                      : 'Point camera at recyclable waste',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),

                // Capture Button
                GestureDetector(
                  onTap: (_isProcessing || _isCooldownActive)
                      ? null
                      : _captureAndAnalyze,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isCooldownActive
                          ? Colors.grey
                          : colorScheme.primary,
                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: _isProcessing
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          )
                        : Icon(
                            _isCooldownActive
                                ? Icons.hourglass_top_rounded
                                : Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
