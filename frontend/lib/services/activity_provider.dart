import 'package:flutter/material.dart';
import 'api_service.dart';
import '../models/activity_model.dart';

class ActivityProvider extends ChangeNotifier {
  final ApiService _apiService;
  final int _patientId;

  ActivityHistory? _activityHistory;
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;

  ActivityProvider(this._apiService, this._patientId);

  ActivityHistory? get activityHistory => _activityHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // Goals (Dynamic or Hardcoded)
  double get stepGoal => 6000.0;
  double get waterGoal => 2000.0;
  double get exerciseGoal => 30.0;
  double get sleepGoal => 480.0; // 8 hours in minutes

  // Progress Percentages
  double get stepProgress => ((_activityHistory?.summary.totalSteps ?? 0) / stepGoal).clamp(0.0, 1.0);
  double get waterProgress => ((_activityHistory?.summary.totalWater ?? 0) / waterGoal).clamp(0.0, 1.0);
  double get exerciseProgress => ((_activityHistory?.summary.totalExerciseMinutes ?? 0) / exerciseGoal).clamp(0.0, 1.0);
  
  double get sleepProgress {
    final durationStr = _activityHistory?.summary.lastSleepDuration ?? '0h 0m';
    try {
      final parts = durationStr.split(' ');
      final hours = int.parse(parts[0].replaceAll('h', ''));
      final minutes = int.parse(parts[1].replaceAll('m', ''));
      final totalMinutes = (hours * 60) + minutes;
      return (totalMinutes / sleepGoal).clamp(0.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  Future<void> fetchActivityHistory({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      _activityHistory = await _apiService.getActivityHistory(_patientId);
      _isLoading = false;
      _error = null;
    } finally {
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  Future<bool> addWater(String type, int quantity) async {
    try {
      final success = await _apiService.saveWater({
        'patient_id': _patientId,
        'type': type,
        'quantity': quantity,
        'timestamp': DateTime.now().toIso8601String(),
      });
      if (success) {
        await fetchActivityHistory(silent: true);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      if (!_isDisposed) notifyListeners();
    }
    return false;
  }

  Future<bool> addExercise(String name, String type, int duration, int calories, String intensity) async {
    try {
      final success = await _apiService.saveExercise({
        'patient_id': _patientId,
        'name': name,
        'type': type,
        'duration': duration,
        'calories': calories,
        'intensity': intensity,
        'timestamp': DateTime.now().toIso8601String(),
      });
      if (success) {
        await fetchActivityHistory(silent: true);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      if (!_isDisposed) notifyListeners();
    }
    return false;
  }

  Future<bool> addSleep(DateTime bedtime, DateTime wakeUp, String quality) async {
    try {
      final success = await _apiService.saveSleep({
        'patient_id': _patientId,
        'bedtime': bedtime.toIso8601String(),
        'wake_up': wakeUp.toIso8601String(),
        'quality': quality,
      });
      if (success) {
        await fetchActivityHistory(silent: true);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      if (!_isDisposed) notifyListeners();
    }
    return false;
  }
}
