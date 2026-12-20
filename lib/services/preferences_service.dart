import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';

/// Persists lightweight user configuration in SharedPreferences.
class PreferencesService {
  PreferencesService._();

  static final PreferencesService instance = PreferencesService._();

  Future<double> getAttendanceThreshold() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(AppConstants.prefAttendanceThreshold) ??
        AppConstants.defaultAttendanceThreshold;
  }

  Future<void> setAttendanceThreshold(double threshold) async {
    if (threshold < 1 || threshold > 100) {
      throw ArgumentError('Attendance threshold must be between 1% and 100%.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefAttendanceThreshold, threshold);
  }

  Future<Map<String, double>> getGradeScale() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.prefGradeScale);
    if (raw == null || raw.isEmpty) {
      return Map<String, double>.from(AppConstants.defaultGradePoints);
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = <String, double>{};
      for (final entry in decoded.entries) {
        final value = (entry.value as num).toDouble();
        if (value >= 0) {
          parsed[entry.key] = value;
        }
      }
      return parsed.isEmpty
          ? Map<String, double>.from(AppConstants.defaultGradePoints)
          : parsed;
    } catch (_) {
      return Map<String, double>.from(AppConstants.defaultGradePoints);
    }
  }

  Future<void> setGradeScale(Map<String, double> scale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefGradeScale, jsonEncode(scale));
  }

  Future<void> resetGradeScale() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefGradeScale);
  }
}
