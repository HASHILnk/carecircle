class EmergencyContact {
  final int? id;
  final String name;
  final String relationship;
  final String phoneNumber;
  final String email;
  final String notes;
  final bool isPrimary;

  EmergencyContact({
    this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    required this.email,
    this.notes = '',
    this.isPrimary = false,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'],
      name: json['name'] ?? '',
      relationship: json['relationship'] ?? '',
      phoneNumber: json['phone'] ?? json['phone_number'] ?? '',
      email: json['email'] ?? '',
      notes: json['notes'] ?? '',
      isPrimary: json['is_primary'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'relationship': relationship,
      'phone': phoneNumber,
      'email': email,
      'notes': notes,
      'is_primary': isPrimary,
    };
  }
}
