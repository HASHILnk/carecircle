class EmergencyEvent {
  final int id;
  final int patientId;
  final int alertId;
  final String status;
  final bool responseReceived;
  final int? emergencyContactId;
  final int countdownSeconds;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final DateTime? resolvedAt;

  EmergencyEvent({
    required this.id,
    required this.patientId,
    required this.alertId,
    required this.status,
    required this.responseReceived,
    this.emergencyContactId,
    required this.countdownSeconds,
    required this.createdAt,
    this.expiresAt,
    this.resolvedAt,
  });

  factory EmergencyEvent.fromJson(Map<String, dynamic> json) {
    return EmergencyEvent(
      id: json['id'],
      patientId: json['patient_id'],
      alertId: json['alert_id'],
      status: json['emergency_status'],
      responseReceived: json['response_received'] ?? false,
      emergencyContactId: json['emergency_contact_id'],
      countdownSeconds: json['countdown_seconds'] ?? 30,
      createdAt: DateTime.parse(json['created_at']),
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at']) : null,
      resolvedAt: json['resolved_at'] != null ? DateTime.parse(json['resolved_at']) : null,
    );
  }

  bool get isPending => status == 'PENDING';
  bool get isEscalated => status == 'ESCALATED';
  
  int get remainingSeconds {
    final expiry = expiresAt;
    if (expiry == null) return countdownSeconds;
    // Compare UTC to UTC to avoid timezone offset issues
    final remaining = expiry.toUtc().difference(DateTime.now().toUtc()).inSeconds;
    return remaining > 0 ? remaining : 0;
  }
}
