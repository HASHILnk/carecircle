enum ReportCategory {
  Laboratory,
  Imaging,
  Prescription,
  Consultation,
  Vaccination,
  Summary,
  Other
}

class HealthReport {
  final int id;
  final String title;
  final String provider;
  final String summary;
  final String status; // Normal, Abnormal
  final ReportCategory category;
  final DateTime date;
  final String fileUrl;
  final bool isGenerated;

  HealthReport({
    required this.id,
    required this.title,
    required this.provider,
    required this.summary,
    required this.status,
    required this.category,
    required this.date,
    required this.fileUrl,
    this.isGenerated = false,
  });

  factory HealthReport.fromJson(Map<String, dynamic> json) {
    final reportType = json['report_type'] as String? ?? 'OTHER';
    return HealthReport(
      id: json['id'] ?? 0,
      title: json['report_title'] ?? '',
      provider: json['healthcare_provider'] ?? 'Unknown Provider',
      summary: json['summary'] ?? '',
      status: json['status'] ?? 'Normal',
      category: _parseCategory(json['category'] ?? reportType),
      date: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      fileUrl: json['file_path'] ?? '',
      isGenerated: reportType == 'GENERATED',
    );
  }

  static ReportCategory _parseCategory(String? category) {
    if (category == null) return ReportCategory.Other;
    switch (category.toLowerCase()) {
      case 'laboratoy':
      case 'lab_results': return ReportCategory.Laboratory;
      case 'imaging': return ReportCategory.Imaging;
      case 'prescription': return ReportCategory.Prescription;
      case 'consultation': return ReportCategory.Consultation;
      case 'vaccination': return ReportCategory.Vaccination;
      case 'summary':
      case 'generated': return ReportCategory.Summary;
      default: return ReportCategory.Other;
    }
  }

  String get categoryString => category.toString().split('.').last;
}
