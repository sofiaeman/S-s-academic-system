# S's – Student Academic Management System

An offline-first Flutter Android mobile application helping university students manage their academic records in one place using local SQLite persistence (`sqflite`) and `SharedPreferences`.

---

## MVP 1.0 Features

1. **Student Profile Management**
   - Create, view, and update student name, roll/registration number, department, and current semester.
2. **Course Management**
   - Add, edit, view, and delete courses with course name, code, credit hours, and semester.
   - Prevents duplicate course codes within the same semester and confirms cascading deletions.
3. **Attendance Management**
   - Record daily `Present` or `Absent` entries per course with duplicate-date prevention.
   - View attendance history, update/delete entries, and calculate `(Present / Total Recorded) × 100`.
   - Highlights courses below a configurable attendance threshold (default `75%`).
4. **Assignment Management**
   - Create, edit, delete, and filter (`All`, `Pending`, `Completed`) course assignments with deadlines.
   - Highlights `Due Soon` and `Overdue` assignments.
5. **Examination Management**
   - Schedule course examinations with dates and maximum marks, record obtained marks, and validate `0 <= obtained <= max`.
6. **GPA and CGPA Calculator**
   - Interactive credit-hour weighted semester GPA calculator with a configurable grade-point scale.
   - Persistent semester records and cumulative CGPA calculation across semesters.
7. **Academic Progress Dashboard**
   - Live SQLite-backed summary for registered courses, overall attendance, pending assignments, upcoming exams, current GPA, cumulative CGPA, and academic warnings.

---

## Architecture

```text
lib/
├── main.dart
├── core/
│   ├── constants/      # App constants & default 4.0 grade scale
│   ├── database/       # Centralized SQLite schema & singleton DatabaseHelper
│   ├── theme/          # Material 3 light theme & palette
│   └── widgets/        # Shared cards, badges, empty states & dialogs
├── models/             # Student, Course, AttendanceRecord, Assignment, Examination, SemesterResult
├── services/           # SQLite CRUD, SharedPreferences & calculation logic
└── screens/            # Dashboard, Shell, Profile, Courses, Attendance, Assignments, Exams, GPA
```

---

## Dependencies

- `flutter` (SDK)
- `sqflite: ^2.4.7` — Local SQLite database persistence
- `path: ^1.9.1` — Database file path resolution
- `shared_preferences: ^2.5.6` — Attendance threshold & grade-scale settings
- `intl: ^0.20.3` — Date formatting
- `cupertino_icons: ^1.0.8`

---

## Setup & Running Locally

1. **Prerequisites**
   - Flutter SDK (`3.x` / Dart `3.x`)
   - Android Studio / Android SDK for running on an Android device or emulator

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run static analysis and tests**
   ```bash
   flutter analyze
   flutter test
   ```

4. **Run on Android**
   ```bash
   flutter run
   ```

---

## GitHub Collaboration Workflow

- `main`: Stable integrated branch
- `sofia-work`: Developer 1 contributions
- `partner-work`: Developer 2 contributions

Each contributor works on their assigned branch under their own verified GitHub identity and merges reviewed work into `main` via Pull Requests.

## Partner-Developer Modules

Shujaat's modules are implemented under:

- `lib/screens/assignments/`
- `lib/screens/examinations/`
- `lib/screens/gpa/`
- `lib/services/assignment_service.dart`
- `lib/services/examination_service.dart`
- `lib/services/gpa_service.dart`

### Assignments

Assignments are stored in the existing `assignments` SQLite table. Each assignment belongs to a course and supports create, edit, delete, pending/completed filtering, and completion-status updates.

### Examinations

Examinations are stored in the existing `examinations` SQLite table. They support course association, exam dates, maximum marks, optional obtained marks, upcoming/history views, and validation of obtained marks.

### GPA and CGPA

The GPA service uses credit-hour weighted grade points:

`GPA = sum(grade points × credit hours) / sum(credit hours)`

CGPA uses total saved semester quality points divided by total semester credit hours:

`CGPA = sum(semester quality points) / sum(semester credit hours)`

The default 4.0 scale is in `AppConstants.defaultGradePoints`. It can be replaced or persisted by `GpaService.saveGradeScale()` and loaded with `GpaService.loadGradeScale()`.

Run module tests with:

```bash
flutter test test/partner_modules_test.dart
```

## Study Management Features

The app includes four offline study-management modules under the **Study Tools** navigation destination:

1. **Weekly Study Planner** - Add, edit, and delete study sessions for all seven days. Sessions use the existing course list as the shared subject source and prevent same-day overlaps. Adjacent sessions are allowed.
2. **Subject-wise Notes** - Create, edit, delete, and search notes within each course subject. Notes are stored separately by `course_id`, so notes from one subject never appear in another subject.
3. **Daily Study Goals** - Set goals for a subject and date, mark goals complete or incomplete, and view daily progress, current streak, and longest streak.
4. **Target CGPA Prediction** - Enter current CGPA, completed credits, target CGPA, and upcoming course credits. The module calculates the required semester GPA, detects unreachable targets, and shows calculated grade combinations.

### Shared Subjects

The existing `courses` table is the single subject source for the timetable, notes, goals, and CGPA prediction screens. Deleting a course safely removes linked study records through `ON DELETE CASCADE`.

### Local Persistence

Study data is persisted in SQLite in the existing `ss_academic.db` database. Database version 2 adds:

- `study_sessions` - Timetable sessions linked to courses.
- `study_notes` - Subject-specific notes linked to courses.
- `study_goals` - Date-based study goals linked to courses.

The central schema is in `lib/core/database/database_schema.dart`, and migrations are handled by `lib/core/database/database_helper.dart`.

### CGPA Calculation

Required semester GPA:

`requiredGPA = (targetCGPA × (completedCredits + nextCredits) - currentCGPA × completedCredits) / nextCredits`

The weighted semester GPA is calculated from each subject's credit hours and grade points. The exact editable grade-point list is maintained in `lib/core/constants/grade_points.dart`.

### Timetable Overlap Logic

A session conflicts with another session only when both occur on the same day and:

`newStart < existingEnd && newEnd > existingStart`

The overlap function is implemented separately in `StudyPlannerService` and covered by unit tests.
