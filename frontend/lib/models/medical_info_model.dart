class MedicalInfo {
  final int? id;
  final String medicalConditions;
  final String allergies;
  final String currentMedications;
  final String bloodGroup;
  final String doctorContact;

  MedicalInfo({
    this.id,
    required this.medicalConditions,
    required this.allergies,
    required this.currentMedications,
    required this.bloodGroup,
    required this.doctorContact,
  });

  factory MedicalInfo.fromJson(Map<String, dynamic> json) {
    return MedicalInfo(
      id: json['id'],
      medicalConditions: json['medical_conditions'] ?? '',
      allergies: json['allergies'] ?? '',
      currentMedications: json['current_medications'] ?? '',
      bloodGroup: json['blood_group'] ?? '',
      doctorContact: json['doctor_contact'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'medical_conditions': medicalConditions,
      'allergies': allergies,
      'current_medications': currentMedications,
      'blood_group': bloodGroup,
      'doctor_contact': doctorContact,
    };
  }
}
