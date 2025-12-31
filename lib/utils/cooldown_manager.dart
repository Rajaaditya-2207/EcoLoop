import 'package:shared_preferences/shared_preferences.dart';

/// Manages 1-minute cooldown between scans (G3: Anti-Farming)
class CooldownManager {
  static const int cooldownSeconds = 60;
  static const String _lastScanKey = 'last_scan_timestamp';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Check if cooldown is active
  Future<bool> isCooldownActive() async {
    await init();
    final lastScan = _prefs?.getInt(_lastScanKey);
    if (lastScan == null) return false;

    final elapsed = DateTime.now().millisecondsSinceEpoch - lastScan;
    return elapsed < (cooldownSeconds * 1000);
  }

  /// Get remaining cooldown time in seconds
  Future<int> getRemainingCooldown() async {
    await init();
    final lastScan = _prefs?.getInt(_lastScanKey);
    if (lastScan == null) return 0;

    final elapsed = DateTime.now().millisecondsSinceEpoch - lastScan;
    final remaining = (cooldownSeconds * 1000) - elapsed;

    if (remaining <= 0) return 0;
    return (remaining / 1000).ceil();
  }

  /// Record a scan (start cooldown)
  Future<void> recordScan() async {
    await init();
    await _prefs?.setInt(_lastScanKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Reset cooldown (for testing)
  Future<void> resetCooldown() async {
    await init();
    await _prefs?.remove(_lastScanKey);
  }

  /// Stream of remaining seconds (for UI countdown)
  Stream<int> get cooldownStream async* {
    while (true) {
      final remaining = await getRemainingCooldown();
      yield remaining;
      if (remaining <= 0) break;
      await Future.delayed(const Duration(seconds: 1));
    }
  }
}
