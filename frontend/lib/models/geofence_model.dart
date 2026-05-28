class GeofenceZone {
  final int id;
  final String zoneName;
  final double latitude;
  final double longitude;
  final double radius;
  final bool active;

  GeofenceZone({
    required this.id,
    required this.zoneName,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.active,
  });

  factory GeofenceZone.fromJson(Map<String, dynamic> json) {
    return GeofenceZone(
      id: json['id'] ?? 0,
      zoneName: json['zone_name'] ?? json['name'] ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      radius: (json['radius'] ?? 100.0).toDouble(),
      active: json['active'] ?? json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'zone_name': zoneName,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'active': active,
    };
  }
}
