import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import '../config/api_config.dart';
import '../models/health_model.dart';
import '../models/device_model.dart';
import '../models/activity_model.dart';
import '../models/medication_model.dart';
import '../models/report_model.dart';
import '../models/appointment_model.dart';
import '../models/geofence_model.dart';
import '../models/analytics_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/medical_info_model.dart';
import '../models/emergency_event_model.dart';
import '../models/notification_model.dart';

class ApiService {
  final AuthService _authService;
  final Map<String, _CacheEntry> _cache = {};
  static const Duration _cacheDuration = Duration(seconds: 30);

  ApiService(this._authService);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'any_value', // Bypass ngrok landing page
        if (_authService.token != null) 'Authorization': 'Bearer ${_authService.token}',
      };

  Future<http.Response> get(String endpoint, {bool useCache = true}) async {
    if (useCache && _cache.containsKey(endpoint)) {
      final entry = _cache[endpoint]!;
      if (DateTime.now().isBefore(entry.expiry)) {
        return entry.response;
      }
      _cache.remove(endpoint);
    }

    try {
      _logRequest('GET', endpoint);
      final response = await http.get(Uri.parse(endpoint), headers: _headers).timeout(const Duration(seconds: 15));
      _logResponse('GET', endpoint, response);
      if (useCache && response.statusCode == 200) {
        _cache[endpoint] = _CacheEntry(response, DateTime.now().add(_cacheDuration));
      }
      return _handleResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<http.Response> post(String endpoint, dynamic body) async {
    try {
      _logRequest('POST', endpoint, body: body);
      final response = await http.post(
        Uri.parse(endpoint),
        headers: _headers,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));
      _logResponse('POST', endpoint, response);
      _cache.removeWhere((key, value) => key.contains(endpoint.split('/').last));
      return _handleResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<http.Response> put(String endpoint, dynamic body) async {
    try {
      final response = await http.put(
        Uri.parse(endpoint),
        headers: _headers,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));
      _cache.removeWhere((key, value) => key.contains(endpoint.split('/').last));
      return _handleResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<http.Response> delete(String endpoint) async {
    try {
      final response = await http.delete(Uri.parse(endpoint), headers: _headers).timeout(const Duration(seconds: 15));
      _cache.removeWhere((key, value) => key.contains(endpoint.split('/').last));
      return _handleResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  http.Response _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    } else if (response.statusCode == 401) {
      debugPrint('⚠️ 401 Unauthorized: Session expired. Logging out.');
      _authService.logout();
      throw Exception('Session expired. Please login again.');
    } else if (response.statusCode == 404) {
      debugPrint('ℹ️ 404 Not Found: ${response.request?.url}');
      // We return the response anyway, but the specific methods (getHealthData etc.) 
      // will need to check for 404 and return null/empty.
      return response;
    } else {
      final message = _extractErrorMessage(response);
      throw Exception(message);
    }
  }

  void _logRequest(String method, String url, {dynamic body}) {
    debugPrint('🚀 API REQUEST: [$method] $url');
    // debugPrint('Headers: $_headers');
    if (body != null) debugPrint('Body: ${json.encode(body)}');
  }

  void _logResponse(String method, String url, http.Response response) {
    debugPrint('📥 API RESPONSE: [$method] $url (${response.statusCode})');
    if (response.statusCode >= 400) {
      debugPrint('Error Body: ${response.body}');
    }
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final data = json.decode(response.body);
      return data['detail'] ?? data['message'] ?? 'An error occurred (${response.statusCode})';
    } catch (_) {
      return 'An error occurred (${response.statusCode})';
    }
  }

  Exception _handleError(dynamic e) {
    if (e is TimeoutException) {
      return Exception('Request timed out. Please check your connection.');
    }
    return Exception('Connection error. Please try again later.');
  }

  Future<HealthData?> getHealthData(int patientId) async {
    final response = await get('${ApiConfig.healthLatestEndpoint}/$patientId');
    if (response.statusCode == 200) {
      return HealthData.fromJson(json.decode(response.body));
    } else if (response.statusCode == 404) {
      return null;
    } else {
      throw Exception('Failed to load health data');
    }
  }

  Future<PatientDeviceInfo?> getDeviceInfo(int patientId) async {
    final response = await get('${ApiConfig.deviceInfoEndpoint}/$patientId');
    if (response.statusCode == 200) {
      return PatientDeviceInfo.fromJson(json.decode(response.body));
    } else if (response.statusCode == 404) {
      return null;
    } else {
      throw Exception('Failed to load device info');
    }
  }

  Future<Map<String, dynamic>> getPatient(int patientId) async {
    final response = await get('${ApiConfig.baseUrl}/api/patients/$patientId');
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load patient info');
    }
  }

  Future<ActivityHistory> getActivityHistory(int patientId) async {
    final response = await get('${ApiConfig.activityHistoryEndpoint}/$patientId');
    if (response.statusCode == 200) {
      return ActivityHistory.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load activity history');
    }
  }

  Future<bool> saveExercise(Map<String, dynamic> data) async {
    final response = await post(ApiConfig.exerciseEndpoint, data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> saveWater(Map<String, dynamic> data) async {
    final response = await post(ApiConfig.waterEndpoint, data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> saveSleep(Map<String, dynamic> data) async {
    final response = await post(ApiConfig.sleepEndpoint, data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<List<Medication>> getMedications(int patientId) async {
    final response = await get('${ApiConfig.medicationsEndpoint}/list/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => Medication.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load medications');
    }
  }

  Future<List<MedicationSchedule>> getTodaysSchedules(int patientId) async {
    final response = await get('${ApiConfig.medicationsEndpoint}/today/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => MedicationSchedule.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load today\'s schedules');
    }
  }

  Future<Map<String, dynamic>> getMedicationHistory(int patientId) async {
    final response = await get('${ApiConfig.medicationsEndpoint}/history/$patientId');
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load medication history');
    }
  }

  Future<bool> saveMedication(Map<String, dynamic> data) async {
    final response = await post('${ApiConfig.medicationsEndpoint}/add', data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> updateMedication(int medicationId, Map<String, dynamic> data) async {
    final response = await put('${ApiConfig.medicationsEndpoint}/update/$medicationId', data);
    return response.statusCode == 200;
  }

  Future<bool> takeMedication(int scheduleId) async {
    final response = await put('${ApiConfig.medicationsEndpoint}/take/$scheduleId', {});
    return response.statusCode == 200;
  }

  Future<bool> skipMedication(int scheduleId) async {
    final response = await put('${ApiConfig.medicationsEndpoint}/skip/$scheduleId', {});
    return response.statusCode == 200;
  }

  Future<bool> deleteMedication(int medicationId) async {
    final response = await delete('${ApiConfig.medicationsEndpoint}/delete/$medicationId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  Future<List<HealthReport>> getReports(int patientId) async {
    final response = await get('${ApiConfig.reportsEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => HealthReport.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load reports');
    }
  }

  Future<bool> generateReport(int patientId) async {
    final response = await post('${ApiConfig.generateReportsEndpoint}/$patientId', {});
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> uploadReport(String filePath, Map<String, String> fields) async {
    var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.uploadReportsEndpoint));
    request.headers.addAll(_headers);
    
    // Convert frontend keys to backend keys
    final backendFields = {
      'patient_id': fields['patient_id'] ?? '',
      'report_title': fields['title'] ?? '',
      'healthcare_provider': fields['provider'] ?? '',
      'category': fields['category'] ?? 'OTHER',
      'report_type': fields['category']?.toUpperCase() ?? 'OTHER',
    };
    
    request.fields.addAll(backendFields);
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    
    var response = await request.send();
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<List<Appointment>> getAppointments(int patientId) async {
    final response = await get('${ApiConfig.appointmentsUpcomingEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => Appointment.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load appointments');
    }
  }

  Future<List<Appointment>> getAppointmentHistory(int patientId) async {
    final response = await get('${ApiConfig.appointmentsHistoryEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => Appointment.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load appointment history');
    }
  }

  Future<bool> bookAppointment(Map<String, dynamic> data) async {
    // Map frontend keys to backend keys
    final backendData = {
      'patient_id': data['patient_id'],
      'doctor_name': data['doctor_name'],
      'doctor_specialty': data['specialty'],
      'appointment_date': data['date'] != null ? (data['date'] as String).split('T').first : null,
      'appointment_time': data['time'], // Assuming HH:MM:SS from frontend or similar
      'consultation_type': data['type']?.toUpperCase() ?? 'IN_PERSON',
      'location': data['location'],
      'notes': data['status'], // Or use a notes field if available
    };
    
    final response = await post(ApiConfig.appointmentsBookEndpoint, backendData);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> updateAppointment(int appointmentId, Map<String, dynamic> data) async {
    final backendData = {
      'appointment_date': data['date'] != null ? (data['date'] as String).split('T').first : null,
      'appointment_time': data['time'],
    };
    final response = await put('${ApiConfig.appointmentsRescheduleEndpoint}/$appointmentId', backendData);
    return response.statusCode == 200;
  }

  Future<bool> syncDeviceData(int patientId) async {
    final response = await post('${ApiConfig.syncDeviceEndpoint}/$patientId', {});
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<List<GeofenceZone>> getGeofenceZones(int patientId) async {
    final response = await get('${ApiConfig.geofenceEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => GeofenceZone.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load geofence zones');
    }
  }

  Future<bool> saveGeofenceZone(Map<String, dynamic> data) async {
    final response = await post('${ApiConfig.geofenceEndpoint}/create', data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> updateGeofenceZone(int zoneId, Map<String, dynamic> data) async {
    final response = await put('${ApiConfig.geofenceEndpoint}/update/$zoneId', data);
    return response.statusCode == 200;
  }

  Future<bool> deleteGeofenceZone(int zoneId) async {
    final response = await delete('${ApiConfig.geofenceEndpoint}/delete/$zoneId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  Future<HeartRateAnalytics> getHeartRateAnalytics(int patientId, String range) async {
    final response = await get('${ApiConfig.analyticsHeartRateEndpoint}/$patientId?range=$range');
    if (response.statusCode == 200) {
      return HeartRateAnalytics.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load heart rate analytics');
    }
  }

  Future<TemperatureAnalytics> getTemperatureAnalytics(int patientId, String range) async {
    final response = await get('${ApiConfig.analyticsTemperatureEndpoint}/$patientId?range=$range');
    if (response.statusCode == 200) {
      return TemperatureAnalytics.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load temperature analytics');
    }
  }

  Future<ActivityAnalytics> getActivityAnalytics(int patientId, String range) async {
    final response = await get('${ApiConfig.analyticsActivityEndpoint}/$patientId?range=$range');
    if (response.statusCode == 200) {
      return ActivityAnalytics.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load activity analytics');
    }
  }

  Future<List<EmergencyContact>> getEmergencyContacts(int patientId) async {
    final response = await get('${ApiConfig.emergencyContactEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => EmergencyContact.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load emergency contacts');
    }
  }

  Future<bool> addEmergencyContact(Map<String, dynamic> data) async {
    final response = await post('${ApiConfig.emergencyContactEndpoint}/add', data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<bool> updateEmergencyContact(int contactId, Map<String, dynamic> data) async {
    final response = await put('${ApiConfig.emergencyContactEndpoint}/$contactId', data);
    return response.statusCode == 200;
  }

  Future<bool> deleteEmergencyContact(int contactId) async {
    final response = await delete('${ApiConfig.emergencyContactEndpoint}/$contactId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  Future<List<EmergencyEvent>> getActiveEmergencies(int patientId) async {
    final response = await get('${ApiConfig.emergencyContactEndpoint}/active/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => EmergencyEvent.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load active emergencies');
    }
  }

  Future<bool> cancelEmergencyAlert(int patientId) async {
    final response = await post('${ApiConfig.emergencyContactEndpoint}/cancel-alert/$patientId', {});
    return response.statusCode == 200;
  }

  Future<bool> updateEmergencySettings(int patientId, int delay) async {
    final response = await put('${ApiConfig.emergencyContactEndpoint}/settings/$patientId', {'delay': delay});
    return response.statusCode == 200;
  }

  Future<MedicalInfo> getMedicalInfo(int patientId) async {
    final response = await get('${ApiConfig.emergencyMedicalInfoEndpoint}/$patientId');
    if (response.statusCode == 200) {
      return MedicalInfo.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load medical info');
    }
  }

  Future<bool> saveMedicalInfo(Map<String, dynamic> data) async {
    final response = await post(ApiConfig.emergencyMedicalInfoEndpoint, data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<List<NotificationModel>> getAlerts(int patientId) async {
    final response = await get('${ApiConfig.alertsEndpoint}/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => NotificationModel.fromJson(e)).toList();
    } else if (response.statusCode == 404) {
      return [];
    } else {
      throw Exception('Failed to load alerts');
    }
  }

  Future<List<NotificationModel>> getAiRisks(int patientId) async {
    final response = await get('${ApiConfig.baseUrl}/api/ai/risks/$patientId');
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => NotificationModel.fromJson({
        ...e,
        'alert_type': e['risk_type'],
        'alert_message': e['message'],
        'is_ai_risk': true,
      })).toList();
    } else {
      throw Exception('Failed to load AI risks');
    }
  }

  Future<bool> resolveAiRisk(int riskId) async {
    final response = await put('${ApiConfig.baseUrl}/api/ai/resolve/$riskId', {});
    return response.statusCode == 200;
  }

  Future<bool> markAlertAsRead(int alertId) async {
    final response = await put('${ApiConfig.alertsEndpoint}/read/$alertId', {});
    return response.statusCode == 200;
  }

  Future<bool> clearAlerts(int patientId) async {
    final response = await delete('${ApiConfig.alertsEndpoint}/$patientId');
    return response.statusCode == 200 || response.statusCode == 204;
  }
}

class _CacheEntry {
  final http.Response response;
  final DateTime expiry;
  _CacheEntry(this.response, this.expiry);
}