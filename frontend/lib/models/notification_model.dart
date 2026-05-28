class NotificationModel {
  final int id;
  final String type; // FALL_ALERT, GEOFENCE_EXIT, etc.
  final String title;
  final String message;
  final DateTime timestamp;
  final String status; // ACTIVE, RESOLVED
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.status,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      type: json['alert_type'] ?? 'INFO',
      title: _getTitleFromType(json['alert_type'] ?? 'INFO'),
      message: json['alert_message'] ?? '',
      timestamp: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'ACTIVE',
      isRead: json['is_read'] ?? false,
    );
  }

  static String _getTitleFromType(String type) {
    switch (type) {
      case 'FALL_ALERT':
      case 'FALL_DETECTED':
        return 'Fall Detected';
      case 'GEOFENCE_EXIT':
        return 'Leaving Safe Zone';
      case 'LOW_BATTERY':
        return 'Low Battery';
      case 'MEDICATION_REMINDER':
        return 'Medication Reminder';
      case 'DEVICE_DISCONNECTED':
        return 'Device Disconnected';
      case 'EMERGENCY_ALERT':
        return 'Emergency Alert';
      default:
        return 'Alert';
    }
  }
}
