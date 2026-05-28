import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService with ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  User? _currentUser;
  String? _token;
  bool _isLoading = false;

  User? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      debugPrint('🔐 Attempting login for $email');
      final response = await http.post(
        Uri.parse(ApiConfig.loginEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      debugPrint('📥 Login Response: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['access_token'];
        
        if (_token != null) {
          await _storage.write(key: 'token', value: _token!);
          debugPrint('✅ Token stored securely');
        }
        
        _currentUser = User.fromJson(data);
        
        if (_currentUser != null) {
          await _storage.write(key: 'user_name', value: _currentUser!.name);
          if (_currentUser!.patientName != null) {
            await _storage.write(key: 'patient_name', value: _currentUser!.patientName!);
          }
          await _storage.write(key: 'patient_id', value: _currentUser!.patientId.toString());
        }
        
        // Start Background Monitoring Service
        try {
          await FlutterBackgroundService().startService();
          debugPrint('📡 Background Service Started');
        } catch (e) {
          debugPrint('❌ Error starting background service: $e');
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        debugPrint('❌ Login failed: ${response.body}');
      }
    } catch (e) {
      debugPrint('🔥 Login error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String patientName,
    required int patientAge,
    required String patientGender,
    required String medicalCondition,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.registerEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'full_name': name,
          'phone_number': phone,
          'patient_name': patientName,
          'patient_age': patientAge,
          'patient_gender': patientGender,
          'medical_condition': medicalCondition,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Register error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    
    // Stop Background Monitoring Service
    FlutterBackgroundService().invoke('stopService');
    
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'user_name');
    await _storage.delete(key: 'patient_name');
    await _storage.delete(key: 'patient_id');
    notifyListeners();
  }

  Future<void> tryAutoLogin() async {
    try {
      _token = await _storage.read(key: 'token');
      if (_token != null) {
        debugPrint('🔓 Auto-login successful: Token found');
        
        // Fetch full profile to ensure names are up to date
        try {
          final response = await http.get(
            Uri.parse(ApiConfig.profileEndpoint),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_token',
            },
          );

          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            _currentUser = User.fromJson(data);
            debugPrint('👤 Profile fetched: ${_currentUser?.name} monitoring ${_currentUser?.patientName}');
          } else {
            debugPrint('⚠️ Failed to fetch profile during auto-login: ${response.statusCode}');
            // Fallback to storage if offline/error
            final name = await _storage.read(key: 'user_name') ?? 'Caregiver';
            final patientName = await _storage.read(key: 'patient_name');
            final patientIdStr = await _storage.read(key: 'patient_id');
            final patientId = int.tryParse(patientIdStr ?? '1') ?? 1;
            _currentUser = User(id: 0, name: name, email: '', phone: '', patientName: patientName, patientId: patientId);
          }
        } catch (e) {
          debugPrint('❌ Profile fetch error: $e');
          final name = await _storage.read(key: 'user_name') ?? 'Caregiver';
          final patientName = await _storage.read(key: 'patient_name');
          final patientIdStr = await _storage.read(key: 'patient_id');
          final patientId = int.tryParse(patientIdStr ?? '1') ?? 1;
          _currentUser = User(id: 0, name: name, email: '', phone: '', patientName: patientName, patientId: patientId);
        }
      } else {
        debugPrint('ℹ️ No token found for auto-login');
      }
    } catch (e) {
      debugPrint('🔥 Auto-login error: $e');
    }
    notifyListeners();
  }
}
