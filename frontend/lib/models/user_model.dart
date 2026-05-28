class User {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String? patientName;
  final int patientId;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.patientName,
    this.patientId = 1,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? json['user_id'] ?? 0,
      name: json['full_name'] ?? json['name'] ?? 'Caregiver',
      email: json['email'] ?? '',
      phone: json['phone_number'] ?? json['phone'] ?? '',
      patientName: json['patient_name'],
      patientId: json['patient_id'] ?? 1,
    );
  }
}
