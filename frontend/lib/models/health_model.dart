import 'package:flutter/foundation.dart';

class HealthData {
  final double heartRate;
  final double temperature;
  final double oxygenLevel;
  final double latitude;
  final double longitude;
  final String address;
  final String geofenceZone;
  final bool isInsideGeofence;
  final bool fallDetected;
  final int stepCount;
  final int caloriesBurned;
  final int activeMinutes;
  final DateTime timestamp;

  HealthData({
    required this.heartRate,
    required this.temperature,
    required this.oxygenLevel,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.geofenceZone,
    required this.isInsideGeofence,
    required this.fallDetected,
    required this.stepCount,
    required this.caloriesBurned,
    required this.activeMinutes,
    required this.timestamp,
  });

  factory HealthData.fromJson(Map<String, dynamic> json) {
    debugPrint('HealthData JSON received: $json');
    return HealthData(
      heartRate: (json['heart_rate'] ?? 0.0).toDouble(),
      temperature: (json['body_temperature'] ?? 0.0).toDouble(),
      oxygenLevel: (json['blood_oxygen'] ?? 0.0).toDouble(),
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      address: json['address'] ?? 'Unknown location',
      geofenceZone: json['geofence_zone'] ?? 'N/A',
      isInsideGeofence: json['is_inside_geofence'] ?? true,
      fallDetected: json['fall_detected'] ?? false,
      stepCount: json['step_count'] ?? 0,
      caloriesBurned: json['calories_burned'] ?? 0,
      activeMinutes: json['active_minutes'] ?? 0,
      timestamp: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }
}
