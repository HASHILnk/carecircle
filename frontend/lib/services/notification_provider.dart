import 'dart:async';
import 'package:flutter/material.dart';
import 'api_service.dart';
import 'notification_service.dart';
import '../models/notification_model.dart';

class NotificationProvider with ChangeNotifier {
  final ApiService _apiService;
  final int _patientId;
  final NotificationService _notificationService = NotificationService();

  List<NotificationModel> _notifications = [];
  List<NotificationModel> _aiRisks = [];
  bool _isLoading = false;
  String? _error;
  Timer? _pollingTimer;
  Timer? _aiPollingTimer;
  bool _isDisposed = false;

  NotificationProvider(this._apiService, this._patientId) {
    _startPolling();
    _startAiPolling();
  }

  List<NotificationModel> get notifications => _notifications;
  List<NotificationModel> get aiRisks => _aiRisks;
  int get unreadCount => _notifications.where((n) => !n.isRead).length + _aiRisks.length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) => fetchNotifications(isRefresh: true));
  }

  void _startAiPolling() {
    _aiPollingTimer = Timer.periodic(const Duration(seconds: 10), (_) => fetchAiRisks(isRefresh: true));
  }

  @override
  void dispose() {
    _isDisposed = true;
    _pollingTimer?.cancel();
    _aiPollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchNotifications({bool isRefresh = false}) async {
    if (!isRefresh) {
      _isLoading = true;
      _error = null;
      if (!_isDisposed) notifyListeners();
    }

    try {
      final newNotifications = await _apiService.getAlerts(_patientId);
      
      // Check for new critical alerts to show local notifications
      if (_notifications.isNotEmpty) {
        for (var alert in newNotifications) {
          if (!_notifications.any((n) => n.id == alert.id)) {
            _triggerLocalNotification(alert);
          }
        }
      }

      _notifications = newNotifications;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchAiRisks({bool isRefresh = false}) async {
    try {
      final newRisks = await _apiService.getAiRisks(_patientId);
      
      // Check for new critical AI risks
      if (_aiRisks.isNotEmpty) {
        for (var risk in newRisks) {
          if (!_aiRisks.any((r) => r.id == risk.id)) {
            _triggerLocalNotification(risk);
          }
        }
      }

      _aiRisks = newRisks;
    } catch (e) {
      debugPrint('AI Risk Fetch Error: $e');
    } finally {
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  void _triggerLocalNotification(NotificationModel alert) {
    // Only trigger for specific types as requested
    if (['FALL_ALERT', 'FALL_DETECTED', 'EMERGENCY_ALERT', 'LOW_BATTERY', 'DEVICE_DISCONNECTED', 'MEDICATION_REMINDER'].contains(alert.type)) {
      _notificationService.scheduleMedicationReminder( 
        id: alert.id,
        title: alert.title,
        body: alert.message,
        scheduledTime: DateTime.now().add(const Duration(seconds: 1)), // Show practically immediately
      );
    }
  }

  Future<bool> markAsRead(int alertId) async {
    try {
      final success = await _apiService.markAlertAsRead(alertId);
      if (success) {
        await fetchNotifications(isRefresh: true);
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      if (!_isDisposed) notifyListeners();
      return false;
    }
  }

  Future<bool> clearAll() async {
    try {
      _isLoading = true;
      if (!_isDisposed) notifyListeners();
      final success = await _apiService.clearAlerts(_patientId);
      if (success) {
        _notifications = [];
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> resolveAiRisk(int riskId) async {
    try {
      final success = await _apiService.resolveAiRisk(riskId);
      if (success) {
        await fetchAiRisks(isRefresh: true);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('AI Risk Resolution Error: $e');
      return false;
    }
  }
}
