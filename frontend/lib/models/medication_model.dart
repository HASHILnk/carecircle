import 'package:intl/intl.dart';

class Medication {
  final int id;
  final String medicineName;
  final String dosage;
  final String frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final String? preferredTimes; // Comma-separated times e.g. "08:00,20:00"
  final bool isReminderEnabled;
  final String? notes;
  final List<MedicationSchedule> schedules;

  Medication({
    required this.id,
    required this.medicineName,
    required this.dosage,
    required this.frequency,
    required this.startDate,
    this.endDate,
    this.preferredTimes,
    required this.isReminderEnabled,
    this.notes,
    this.schedules = const [],
  });

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] ?? 0,
      medicineName: json['medicine_name'] ?? '',
      dosage: json['dosage'] ?? '',
      frequency: json['frequency'] ?? 'Daily',
      startDate: DateTime.parse(json['start_date'] ?? DateTime.now().toIso8601String()),
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date']) : null,
      preferredTimes: json['preferred_times'],
      isReminderEnabled: json['reminder_enabled'] ?? true,
      notes: json['notes'],
      schedules: (json['schedules'] as List? ?? [])
          .map((e) => MedicationSchedule.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'medicine_name': medicineName,
      'dosage': dosage,
      'frequency': frequency,
      'start_date': DateFormat('yyyy-MM-dd').format(startDate),
      'end_date': endDate != null ? DateFormat('yyyy-MM-dd').format(endDate!) : null,
      'preferred_times': preferredTimes,
      'reminder_enabled': isReminderEnabled,
      'notes': notes,
    };
  }
}

class MedicationSchedule {
  final int id;
  final int medicationId;
  final DateTime scheduledTime;
  final String status;
  final DateTime? takenTime;

  MedicationSchedule({
    required this.id,
    required this.medicationId,
    required this.scheduledTime,
    required this.status,
    this.takenTime,
  });

  factory MedicationSchedule.fromJson(Map<String, dynamic> json) {
    return MedicationSchedule(
      id: json['id'] ?? 0,
      medicationId: json['medication_id'] ?? 0,
      scheduledTime: DateTime.parse(json['scheduled_time'] ?? DateTime.now().toIso8601String()).toLocal(),
      status: json['status'] ?? 'UPCOMING',
      takenTime: json['taken_time'] != null ? DateTime.parse(json['taken_time']).toLocal() : null,
    );
  }
}
