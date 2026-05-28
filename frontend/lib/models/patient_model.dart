class Patient {
  final int id;
  final String name;
  final int age;
  final String gender;
  final String condition;

  Patient({
    required this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.condition,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'],
      name: json['name'],
      age: json['age'],
      gender: json['gender'],
      condition: json['medical_condition'] ?? json['condition'] ?? '',
    );
  }
}
