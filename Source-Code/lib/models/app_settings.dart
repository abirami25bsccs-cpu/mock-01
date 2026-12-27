import 'package:material_ui/material_ui.dart';

/// User preferences and alert rule configuration persisted offline.
class AppSettings {
  static const String ruleWaterQuality = 'water_quality';
  static const String ruleOverdueFeeding = 'overdue_feeding';
  static const String ruleOverdueWaterChange = 'overdue_water_change';
  static const String ruleCompatibility = 'fish_compatibility';

  static const Map<String, bool> defaultAlertRules = {
    ruleWaterQuality: true,
    ruleOverdueFeeding: true,
    ruleOverdueWaterChange: true,
    ruleCompatibility: true,
  };

  final String temperatureUnit; // 'C' or 'F'
  final String volumeUnit; // 'L' or 'gal'
  final String themeMode; // 'system', 'light', or 'dark'
  final Map<String, bool> enabledAlertRules;
  final Map<String, DateTime> snoozedUntil;

  const AppSettings({
    this.temperatureUnit = 'C',
    this.volumeUnit = 'L',
    this.themeMode = 'system',
    this.enabledAlertRules = defaultAlertRules,
    this.snoozedUntil = const <String, DateTime>{},
  });

  bool get useFahrenheit => temperatureUnit == 'F';
  bool get useGallons => volumeUnit == 'gal';

  ThemeMode get themeModeValue {
    switch (themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  bool isRuleEnabled(String key) => enabledAlertRules[key] ?? true;

  bool isAlertSnoozed(String alertId, DateTime now) {
    final until = snoozedUntil[alertId];
    return until != null && until.isAfter(now);
  }

  AppSettings copyWith({
    String? temperatureUnit,
    String? volumeUnit,
    String? themeMode,
    Map<String, bool>? enabledAlertRules,
    Map<String, DateTime>? snoozedUntil,
  }) =>
      AppSettings(
        temperatureUnit: temperatureUnit ?? this.temperatureUnit,
        volumeUnit: volumeUnit ?? this.volumeUnit,
        themeMode: themeMode ?? this.themeMode,
        enabledAlertRules: enabledAlertRules ?? this.enabledAlertRules,
        snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawRules = json['enabledAlertRules'] as Map<String, dynamic>?;
    final rules = <String, bool>{...defaultAlertRules};
    if (rawRules != null) {
      for (final entry in rawRules.entries) {
        if (entry.value is bool) rules[entry.key] = entry.value as bool;
      }
    }

    final rawSnoozed = json['snoozedUntil'] as Map<String, dynamic>?;
    final snoozed = <String, DateTime>{};
    if (rawSnoozed != null) {
      for (final entry in rawSnoozed.entries) {
        final parsed = DateTime.tryParse(entry.value.toString());
        if (parsed != null) snoozed[entry.key] = parsed;
      }
    }

    return AppSettings(
      temperatureUnit: json['temperatureUnit'] as String? ?? 'C',
      volumeUnit: json['volumeUnit'] as String? ?? 'L',
      themeMode: json['themeMode'] as String? ?? 'system',
      enabledAlertRules: rules,
      snoozedUntil: snoozed,
    );
  }

  Map<String, dynamic> toJson() => {
        'temperatureUnit': temperatureUnit,
        'volumeUnit': volumeUnit,
        'themeMode': themeMode,
        'enabledAlertRules': enabledAlertRules,
        'snoozedUntil': {
          for (final entry in snoozedUntil.entries)
            entry.key: entry.value.toIso8601String(),
        },
      };
}
