import 'package:flutter/foundation.dart';

class HeartRateAnalytics {
  final double average;
  final double maximum;
  final double minimum;
  final List<ChartPoint> trend;

  HeartRateAnalytics({
    required this.average,
    required this.maximum,
    required this.minimum,
    required this.trend,
  });

  factory HeartRateAnalytics.fromJson(Map<String, dynamic> json) {
    debugPrint('HR Analytics JSON: $json');
    return HeartRateAnalytics(
      average: (json['average_hr'] ?? 0).toDouble(),
      maximum: (json['max_hr'] ?? 0).toDouble(),
      minimum: (json['min_hr'] ?? 0).toDouble(),
      trend: (json['weekly_trend'] as List? ?? []).map((e) => ChartPoint.fromJson(e)).toList(),
    );
  }
}

class TemperatureAnalytics {
  final double current;
  final double highest;
  final double lowest;
  final List<ChartPoint> trend;

  TemperatureAnalytics({
    required this.current,
    required this.highest,
    required this.lowest,
    required this.trend,
  });

  factory TemperatureAnalytics.fromJson(Map<String, dynamic> json) {
    debugPrint('Temp Analytics JSON: $json');
    return TemperatureAnalytics(
      current: (json['current_temp'] ?? 0).toDouble(),
      highest: (json['highest_temp'] ?? 0).toDouble(),
      lowest: (json['lowest_temp'] ?? 0).toDouble(),
      trend: (json['weekly_trend'] as List? ?? []).map((e) => ChartPoint.fromJson(e)).toList(),
    );
  }
}

class ActivityAnalytics {
  final int totalSteps;
  final int activeMinutes;
  final int caloriesBurned;
  final Map<String, double> distribution; // Pie chart data

  ActivityAnalytics({
    required this.totalSteps,
    required this.activeMinutes,
    required this.caloriesBurned,
    required this.distribution,
  });

  factory ActivityAnalytics.fromJson(Map<String, dynamic> json) {
    return ActivityAnalytics(
      totalSteps: json['total_steps'] ?? 0,
      activeMinutes: json['active_minutes'] ?? 0,
      caloriesBurned: json['calories_burned'] ?? 0,
      distribution: Map<String, double>.from(json['distribution'] ?? {}),
    );
  }
}

class ChartPoint {
  final String label;
  final double value;

  ChartPoint({required this.label, required this.value});

  factory ChartPoint.fromJson(Map<String, dynamic> json) {
    return ChartPoint(
      label: json['label'] ?? '',
      value: (json['value'] ?? 0).toDouble(),
    );
  }
}
