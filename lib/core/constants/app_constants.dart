/// Application-wide constants for S's â€” Student Academic Management System.
class AppConstants {
  AppConstants._();

  static const String appName = "S's Academic";
  static const String appFullName =
      "S's â€” Student Academic Management System";
  static const String appTagline = 'Offline Student Academic Companion';

  // SQLite configuration
  static const String databaseName = 'ss_academic.db';
  static const int databaseVersion = 2;

  // SharedPreferences keys
  static const String prefAttendanceThreshold = 'attendance_threshold';
  static const String prefGradeScale = 'grade_scale_json';
  static const String prefThemeMode = 'theme_mode';

  // Default academic settings
  static const double defaultAttendanceThreshold = 75.0;

  // Ordered default 4.0 university grade-point scale
  static const Map<String, double> defaultGradePoints = {
    'A+': 4.00,
    'A': 4.00,
    'A-': 3.70,
    'B+': 3.30,
    'B': 3.00,
    'B-': 2.70,
    'C+': 2.30,
    'C': 2.00,
    'C-': 1.70,
    'D+': 1.30,
    'D': 1.00,
    'F': 0.00,
  };
}
