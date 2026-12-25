/// Centralized SQLite table and column definitions for MVP 1.0.
class DatabaseSchema {
  DatabaseSchema._();

  static const String tableStudents = 'students';
  static const String tableCourses = 'courses';
  static const String tableAttendance = 'attendance';
  static const String tableAssignments = 'assignments';
  static const String tableExaminations = 'examinations';
  static const String tableSemesterResults = 'semester_results';
  static const String tableStudySessions = 'study_sessions';
  static const String tableStudyNotes = 'study_notes';
  static const String tableStudyGoals = 'study_goals';

  static const List<String> createTableStatements = [
    '''
    CREATE TABLE $tableStudents (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      roll_number TEXT NOT NULL,
      department TEXT NOT NULL,
      semester TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE $tableCourses (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      code TEXT NOT NULL,
      credit_hours REAL NOT NULL CHECK (credit_hours > 0),
      semester TEXT NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE(code, semester)
    )
    ''',
    '''
    CREATE TABLE $tableAttendance (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      date TEXT NOT NULL,
      status TEXT NOT NULL CHECK (status IN ('present', 'absent')),
      created_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE,
      UNIQUE(course_id, date)
    )
    ''',
    '''
    CREATE TABLE $tableAssignments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      due_date TEXT NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
      created_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE $tableExaminations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      exam_date TEXT NOT NULL,
      max_marks REAL NOT NULL CHECK (max_marks > 0),
      obtained_marks REAL CHECK (obtained_marks IS NULL OR (obtained_marks >= 0 AND obtained_marks <= max_marks)),
      created_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE $tableSemesterResults (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      semester_name TEXT NOT NULL UNIQUE,
      gpa REAL NOT NULL CHECK (gpa >= 0),
      credit_hours REAL NOT NULL CHECK (credit_hours > 0),
      quality_points REAL NOT NULL CHECK (quality_points >= 0),
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE $tableStudySessions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
      start_minutes INTEGER NOT NULL CHECK (start_minutes >= 0 AND start_minutes < 1440),
      end_minutes INTEGER NOT NULL CHECK (end_minutes > 0 AND end_minutes <= 1440),
      location TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE,
      CHECK (start_minutes < end_minutes)
    )
    ''',
    '''
    CREATE TABLE $tableStudyNotes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      content TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE $tableStudyGoals (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      target_date TEXT NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES $tableCourses(id) ON DELETE CASCADE
    )
    ''',
  ];

  static const List<String> createIndexStatements = [
    'CREATE INDEX idx_attendance_course_date ON $tableAttendance(course_id, date)',
    'CREATE INDEX idx_assignments_due_date ON $tableAssignments(due_date)',
    'CREATE INDEX idx_examinations_date ON $tableExaminations(exam_date)',
    'CREATE INDEX idx_study_sessions_course_day ON $tableStudySessions(course_id, day_of_week)',
    'CREATE INDEX idx_study_notes_course_updated ON $tableStudyNotes(course_id, updated_at)',
    'CREATE INDEX idx_study_goals_date ON $tableStudyGoals(target_date)',
  ];
}
