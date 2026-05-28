import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String devUrl = 'https://liftable-actionable-joeann.ngrok-free.dev';
  static const String localUrl = 'http://192.168.1.3:8000'; // Fallback for local testing
  static const String prodUrl = 'https://api.carecircle.app'; 
  
  static String get baseUrl => kReleaseMode ? prodUrl : devUrl;

  static String get loginEndpoint => '$baseUrl/api/auth/login';
  static String get registerEndpoint => '$baseUrl/api/auth/register';
  static String get profileEndpoint => '$baseUrl/api/auth/me';
  static String get healthLatestEndpoint => '$baseUrl/api/health/latest';
  static String get deviceInfoEndpoint => '$baseUrl/api/device/info';
  static String get activityHistoryEndpoint => '$baseUrl/api/activity/history';
  static String get exerciseEndpoint => '$baseUrl/api/activity/exercise';
  static String get waterEndpoint => '$baseUrl/api/activity/water';
  static String get sleepEndpoint => '$baseUrl/api/activity/sleep';
  static String get medicationsEndpoint => '$baseUrl/api/medication';
  static String get generateReportsEndpoint => '$baseUrl/api/reports/generate';
  static String get uploadReportsEndpoint => '$baseUrl/api/reports/upload';
  static String get reportsEndpoint => '$baseUrl/api/reports';
  static String get appointmentsEndpoint => '$baseUrl/api/appointments';
  static String get appointmentsBookEndpoint => '$baseUrl/api/appointments/book';
  static String get appointmentsUpcomingEndpoint => '$baseUrl/api/appointments/upcoming';
  static String get appointmentsHistoryEndpoint => '$baseUrl/api/appointments/history';
  static String get appointmentsRescheduleEndpoint => '$baseUrl/api/appointments/reschedule';
  static String get appointmentsStatsEndpoint => '$baseUrl/api/appointments/stats';
  static String get syncDeviceEndpoint => '$baseUrl/api/device/sync';
  static String get geofenceEndpoint => '$baseUrl/api/geofence';
  static String get analyticsHeartRateEndpoint => '$baseUrl/api/analytics/heart-rate';
  static String get analyticsTemperatureEndpoint => '$baseUrl/api/analytics/temperature';
  static String get analyticsActivityEndpoint => '$baseUrl/api/analytics/activity';
  static String get emergencyContactEndpoint => '$baseUrl/api/emergency/contact';
  static String get emergencyMedicalInfoEndpoint => '$baseUrl/api/emergency/medical-info';
  static String get alertsEndpoint => '$baseUrl/api/alerts';
}
