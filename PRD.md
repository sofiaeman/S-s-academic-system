# PRODUCT REQUIREMENTS DOCUMENT (PRD)

# S's – Student Academic Management System

**Version:** 1.0  
**Product Type:** Offline Android Mobile Application  
**Framework:** Flutter  
**Language:** Dart  
**Database:** SQLite (sqflite)  
**Local Preferences:** SharedPreferences  
**Development:** Two Developers  
**Development Duration:** 4 Days

---

## 1. Product Overview

S's is an offline student academic management application designed to help university students organize their academic activities through a single, centralized mobile application.

The application provides tools for managing courses, tracking attendance, monitoring assignments, organizing examinations and calculating academic performance.

The primary objective is to deliver a professional, reliable and easy-to-use academic management experience without requiring an internet connection, backend server or cloud synchronization.

## 2. Product Objectives

- Provide a centralized academic management platform.
- Simplify daily attendance tracking.
- Help students monitor assignment deadlines.
- Organize examination schedules.
- Calculate semester GPA and cumulative CGPA.
- Present important academic information through a dashboard.
- Maintain student data locally and reliably.

## 3. Target Users

University students who want to manage their academic records and monitor their academic progress independently.

## 4. MVP Feature Scope

### 4.1 Student Profile

- Add student name.
- Add registration/roll number.
- Add department.
- Add current semester.
- View and update profile information.
- Persist profile information locally.

### 4.2 Course Management

- Add new courses.
- Edit existing courses.
- Delete courses with confirmation.
- View all registered courses.
- Store course name, course code and credit hours.
- Prevent duplicate course codes within the same semester.

### 4.3 Attendance Management

- Select a course.
- Record attendance as Present or Absent.
- Prevent duplicate attendance records for the same course and date.
- Display attendance history.
- Calculate attendance percentage.

Formula:

Attendance Percentage = (Present Classes / Total Recorded Classes) × 100

- Highlight attendance below the configurable required threshold.
- Default required attendance threshold: 75%.

Unrecorded dates must not be counted as absent.

### 4.4 Assignment Management

- Create assignments.
- Store assignment title, description and course.
- Set submission deadlines.
- Display pending and completed assignments.
- Update assignment completion status.
- Edit and delete assignments.
- Highlight upcoming and overdue deadlines.

### 4.5 Examination Management

- Add examinations.
- Associate examinations with courses.
- Store examination date and maximum marks.
- Record obtained marks.
- Display upcoming examinations.
- Validate that obtained marks do not exceed maximum marks.

### 4.6 GPA and CGPA Calculator

- Calculate semester GPA using course credit hours and grade points.
- Maintain semester-wise academic records.
- Calculate cumulative CGPA using completed semester credit hours.
- Allow students to enter or update their semester results.

Formula:

Semester GPA = Sum(Credit Hours × Grade Points) / Sum(Credit Hours)

CGPA = Sum(Semester Quality Points) / Sum(Semester Credit Hours)

Use a clearly documented grade-point scale that can be configured according to the university's grading policy.

Do not calculate GPA from examination marks unless an explicitly configured grading conversion is provided.

### 4.7 Academic Dashboard

The dashboard must display:

- Student greeting and profile information.
- Total registered courses.
- Overall attendance percentage.
- Pending assignments.
- Upcoming examinations.
- Current semester GPA.
- Cumulative CGPA.
- Relevant academic warnings.

Dashboard information must be retrieved from actual local database records.

Provide useful empty states when no academic information has been entered.

## 5. Features Excluded from MVP

The following features are reserved for future versions:

- Weekly study planner.
- Timetable management.
- Subject-wise notes.
- Daily study goals.
- Advanced target-CGPA prediction.
- AI-based academic recommendations.
- Cloud synchronization.
- User authentication.
- Multi-device synchronization.

Do not implement these features during MVP development.

## 6. Application Navigation

Use four primary bottom navigation destinations:

1. Dashboard
2. Courses
3. Attendance
4. Assignments

Additional screens:

- Student Profile: accessible through the dashboard profile icon.
- Examinations: accessible through dashboard shortcuts.
- GPA/CGPA: accessible through academic performance cards.

Navigation must be consistent throughout the application.

## 7. UI/UX Requirements

The application must have a modern, professional and minimal interface.

Design principles:

- Consistent color palette and typography.
- Appropriate spacing and visual hierarchy.
- Reusable cards and components.
- Clear navigation.
- Attractive statistics and progress indicators.
- Readable attendance percentages.
- Consistent forms and validation messages.
- Confirmation dialogs for destructive actions.
- Responsive layouts.
- Meaningful empty states.
- Loading and error handling.

Avoid excessive gradients, unnecessary animations, cluttered screens and inconsistent styling.

The dashboard should prioritize academic information rather than decorative elements.

## 8. Technical Requirements

- Flutter and Dart.
- SQLite through sqflite.
- SharedPreferences for simple local settings.
- Local-first application architecture.
- Separation of screens, models, services and database logic.
- Reusable UI components.
- Proper null safety.
- Database versioning and migration support.
- No backend or cloud dependency.
- No unnecessary third-party packages.

The application must preserve academic records after closing and reopening it.

## 9. Data Management

Required database entities:

- Student
- Course
- Attendance
- Assignment
- Examination
- SemesterResult

Use appropriate primary keys, foreign keys and relationships.

Enable SQLite foreign-key enforcement.

Deleting or updating records must not leave invalid references.

Use safe database operations and parameterized queries.

## 10. Acceptance Criteria

The MVP is considered complete when:

1. A student can create and update their profile.
2. Courses can be created, viewed, edited and deleted.
3. Attendance can be recorded and percentages calculated correctly.
4. Duplicate daily attendance records are prevented.
5. Assignments can be managed and their status updated.
6. Examination schedules and marks can be recorded.
7. GPA and CGPA calculations produce correct results.
8. Dashboard statistics reflect actual database records.
9. Data persists after restarting the application.
10. All primary navigation destinations work.
11. Invalid input is handled properly.
12. The application runs successfully on an Android device.
13. Core functionality works without internet access.

## 11. Development Strategy

The application will be developed over four days by two developers.

Development must prioritize functionality, data integrity, integration and UI consistency.

The final deliverable is a stable MVP, not an incomplete implementation of every originally proposed feature.

Future modules can be added after MVP validation.