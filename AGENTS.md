# ANTIGRAVITY PROJECT RULES

# S's – Student Academic Management System

## 1. Primary Instruction

You are acting as a Senior Flutter Developer, Software Architect and UI/UX Engineer.

Your responsibility is to develop a professional, functional and maintainable Flutter Android application according to the requirements in `PRD.md`.

Read and understand `PRD.md` before making implementation decisions.

Treat the PRD as the primary source of product requirements.

Do not introduce features outside the defined MVP scope without explicit approval.

## 2. Initial Project Inspection

Before modifying any files:

1. Inspect the complete existing project structure.
2. Read the existing Dart source files.
3. Inspect `pubspec.yaml`.
4. Identify existing features and reusable components.
5. Inspect the existing database implementation.
6. Check existing tests.
7. Inspect Git status, current branch and configured remote.
8. Identify incomplete functionality and existing errors.

Never assume the project is empty.

Never overwrite working functionality without a valid reason.

Preserve existing project history and configurations.

If the project contains important existing work, adapt it rather than replacing it.

## 3. Development Architecture

Use a simple, modular Flutter architecture.

Separate responsibilities into:

- app: application initialization, navigation and themes.
- core: database, constants, utilities and common infrastructure.
- models: data models.
- services: database operations and business logic.
- features: individual feature screens and their UI.
- shared: reusable application-wide widgets.

Keep UI code separate from database operations.

Do not place complex business logic inside StatefulWidget or StatelessWidget build methods.

Use reusable components instead of duplicating UI code.

Avoid unnecessary architectural layers.

## 4. Technology Restrictions

Use:

- Flutter
- Dart
- SQLite through sqflite
- SharedPreferences

Do not introduce:

- Firebase
- Supabase
- Remote databases
- Backend APIs
- Cloud synchronization
- Unnecessary state-management frameworks
- Unnecessary third-party packages

Prefer Flutter's built-in capabilities wherever practical.

Only introduce additional packages when genuinely required.

## 5. Database Rules

SQLite is the primary persistent data source.

Requirements:

- Use a centralized database helper.
- Maintain a clearly defined database schema.
- Use primary and foreign keys.
- Enable foreign-key enforcement.
- Implement database versioning.
- Use migrations for schema changes.
- Use parameterized SQL queries.
- Handle database exceptions.
- Avoid duplicate records.
- Preserve data between application restarts.

Never access SQLite directly from UI widgets.

All database operations must be handled through appropriate services or repositories already established in the project.

Do not create multiple competing database connections or helpers.

## 6. Flutter Coding Standards

- Follow Dart naming conventions.
- Use null safety.
- Keep classes and methods focused.
- Avoid unnecessary code duplication.
- Use const constructors wherever possible.
- Dispose controllers and other resources correctly.
- Handle asynchronous operations safely.
- Check widget lifecycle where necessary.
- Avoid unnecessary rebuilds.
- Keep code readable and understandable.
- Run dart format on modified Dart files.

Do not use placeholder functionality in place of required working features.

Do not use hardcoded academic statistics in the actual dashboard.

## 7. UI/UX Rules

The application must look like a professionally designed academic product.

Maintain:

- Consistent typography.
- Consistent spacing.
- Consistent colors.
- Reusable buttons and cards.
- Reusable input components.
- Appropriate icons.
- Clear information hierarchy.
- Proper responsive layouts.
- Useful empty states.
- Form validation.
- Error feedback.
- Confirmation dialogs for destructive operations.

Avoid:

- Tutorial-style interfaces.
- Excessively crowded screens.
- Random colors.
- Inconsistent padding.
- Unnecessary animations.
- Decorative elements that reduce readability.

All screens must follow the same design system.

## 8. Functional Requirements

Every implemented feature must actually work.

Examples:

- Adding a course must save it to SQLite.
- Editing a course must update the existing record.
- Deleting a course must handle related records safely.
- Recording attendance must update attendance statistics.
- Completing an assignment must update its status.
- Adding an examination must update the upcoming examination list.
- GPA calculations must use the correct credit-hour weighting.
- Dashboard values must reflect database records.

Never implement buttons that only display messages without performing their intended actions.

Do not fabricate academic records or calculation results.

## 9. Error Handling

Handle:

- Empty form submissions.
- Invalid input.
- Duplicate records.
- Missing database records.
- Database exceptions.
- Invalid dates.
- Unexpected asynchronous errors.

Show understandable messages to the user.

Do not silently ignore important failures.

## 10. GitHub Collaboration Rules

There are two developers.

Developer 1: Sofia Eman
Branch: sofia-work

Developer 2: Project Partner
Branch: partner-work

Main branch: main

Rules:

- Each developer must use their own GitHub account.
- Each developer must configure their own repository-level Git identity.
- Never fabricate commit authorship.
- Never use another developer's credentials.
- Never rewrite existing Git history.
- Never force-push.
- Never delete existing branches.
- Never commit generated files unnecessarily.
- Use meaningful commit messages.
- Stage only relevant files.
- Review changes before committing.
- Merge approved work through pull requests.

Before any commit, inspect the configured Git author.

Before any push, verify the current branch, commit author and remote URL.

NEVER execute git push, merge, rebase or force-push without explicit user approval.

## 11. File Ownership and Conflict Prevention

Avoid having both developers modify the same files simultaneously.

Shared files requiring coordination:

- main.dart
- app.dart
- routes.dart
- database_helper.dart
- database_schema.dart
- pubspec.yaml
- shared design system files

Agree on database schemas and service interfaces before parallel feature development.

Each developer should primarily modify their assigned feature directories.

Do not independently redesign shared architecture during feature development.

## 12. Testing Requirements

After implementation:

- Run flutter pub get when dependencies change.
- Run dart format.
- Run flutter analyze.
- Run relevant unit and widget tests.
- Test database CRUD operations.
- Test GPA and CGPA calculations.
- Verify attendance percentage calculations.
- Verify persistence after application restart.

Report actual testing results.

Never claim a test passed unless it was executed successfully.

If testing cannot be performed, explain why.

## 13. Implementation Workflow

Follow this workflow:

PHASE 1 — INSPECTION

Inspect the existing repository and understand its current state.

PHASE 2 — DEVELOPMENT PLAN

Prepare an implementation plan based on the PRD.

Identify:
- Existing files.
- New files.
- Modified files.
- Database changes.
- Dependencies.
- Potential integration conflicts.

PHASE 3 — IMPLEMENTATION

Implement the agreed MVP requirements using modular, maintainable code.

Work in logical feature groups.

Do not unnecessarily rewrite unrelated files.

PHASE 4 — VERIFICATION

Run available tests and static analysis.

Fix errors introduced by your changes.

Verify database persistence and feature functionality.

PHASE 5 — FINAL REPORT

Report:
- Implemented features.
- Created files.
- Modified files.
- Dependencies added.
- Tests executed.
- Test results.
- Remaining limitations.
- Recommended next steps.

## 14. Important Restrictions

- Do not delete existing working code without approval.
- Do not remove existing Git history.
- Do not modify GitHub repository settings.
- Do not change Git credentials.
- Do not push code.
- Do not merge branches.
- Do not fabricate tests.
- Do not add unnecessary features.
- Do not leave core functionality as placeholders.
- Do not sacrifice data integrity for visual appearance.

The objective is a complete, stable and professionally designed MVP with reliable offline functionality.

Prioritize correctness, maintainability and usability over unnecessary complexity.