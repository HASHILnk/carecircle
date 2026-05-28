import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'api_service.dart';
import '../models/emergency_contact_model.dart';
import '../models/medical_info_model.dart';
import '../models/emergency_event_model.dart';
import 'dart:async';

class EmergencyProvider with ChangeNotifier {
  final ApiService _apiService;
  final int _patientId;

  List<EmergencyContact> _contacts = [];
  List<EmergencyEvent> _activeEvents = [];
  MedicalInfo? _medicalInfo;
  int _emergencyDelay = 30;
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;
  Timer? _pollingTimer;
  final Set<int> _triggeredEscalations = {}; // Track events that already triggered a call/SMS

  EmergencyProvider(this._apiService, this._patientId) {
    _startPolling();
  }

  void _startPolling() {
    // Poll for active emergencies every 5 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) => fetchActiveEvents());
  }

  List<EmergencyContact> get contacts => _contacts;
  List<EmergencyEvent> get activeEvents => _activeEvents;
  MedicalInfo? get medicalInfo => _medicalInfo;
  int get emergencyDelay => _emergencyDelay;
  bool get isLoading => _isLoading;
  String? get error => _error;

  @override
  void dispose() {
    _isDisposed = true;
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchContacts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _contacts = await _apiService.getEmergencyContacts(_patientId);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addContact(EmergencyContact contact) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = contact.toJson();
      data['patient_id'] = _patientId;
      final success = await _apiService.addEmergencyContact(data);
      if (success) {
        await fetchContacts();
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

  Future<bool> updateContact(int contactId, EmergencyContact contact) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = contact.toJson();
      data['patient_id'] = _patientId;
      final success = await _apiService.updateEmergencyContact(contactId, data);
      if (success) {
        await fetchContacts();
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

  Future<bool> deleteContact(int contactId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _apiService.deleteEmergencyContact(contactId);
      if (success) {
        await fetchContacts();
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

  Future<void> fetchMedicalInfo() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _medicalInfo = await _apiService.getMedicalInfo(_patientId);
    } catch (e) {
      _error = e.toString();
      // If none exists yet, we don't necessarily treat it as an error for UI
      if (e.toString().contains('404')) {
        _medicalInfo = null;
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> saveMedicalInfo(MedicalInfo info) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _apiService.saveMedicalInfo(info.toJson());
      if (success) {
        await fetchMedicalInfo();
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

  Future<void> updateEmergencyDelay(int delay) async {
    _emergencyDelay = delay;
    if (!_isDisposed) notifyListeners();
    try {
      await _apiService.updateEmergencySettings(_patientId, delay);
    } catch (e) {
      _error = e.toString();
    }
  }

  Future<void> fetchSettings() async {
    try {
      final patient = await _apiService.getPatient(_patientId);
      if (patient.containsKey('emergency_delay')) {
        _emergencyDelay = patient['emergency_delay'] ?? 30;
        if (!_isDisposed) notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
    }
  }

  Future<bool> cancelAlert() async {
    try {
      final result = await _apiService.cancelEmergencyAlert(_patientId);
      if (result) {
        await fetchActiveEvents();
      }
      return result;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<void> fetchActiveEvents() async {
    try {
      _activeEvents = await _apiService.getActiveEmergencies(_patientId);
      if (!_isDisposed) notifyListeners();
    } catch (e, stack) {
      debugPrint('🚨 Error fetching active events: $e');
      debugPrint('Stacktrace: $stack');
    }
  }

  Future<void> autoEscalate(EmergencyEvent event) async {
    if (_triggeredEscalations.contains(event.id)) return;
    _triggeredEscalations.add(event.id);
    debugPrint('🚀 AUTO-ESCALATING Emergency Event ${event.id}');
    await callPrimaryContact();
  }

  Future<void> callPrimaryContact() async {
    try {
      // 1. Fetch Contacts if not loaded
      if (_contacts.isEmpty) await fetchContacts();
      
      if (_contacts.isEmpty) {
        debugPrint('⚠️ No emergency contacts found. Falling back to 108.');
        _makePhoneCall('108');
        return;
      }

      // 2. Find Primary
      final primary = _contacts.firstWhere((c) => c.isPrimary, orElse: () => _contacts.first);
      final phone = primary.phoneNumber;
      
      debugPrint('📞 Calling Primary Contact: $phone (${primary.name})');

      // 3. Trigger Call
      await _makePhoneCall(phone);

      // 4. Trigger SMS with a delay
      final message = "URGENT: CareCircle emergency alert. No confirmation received from patient. Please check immediately.";
      await Future.delayed(const Duration(seconds: 2));
      await _makeSms(phone, message);
      
    } catch (e) {
      debugPrint('❌ Error calling primary contact: $e');
      _makePhoneCall('108'); // Absolute last resort
    }
  }

  Future<void> _makePhoneCall(String number) async {
    // This bypasses the dialer and starts calling immediately
    await FlutterPhoneDirectCaller.callNumber(number);
  }

  Future<void> _makeSms(String number, String message) async {
    final Uri smsUri = Uri.parse('sms:$number?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }

  Future<void> triggerTestEmergency() async {
    debugPrint('🧪 TRIGGERING TEST EMERGENCY');
    final testEvent = EmergencyEvent(
      id: 9999,
      patientId: _patientId,
      alertId: 0,
      status: 'PENDING',
      responseReceived: false,
      countdownSeconds: 30,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(seconds: 30)),
    );
    
    _activeEvents = [testEvent];
    notifyListeners();
    
    // Simulate escalation after 30 seconds if not cancelled
    Timer(const Duration(seconds: 30), () {
      if (_activeEvents.any((e) => e.id == 9999 && e.status == 'PENDING')) {
        final escalatedEvent = EmergencyEvent(
          id: 9999,
          patientId: _patientId,
          alertId: 0,
          status: 'ESCALATED',
          responseReceived: false,
          countdownSeconds: 30,
          createdAt: testEvent.createdAt,
          expiresAt: testEvent.expiresAt,
        );
        _activeEvents = [escalatedEvent];
        notifyListeners();
      }
    });
  }
}
