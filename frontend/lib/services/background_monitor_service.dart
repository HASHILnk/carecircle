import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'monitoring_service',
    'CareCircle Monitoring Service',
    description: 'This channel is used for the foreground monitoring service.',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  const AndroidNotificationChannel emergencyChannel = AndroidNotificationChannel(
    'emergency_alerts',
    'Emergency Alerts',
    description: 'Used for critical health alerts',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(emergencyChannel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'monitoring_service',
      initialNotificationTitle: 'CareCircle Monitoring Active',
      initialNotificationContent: 'Monitoring patient health',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // Polling loop
  Timer.periodic(const Duration(seconds: 10), (timer) async { 
    if (service is AndroidServiceInstance) {
      if (!(await service.isForegroundService())) {
        // We still poll in background but maybe less frequently? 
        // For now, keep 10s for safety.
      }
    }

    const storage = FlutterSecureStorage();
    final token = await storage.read(key: 'token');
    
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final patientId = 1; // Default for demonstration
    
    try {
      // 1. Fetch Health Data
      final healthResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/health/latest/$patientId'),
        headers: headers,
      );
      
      if (healthResponse.statusCode == 200) {
        final healthData = json.decode(healthResponse.body);
        
        // Detect Fall
        if (healthData['fall_detected'] == true) {
          // Notify UI
          service.invoke('fallDetected', {
            'patient_id': patientId,
            'timestamp': DateTime.now().toIso8601String(),
          });

          _showEmergencyNotification(
            flutterLocalNotificationsPlugin,
            1001,
            'Fall Detected!',
            'Patient may need immediate assistance.',
          );
        }
      }
 else if (healthResponse.statusCode == 404) {
        debugPrint('No health data available for patient $patientId');
      }

      // 2. Fetch Alerts (Geofence, etc.)
      final alertsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/alerts/$patientId'),
        headers: headers,
      );
      
      if (alertsResponse.statusCode == 200) {
        final List alerts = json.decode(alertsResponse.body);
        for (var alert in alerts) {
          if (alert['status'] == 'ACTIVE' && alert['alert_type'] == 'GEOFENCE_EXIT') {
            _showEmergencyNotification(
              flutterLocalNotificationsPlugin,
              1002,
              'Safe Zone Warning!',
              'Patient has left the safe geofence area.',
            );
          }
        }
      } else if (alertsResponse.statusCode == 404) {
        debugPrint('No active alerts found for patient $patientId');
      }

      // 3. Fetch Device Info (Battery)
      final deviceResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/device/info/$patientId'),
        headers: headers,
      );
      
      if (deviceResponse.statusCode == 200) {
        final deviceData = json.decode(deviceResponse.body);
        if (deviceData['battery_level'] != null && deviceData['battery_level'] < 20) {
          _showEmergencyNotification(
            flutterLocalNotificationsPlugin,
            1003,
            'Low Battery Alert',
            'Wearable device battery is below 20%.',
          );
        }
      } else if (deviceResponse.statusCode == 404) {
        debugPrint('No device info available for patient $patientId');
      }

    } catch (e) {
      debugPrint('Background service error: $e');
    }

    // Update foreground notification status if needed
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(
        title: 'CareCircle Monitoring Active',
        content: 'Last checked: ${DateTime.now().hour}:${DateTime.now().minute}:${DateTime.now().second}',
      );
    }
    
    // Notify UI about status
    service.invoke('update', {'status': 'active'});
  });
}

void _showEmergencyNotification(
  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
  int id,
  String title,
  String body,
) {
  flutterLocalNotificationsPlugin.show(
    id,
    title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'emergency_alerts',
        'Emergency Alerts',
        channelDescription: 'Used for critical health alerts',
        importance: Importance.max,
        priority: Priority.high,
        fullScreenIntent: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
      ),
    ),
  );
}
