class ExerciseRecord {
  final int id;
  final String name;
  final String type;
  final String description;
  final int duration;
  final int calories;
  final String intensity;
  final DateTime timestamp;

  ExerciseRecord({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.duration,
    required this.calories,
    required this.intensity,
    required this.timestamp,
  });

  factory ExerciseRecord.fromJson(Map<String, dynamic> json) {
    return ExerciseRecord(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      duration: json['duration'] ?? 0,
      calories: json['calories'] ?? 0,
      intensity: json['intensity'] ?? 'Medium',
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class WaterRecord {
  final int id;
  final String type;
  final int quantity;
  final DateTime timestamp;

  WaterRecord({
    required this.id,
    required this.type,
    required this.quantity,
    required this.timestamp,
  });

  factory WaterRecord.fromJson(Map<String, dynamic> json) {
    return WaterRecord(
      id: json['id'] ?? 0,
      type: json['type'] ?? 'Water',
      quantity: json['quantity'] ?? 0,
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class SleepRecord {
  final int id;
  final DateTime bedtime;
  final DateTime wakeUp;
  final String quality;
  final Duration duration;

  SleepRecord({
    required this.id,
    required this.bedtime,
    required this.wakeUp,
    required this.quality,
    required this.duration,
  });

  factory SleepRecord.fromJson(Map<String, dynamic> json) {
    final bedtime = DateTime.parse(json['bedtime'] ?? DateTime.now().toIso8601String());
    final wakeUp = DateTime.parse(json['wake_up'] ?? DateTime.now().toIso8601String());
    return SleepRecord(
      id: json['id'] ?? 0,
      bedtime: bedtime,
      wakeUp: wakeUp,
      quality: json['quality'] ?? 'Good',
      duration: wakeUp.difference(bedtime),
    );
  }
}

class ActivitySummary {
  final int totalSteps;
  final int totalWater;
  final int totalExerciseMinutes;
  final String lastSleepDuration;

  ActivitySummary({
    required this.totalSteps,
    required this.totalWater,
    required this.totalExerciseMinutes,
    required this.lastSleepDuration,
  });

  factory ActivitySummary.fromJson(Map<String, dynamic> json) {
    return ActivitySummary(
      totalSteps: json['total_steps'] ?? 0,
      totalWater: json['total_water'] ?? 0,
      totalExerciseMinutes: json['total_exercise_minutes'] ?? 0,
      lastSleepDuration: json['last_sleep_duration'] ?? '0h 0m',
    );
  }
}

class ActivityHistory {
  final List<ExerciseRecord> exercises;
  final List<WaterRecord> waterIntake;
  final List<SleepRecord> sleepRecords;
  final ActivitySummary summary;

  ActivityHistory({
    required this.exercises,
    required this.waterIntake,
    required this.sleepRecords,
    required this.summary,
  });

  factory ActivityHistory.fromJson(Map<String, dynamic> json) {
    return ActivityHistory(
      exercises: (json['exercises'] as List? ?? []).map((e) => ExerciseRecord.fromJson(e)).toList(),
      waterIntake: (json['water_intake'] as List? ?? []).map((e) => WaterRecord.fromJson(e)).toList(),
      sleepRecords: (json['sleep_records'] as List? ?? []).map((e) => SleepRecord.fromJson(e)).toList(),
      summary: ActivitySummary.fromJson(json['summary'] ?? {}),
    );
  }
}
