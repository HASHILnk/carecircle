class PatientDeviceInfo {
  final String deviceName;
  final bool isConnected;
  final int batteryLevel;
  final DateTime lastSync;
  final String lastSyncTime;

  PatientDeviceInfo({
    required this.deviceName,
    required this.isConnected,
    required this.batteryLevel,
    required this.lastSync,
    required this.lastSyncTime,
  });

  String get connectionStatus => isConnected ? 'Connected' : 'Disconnected';

  factory PatientDeviceInfo.fromJson(Map<String, dynamic> json) {
    return PatientDeviceInfo(
      deviceName: json['device_name'] ?? 'CareCircle Watch',
      isConnected: json['status'] == 'Connected' || (json['is_connected'] ?? true),
      batteryLevel: json['battery_level'] ?? 85,
      lastSync: DateTime.tryParse(json['last_sync'] ?? '') ?? DateTime.now(),
      lastSyncTime: json['last_sync_display'] ?? 'Just now',
    );
  }
}
