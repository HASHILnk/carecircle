enum ConsultationType {
  HospitalVisit,
  VirtualConsultation
}

class Appointment {
  final int id;
  final String doctorName;
  final String? specialty;
  final DateTime date;
  final String time;
  final String? location;
  final String type;
  final String status;
  final String? consultationLink;
  final String? summary;

  Appointment({
    required this.id,
    required this.doctorName,
    this.specialty,
    required this.date,
    required this.time,
    this.location,
    required this.type,
    required this.status,
    this.consultationLink,
    this.summary,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    // Backend returns date as "YYYY-MM-DD" and time as "HH:MM:SS"
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['appointment_date']);
    } catch (e) {
      parsedDate = DateTime.now();
    }

    return Appointment(
      id: json['id'] ?? 0,
      doctorName: json['doctor_name'] ?? '',
      specialty: json['doctor_specialty'] ?? '',
      date: parsedDate,
      time: json['appointment_time'] ?? '09:00',
      location: json['location'],
      type: json['consultation_type'] ?? 'HOSPITAL_VISIT',
      status: json['status'] ?? 'Upcoming',
      consultationLink: json['meeting_link'],
      summary: json['notes'],
    );
  }

  String get typeString {
    if (type.contains('VIRTUAL') || type.toLowerCase().contains('virtual')) {
      return 'Virtual Consultation';
    }
    return 'Hospital Visit';
  }

  bool get isVirtual => type.contains('VIRTUAL') || type.toLowerCase().contains('virtual');
}

class AppointmentSummary {
  final int upcomingCount;
  final int scheduledThisWeek;
  final int totalCount;

  AppointmentSummary({
    required this.upcomingCount,
    required this.scheduledThisWeek,
    required this.totalCount,
  });

  factory AppointmentSummary.fromJson(Map<String, dynamic> json) {
    return AppointmentSummary(
      upcomingCount: json['upcoming_count'] ?? 0,
      scheduledThisWeek: json['scheduled_this_week'] ?? 0,
      totalCount: json['total_count'] ?? 0,
    );
  }
}
