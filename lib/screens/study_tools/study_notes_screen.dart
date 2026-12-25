import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/study_note.dart';
import '../../services/course_service.dart';
import '../../services/study_notes_service.dart';

class StudyNotesScreen extends StatefulWidget {
  const StudyNotesScreen({super.key});
  @override
  State<StudyNotesScreen> createState() => _StudyNotesScreenState();
}

class _StudyNotesScreenState extends State<StudyNotesScreen> {
  final _courseService = CourseService();
  final _notesService = StudyNotesService();
  final _searchController = TextEditingController();
  List<Course> _courses = const [];
  List<StudyNote> _notes = const [];
  int? _selectedCourseId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final courses = await _courseService.getAllCourses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _selectedCourseId = courses.isEmpty
            ? null
            : (_selectedCourseId ?? courses.first.id);
        _loading = false;
      });
      await _loadNotes();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadNotes() async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    try {
      final notes = await _notesService.getNotes(
        courseId,
        search: _searchController.text,
      );
      if (!mounted) return;
      setState(() => _notes = notes);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _openNote([StudyNote? existing]) async {
    if (_selectedCourseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a course before creating notes')),
      );
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _NoteForm(
        service: _notesService,
        courseId: _selectedCourseId!,
        existing: existing,
      ),
    );
    if (saved == true) await _loadNotes();
  }

  Future<void> _delete(StudyNote note) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Note',
      message: 'Delete "${note.title}"?',
    );
    if (!confirmed) return;
    await _notesService.deleteNote(note.id!);
    await _loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load Notes',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadCourses,
      );
    }
    if (_courses.isEmpty) {
      return const EmptyStateView(
        icon: Icons.menu_book_rounded,
        title: 'No Subjects Available',
        message: 'Add courses in the Courses tab to create subject-wise notes.',
      );
    }
    final subjectName =
        _courses
            .where((course) => course.id == _selectedCourseId)
            .map((course) => course.name)
            .firstOrNull ??
        'Subject';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subject Notes'),
        actions: [
          IconButton(
            onPressed: () => _openNote(),
            tooltip: 'Add note',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final course in _courses)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(course.name),
                      selected: _selectedCourseId == course.id,
                      onSelected: (_) {
                        setState(() => _selectedCourseId = course.id);
                        _loadNotes();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadNotes(),
              decoration: const InputDecoration(
                hintText: 'Search titles and content',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: _notes.isEmpty
                ? EmptyStateView(
                    icon: Icons.notes_rounded,
                    title: _searchController.text.isEmpty
                        ? 'No Notes for $subjectName'
                        : 'No Matching Notes',
                    message: _searchController.text.isEmpty
                        ? 'Create your first note for this subject.'
                        : 'Try a different title or content search.',
                    actionLabel: _searchController.text.isEmpty
                        ? 'Add Note'
                        : null,
                    onAction: _searchController.text.isEmpty
                        ? () => _openNote()
                        : null,
                  )
                : RefreshIndicator(
                    onRefresh: _loadNotes,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      children: [
                        for (final note in _notes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              onTap: () => _openNote(note),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          note.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete note',
                                        onPressed: () => _delete(note),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppTheme.dangerColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    note.content,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NoteForm extends StatefulWidget {
  const _NoteForm({
    required this.service,
    required this.courseId,
    this.existing,
  });
  final StudyNotesService service;
  final int courseId;
  final StudyNote? existing;
  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _content = TextEditingController(text: widget.existing?.content ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final note = StudyNote(
        id: widget.existing?.id,
        courseId: widget.courseId,
        title: _title.text.trim(),
        content: _content.text.trim(),
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (widget.existing == null) {
        await widget.service.addNote(note);
      } else {
        await widget.service.updateNote(note);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add Note' : 'Edit Note',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Note Title'),
                validator: (value) =>
                    value?.trim().isEmpty == true ? 'Title is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _content,
                textCapitalization: TextCapitalization.sentences,
                minLines: 5,
                maxLines: 12,
                decoration: const InputDecoration(
                  labelText: 'Note Content',
                  alignLabelWithHint: true,
                ),
                validator: (value) => value?.trim().isEmpty == true
                    ? 'Content is required'
                    : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : 'Save Note'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
