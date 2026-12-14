import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class AcademicsPage extends StatefulWidget {
  const AcademicsPage({super.key});

  @override
  State<AcademicsPage> createState() => _AcademicsPageState();
}

enum _AcademicTab { subjects, timetable, exams, assignments }

class _SubjectRecord {
  const _SubjectRecord({
    required this.name,
    required this.code,
    required this.category,
    this.id,
  });

  final String name;
  final String code;
  final String category;
  final String? id;
}

class _PeriodRecord {
  const _PeriodRecord({
    required this.label,
    required this.startsAt,
    required this.endsAt,
    required this.type,
    this.id,
  });

  final String label;
  final String startsAt;
  final String endsAt;
  final String type;
  final String? id;
}

class _LessonRecord {
  const _LessonRecord({
    required this.classLabel,
    required this.subject,
    required this.periodLabel,
    required this.weekday,
    required this.room,
    this.id,
  });

  final String classLabel;
  final String subject;
  final String periodLabel;
  final int weekday;
  final String room;
  final String? id;
}

class _ExamRecord {
  const _ExamRecord({
    required this.name,
    required this.startsOn,
    required this.endsOn,
    required this.status,
    this.id,
  });

  _ExamRecord copyWith({String? status}) => _ExamRecord(
        name: name,
        startsOn: startsOn,
        endsOn: endsOn,
        status: status ?? this.status,
        id: id,
      );

  final String name;
  final String startsOn;
  final String endsOn;
  final String status;
  final String? id;
}

class _AssignmentRecord {
  const _AssignmentRecord({
    required this.title,
    required this.classLabel,
    required this.subject,
    required this.dueOn,
    this.instructions,
  });

  final String title;
  final String classLabel;
  final String subject;
  final String dueOn;
  final String? instructions;
}

class _AcademicsPageState extends State<AcademicsPage> {
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  _AcademicTab _tab = _AcademicTab.subjects;
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String? _academicYearId;
  final Map<String, String> _classIds = {};
  final Map<String, String> _subjectIds = {};
  final Map<String, String> _periodIds = {};

  final List<_SubjectRecord> _subjects = [
    const _SubjectRecord(name: 'Mathematics', code: 'MTH301', category: 'core'),
    const _SubjectRecord(name: 'English', code: 'ENG201', category: 'core'),
    const _SubjectRecord(name: 'Science', code: 'SCI202', category: 'core'),
    const _SubjectRecord(
        name: 'Social Studies', code: 'SST203', category: 'core'),
    const _SubjectRecord(
        name: 'Computer Science', code: 'CSC210', category: 'elective'),
    const _SubjectRecord(
        name: 'Visual Arts', code: 'ART104', category: 'co_scholastic'),
  ];

  final List<_PeriodRecord> _periods = [
    const _PeriodRecord(
        label: 'P1', startsAt: '08:00', endsAt: '08:45', type: 'lesson'),
    const _PeriodRecord(label: 'P2', startsAt: '08:50', endsAt: '09:35', type: 'lesson'),
    const _PeriodRecord(label: 'Break', startsAt: '09:35', endsAt: '09:55', type: 'break'),
    const _PeriodRecord(label: 'P3', startsAt: '09:55', endsAt: '10:40', type: 'lesson'),
    const _PeriodRecord(label: 'P4', startsAt: '10:45', endsAt: '11:30', type: 'lesson'),
    const _PeriodRecord(label: 'Lunch', startsAt: '11:30', endsAt: '12:10', type: 'break'),
    const _PeriodRecord(label: 'P5', startsAt: '12:10', endsAt: '12:55', type: 'lesson'),
  ];

  final List<_LessonRecord> _lessons = [
    const _LessonRecord(
        classLabel: 'Grade 8 A',
        subject: 'Mathematics',
        periodLabel: 'P1',
        weekday: 1,
        room: '204'),
    const _LessonRecord(
        classLabel: 'Grade 8 A',
        subject: 'English',
        periodLabel: 'P2',
        weekday: 1,
        room: '204'),
    const _LessonRecord(
        classLabel: 'Grade 7 B',
        subject: 'Science',
        periodLabel: 'P1',
        weekday: 2,
        room: 'Lab 2'),
    const _LessonRecord(
        classLabel: 'Grade 9 A',
        subject: 'Computer Science',
        periodLabel: 'P3',
        weekday: 3,
        room: 'Lab 1'),
    const _LessonRecord(
        classLabel: 'Grade 10 C',
        subject: 'Mathematics',
        periodLabel: 'P2',
        weekday: 4,
        room: '301'),
    const _LessonRecord(
        classLabel: 'Grade 6 A',
        subject: 'Social Studies',
        periodLabel: 'P4',
        weekday: 5,
        room: '112'),
    const _LessonRecord(
        classLabel: 'Grade 5 B',
        subject: 'Visual Arts',
        periodLabel: 'P5',
        weekday: 6,
        room: 'Art room'),
  ];

  final List<_ExamRecord> _exams = [
    const _ExamRecord(
        name: 'Term 1 Examination',
        startsOn: '2026-09-14',
        endsOn: '2026-09-25',
        status: 'published'),
    const _ExamRecord(
        name: 'Mid-Term Examination',
        startsOn: '2026-11-16',
        endsOn: '2026-11-27',
        status: 'marks_entry'),
    const _ExamRecord(
        name: 'Term 2 Unit Test',
        startsOn: '2026-12-15',
        endsOn: '2026-12-19',
        status: 'scheduled'),
    const _ExamRecord(
        name: 'Grade 10 Board Preparation',
        startsOn: '2027-01-11',
        endsOn: '2027-01-23',
        status: 'draft'),
  ];

  final List<_AssignmentRecord> _assignments = [
    const _AssignmentRecord(
        title: 'Algebra worksheet 4',
        classLabel: 'Grade 8 A',
        subject: 'Mathematics',
        dueOn: '2026-12-16',
        instructions: 'Solve exercises 1–20 in the workbook.'),
    const _AssignmentRecord(
        title: 'Book review: The Jungle Book',
        classLabel: 'Grade 7 B',
        subject: 'English',
        dueOn: '2026-12-18',
        instructions: 'Write 300 words on the main theme.'),
    const _AssignmentRecord(
        title: 'Science lab report',
        classLabel: 'Grade 9 A',
        subject: 'Science',
        dueOn: '2026-12-19',
        instructions: 'Submit the observation table with the report.'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _live = _api.isLiveMode;
    if (_live) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final years = await _api.get('/academic-years');
      final yearRows = (years['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final currentYear = yearRows.firstWhere(
        (row) => row['is_current'] == true,
        orElse: () => yearRows.isEmpty ? <String, dynamic>{} : yearRows.first,
      );
      _academicYearId = currentYear['academic_year_id']?.toString();

      final classes = await _api.get('/classes');
      _classIds.clear();
      for (final row in (classes['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()) {
        final label = [
          row['name']?.toString() ?? '',
          row['section']?.toString() ?? '',
        ].where((part) => part.isNotEmpty).join(' ');
        final id = row['class_id']?.toString();
        if (label.isNotEmpty && id != null) _classIds[label] = id;
      }

      final subjects = await _api.get('/subjects');
      final subjectRows = (subjects['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final periods = await _api.get('/timetable/periods');
      final periodRows = (periods['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final entries = await _api.get('/timetable');
      final entryRows = (entries['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final exams = await _api.get('/exams');
      final examRows = (exams['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final assignments = await _api.get('/assignments');
      final assignmentRows = (assignments['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      if (!mounted) return;
      setState(() {
        _subjects
          ..clear()
          ..addAll(subjectRows.map((row) {
            final record = _SubjectRecord(
              name: row['name']?.toString() ?? 'Untitled subject',
              code: row['code']?.toString() ?? '',
              category: row['category']?.toString() ?? 'core',
              id: row['subject_id']?.toString(),
            );
            if (record.id != null) _subjectIds[record.name] = record.id!;
            return record;
          }));
        _periods
          ..clear()
          ..addAll(periodRows.map((row) {
            final record = _PeriodRecord(
              label: row['label']?.toString() ?? 'Period',
              startsAt: kitTime(row['starts_at']),
              endsAt: kitTime(row['ends_at']),
              type: row['period_type']?.toString() ?? 'lesson',
              id: row['period_id']?.toString(),
            );
            if (record.id != null) _periodIds[record.label] = record.id!;
            return record;
          }));
        _lessons
          ..clear()
          ..addAll(entryRows.map((row) {
            final className = row['class_name']?.toString() ?? '';
            final section = row['section']?.toString() ?? '';
            return _LessonRecord(
              classLabel:
                  [className, section].where((p) => p.isNotEmpty).join(' '),
              subject: row['subject_name']?.toString() ?? '',
              periodLabel: row['period_label']?.toString() ?? '',
              weekday: (row['weekday'] as num?)?.toInt() ?? 1,
              room: row['room']?.toString() ?? '—',
              id: row['timetable_entry_id']?.toString(),
            );
          }));
        _exams
          ..clear()
          ..addAll(examRows.map((row) => _ExamRecord(
                name: row['name']?.toString() ?? 'Examination',
                startsOn: row['starts_on']?.toString() ?? '',
                endsOn: row['ends_on']?.toString() ?? '',
                status: row['status']?.toString() ?? 'draft',
                id: row['exam_id']?.toString(),
              )));
        _assignments
          ..clear()
          ..addAll(assignmentRows.map((row) {
            final className = row['class_name']?.toString() ?? '';
            final section = row['section']?.toString() ?? '';
            return _AssignmentRecord(
              title: row['title']?.toString() ?? 'Assignment',
              classLabel:
                  [className, section].where((p) => p.isNotEmpty).join(' '),
              subject: row['subject_name']?.toString() ?? '',
              dueOn: row['due_at']?.toString() ?? '',
              instructions: row['instructions']?.toString(),
            );
          }));
        _loading = false;
      });
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  List<String> get _classOptions {
    final options = _live && _classIds.isNotEmpty
        ? _classIds.keys.toList()
        : _lessons.map((lesson) => lesson.classLabel).toSet().toList();
    return options..sort();
  }

  List<String> get _subjectOptions =>
      _subjects.map((subject) => subject.name).toList()..sort();

  List<String> get _periodOptions =>
      _periods.map((period) => period.label).toList();

  Future<void> _addSubject() async {
    final name = TextEditingController();
    final code = TextEditingController();
    var category = 'core';
    final saved = await showKitForm(
      context: context,
      controllers: [name, code],
      title: 'New subject',
      subtitle: 'Subjects are shared across classes in the academic year.',
      fields: [
        KitField(
          label: 'Subject name',
          controller: name,
          hintText: 'Mathematics',
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a subject name.' : null,
        ),
        KitField(
          label: 'Subject code',
          controller: code,
          hintText: 'MTH301',
        ),
        KitSelect(
          label: 'Category',
          value: category,
          options: const ['core', 'elective', 'co_scholastic'],
          onChanged: (value) => category = value ?? 'core',
        ),
      ],
      onSubmit: () async {
        final label = name.text.trim();
        if (_live) {
          if (_academicYearId == null) {
            throw 'No academic year found. Create one in Settings first.';
          }
          final response = await _api.post('/subjects', body: {
            'academicYearId': _academicYearId,
            'name': label,
            'code': code.text.trim().isEmpty ? null : code.text.trim(),
            'category': category,
          });
          final row = response['data'] as Map<String, dynamic>?;
          final record = _SubjectRecord(
            name: row?['name']?.toString() ?? label,
            code: row?['code']?.toString() ?? code.text.trim(),
            category: row?['category']?.toString() ?? category,
            id: row?['subject_id']?.toString(),
          );
          if (record.id != null) _subjectIds[record.name] = record.id!;
          setState(() => _subjects.add(record));
        } else {
          setState(() => _subjects.add(_SubjectRecord(
                name: label,
                code: code.text.trim(),
                category: category,
              )));
        }
      },
    );
    if (saved) _notify('Subject added.');
  }

  Future<void> _addPeriod() async {
    final label = TextEditingController();
    final starts = TextEditingController(text: '13:00');
    final ends = TextEditingController(text: '13:45');
    var type = 'lesson';
    final saved = await showKitForm(
      context: context,
      controllers: [label, starts, ends],
      title: 'New timetable period',
      subtitle: 'Periods define the daily rhythm used by every class.',
      fields: [
        KitField(
          label: 'Period label',
          controller: label,
          hintText: 'P6',
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a label.' : null,
        ),
        Row(children: [
          Expanded(
            child: KitField(
              label: 'Starts at',
              controller: starts,
              hintText: '08:00',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Ends at',
              controller: ends,
              hintText: '08:45',
            ),
          ),
        ]),
        KitSelect(
          label: 'Period type',
          value: type,
          options: const ['lesson', 'break', 'assembly'],
          onChanged: (value) => type = value ?? 'lesson',
        ),
      ],
      onSubmit: () async {
        if (_live) {
          final response = await _api.post('/timetable/periods', body: {
            'label': label.text.trim(),
            'startsAt': starts.text.trim(),
            'endsAt': ends.text.trim(),
            'periodType': type,
          });
          final row = response['data'] as Map<String, dynamic>?;
          final record = _PeriodRecord(
            label: row?['label']?.toString() ?? label.text.trim(),
            startsAt: kitTime(row?['starts_at'] ?? starts.text.trim()),
            endsAt: kitTime(row?['ends_at'] ?? ends.text.trim()),
            type: row?['period_type']?.toString() ?? type,
            id: row?['period_id']?.toString(),
          );
          if (record.id != null) _periodIds[record.label] = record.id!;
          setState(() => _periods.add(record));
        } else {
          setState(() => _periods.add(_PeriodRecord(
                label: label.text.trim(),
                startsAt: starts.text.trim(),
                endsAt: ends.text.trim(),
                type: type,
              )));
        }
      },
    );
    if (saved) _notify('Timetable period added.');
  }

  Future<void> _addLesson() async {
    final classOptions = _classOptions;
    final subjectOptions = _subjectOptions;
    final periodOptions = _periodOptions;
    if (classOptions.isEmpty || subjectOptions.isEmpty) {
      _notify('Add a class and a subject before scheduling a lesson.');
      return;
    }
    var className = classOptions.first;
    var subject = subjectOptions.first;
    var periodLabel = periodOptions.isEmpty ? 'P1' : periodOptions.first;
    var weekday = 1;
    final room = TextEditingController();
    final saved = await showKitForm(
      context: context,
      controllers: [room],
      title: 'Schedule a lesson',
      subtitle:
          'The API rejects a class, teacher or room clash in the same period.',
      fields: [
        KitSelect(
          label: 'Class',
          value: className,
          options: classOptions,
          onChanged: (value) => className = value ?? className,
        ),
        KitSelect(
          label: 'Subject',
          value: subject,
          options: subjectOptions,
          onChanged: (value) => subject = value ?? subject,
        ),
        KitSelect(
          label: 'Period',
          value: periodLabel,
          options: periodOptions,
          onChanged: (value) => periodLabel = value ?? periodLabel,
        ),
        KitSelect(
          label: 'Weekday',
          value: _weekdays[weekday - 1],
          options: _weekdays,
          onChanged: (value) =>
              weekday = _weekdays.indexOf(value ?? 'Monday') + 1,
        ),
        KitField(label: 'Room', controller: room, hintText: '204 / Lab 2'),
      ],
      onSubmit: () async {
        if (_live) {
          final classId = _classIds[className];
          final subjectId =
              _subjectIds[subject] ?? _subjectIds[subjectOptions.first];
          final periodId = _periodIds[periodLabel];
          if (classId == null || subjectId == null || periodId == null) {
            throw 'Pick a class, subject and period that exist in the API.';
          }
          final response = await _api.post('/timetable', body: {
            'classId': classId,
            'subjectId': subjectId,
            'periodId': periodId,
            'weekday': weekday,
            'room': room.text.trim().isEmpty ? null : room.text.trim(),
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _lessons.add(_LessonRecord(
                classLabel: className,
                subject: subject,
                periodLabel: periodLabel,
                weekday: weekday,
                room: row?['room']?.toString() ?? room.text.trim(),
                id: row?['timetable_entry_id']?.toString(),
              )));
        } else {
          setState(() => _lessons.add(_LessonRecord(
                classLabel: className,
                subject: subject,
                periodLabel: periodLabel,
                weekday: weekday,
                room: room.text.trim().isEmpty ? '—' : room.text.trim(),
              )));
        }
      },
    );
    if (saved) _notify('Lesson scheduled.');
  }

  Future<void> _addExam() async {
    final name = TextEditingController(text: 'Term Examination');
    var startsOn = DateTime.now();
    var endsOn = DateTime.now().add(const Duration(days: 5));
    final saved = await showKitForm(
      context: context,
      controllers: [name],
      title: 'Create an examination',
      subtitle: 'New exams begin in the draft state.',
      fields: [
        KitField(
          label: 'Exam name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter an exam name.' : null,
        ),
        KitDateField(
          label: 'Starts on',
          initial: startsOn,
          onChanged: (value) => startsOn = value,
        ),
        KitDateField(
          label: 'Ends on',
          initial: endsOn,
          onChanged: (value) => endsOn = value,
        ),
      ],
      onSubmit: () async {
        if (_live) {
          if (_academicYearId == null) {
            throw 'No academic year found. Create one in Settings first.';
          }
          final response = await _api.post('/exams', body: {
            'academicYearId': _academicYearId,
            'name': name.text.trim(),
            'startsOn': _isoDate(startsOn),
            'endsOn': _isoDate(endsOn),
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _exams.insert(
                0,
                _ExamRecord(
                  name: row?['name']?.toString() ?? name.text.trim(),
                  startsOn: row?['starts_on']?.toString() ?? _isoDate(startsOn),
                  endsOn: row?['ends_on']?.toString() ?? _isoDate(endsOn),
                  status: row?['status']?.toString() ?? 'scheduled',
                  id: row?['exam_id']?.toString(),
                ),
              ));
        } else {
          setState(() => _exams.insert(
                0,
                _ExamRecord(
                  name: name.text.trim(),
                  startsOn: _isoDate(startsOn),
                  endsOn: _isoDate(endsOn),
                  status: 'scheduled',
                ),
              ));
        }
      },
    );
    if (saved) _notify('Examination created.');
  }

  Future<void> _addAssignment() async {
    final classOptions = _classOptions;
    final subjectOptions = _subjectOptions;
    if (classOptions.isEmpty || subjectOptions.isEmpty) {
      _notify('Add a class and a subject before creating an assignment.');
      return;
    }
    final title = TextEditingController();
    final instructions = TextEditingController();
    var className = classOptions.first;
    var subject = subjectOptions.first;
    var dueOn = DateTime.now().add(const Duration(days: 3));
    final saved = await showKitForm(
      context: context,
      controllers: [title, instructions],
      title: 'New class assignment',
      subtitle: 'Assignments appear in the class learning workspace.',
      fields: [
        KitField(
          label: 'Title',
          controller: title,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a title.' : null,
        ),
        KitSelect(
          label: 'Class',
          value: className,
          options: classOptions,
          onChanged: (value) => className = value ?? className,
        ),
        KitSelect(
          label: 'Subject',
          value: subject,
          options: subjectOptions,
          onChanged: (value) => subject = value ?? subject,
        ),
        KitDateField(
          label: 'Due on',
          initial: dueOn,
          onChanged: (value) => dueOn = value,
        ),
        KitField(
          label: 'Instructions',
          controller: instructions,
          maxLines: 3,
          hintText: 'What should students submit?',
        ),
      ],
      onSubmit: () async {
        final dueAt = '${_isoDate(dueOn)}T09:00:00.000Z';
        if (_live) {
          final classId = _classIds[className];
          final subjectId = _subjectIds[subject];
          if (classId == null || subjectId == null) {
            throw 'Pick a class and subject that exist in the API.';
          }
          await _api.post('/assignments', body: {
            'classId': classId,
            'subjectId': subjectId,
            'title': title.text.trim(),
            'instructions': instructions.text.trim().isEmpty
                ? null
                : instructions.text.trim(),
            'dueAt': dueAt,
          });
        }
        setState(() => _assignments.insert(
              0,
              _AssignmentRecord(
                title: title.text.trim(),
                classLabel: className,
                subject: subject,
                dueOn: dueAt,
                instructions: instructions.text.trim().isEmpty
                    ? null
                    : instructions.text.trim(),
              ),
            ));
      },
    );
    if (saved) _notify('Assignment created.');
  }

  Future<void> _advanceExam(_ExamRecord exam, String nextStatus) async {
    if (_live) {
      if (exam.id == null) return;
      try {
        await _api.patch('/exams/${exam.id}/status',
            body: {'status': nextStatus});
      } catch (error) {
        _notify(error.toString());
        return;
      }
    }
    setState(() => _exams[_exams.indexOf(exam)] =
        exam.copyWith(status: nextStatus));
    _notify('Exam moved to ${kitTitleCase(nextStatus)}.');
  }

  Future<void> _resultAction(_ExamRecord exam, String action) async {
    if (!_live || exam.id == null) {
      _notify('Connect the school API to save exam results.');
      return;
    }
    try {
      if (action == 'verify') {
        await _api.post('/exams/${exam.id}/verify-results');
        _notify('Saved marks verified. The exam can now be published.');
      } else {
        await _api.patch('/exams/${exam.id}/status',
            body: {'status': 'published'});
        setState(() => _exams[_exams.indexOf(exam)] =
            exam.copyWith(status: 'published'));
        _notify('Exam results published.');
      }
    } catch (error) {
      _notify(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_live && _loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_live && _error != null) {
      return KitErrorState(message: _error!, onRetry: _load);
    }
    final upcomingExams = _exams
        .where((exam) =>
            exam.status == 'scheduled' || exam.status == 'marks_entry')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Academics',
          subtitle: 'Subjects, timetable, examinations and class assignments',
          actions: [
            FilledButton.icon(
              onPressed: _tab == _AcademicTab.subjects
                  ? _addSubject
                  : _tab == _AcademicTab.exams
                      ? _addExam
                      : _tab == _AcademicTab.assignments
                          ? _addAssignment
                          : _addLesson,
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                _tab == _AcademicTab.subjects
                    ? 'New subject'
                    : _tab == _AcademicTab.exams
                        ? 'New exam'
                        : _tab == _AcademicTab.assignments
                            ? 'New assignment'
                            : 'Add lesson',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: kKitBlue,
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        KitStatGrid(stats: [
          KitStat(
              label: 'Subjects',
              value: '${_subjects.length}',
              icon: Icons.menu_book_outlined,
              color: kKitBlue,
              caption: 'in the active academic year'),
          KitStat(
              label: 'Weekly lessons',
              value: '${_lessons.length}',
              icon: Icons.calendar_view_week_outlined,
              color: kKitPurple,
              caption: 'scheduled periods'),
          KitStat(
              label: 'Open exams',
              value: '$upcomingExams',
              icon: Icons.assignment_outlined,
              color: kKitAmber,
              caption: 'scheduled or marking'),
          KitStat(
              label: 'Assignments',
              value: '${_assignments.length}',
              icon: Icons.edit_document,
              color: kKitGreen,
              caption: 'shared with classes'),
        ]),
        const SizedBox(height: 18),
        KitSegmented(
          options: const ['Subjects', 'Timetable', 'Exams', 'Assignments'],
          selected: _tabLabel,
          onSelected: (value) => setState(() {
            _tab = _AcademicTab.values[
                const ['Subjects', 'Timetable', 'Exams', 'Assignments']
                    .indexOf(value)];
          }),
        ),
        const SizedBox(height: 16),
        if (_tab == _AcademicTab.subjects) _buildSubjects(),
        if (_tab == _AcademicTab.timetable) _buildTimetable(),
        if (_tab == _AcademicTab.exams) _buildExams(),
        if (_tab == _AcademicTab.assignments) _buildAssignments(),
        const SizedBox(height: 16),
        KitModeNote(
          live: _live,
          demoMessage:
              'Demo preview · Subjects, lessons and exam dates are sample data. Saving keeps changes for this session only.',
          liveMessage:
              'Live workspace · Academic records are read from and written to the school API.',
        ),
      ],
    );
  }

  String get _tabLabel => const ['Subjects', 'Timetable', 'Exams', 'Assignments']
      [_tab.index];

  Widget _buildSubjects() {
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 1050 ? 3 : box.maxWidth >= 700 ? 2 : 1;
      const gap = 14.0;
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final subject in _subjects)
            SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: kitPanelDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: kKitBlue.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.auto_stories_outlined,
                            size: 18, color: kKitBlue),
                      ),
                      const Spacer(),
                      KitBadge(
                        label: kitTitleCase(subject.category),
                        color: subject.category == 'elective'
                            ? kKitPurple
                            : subject.category == 'co_scholastic'
                                ? kKitAmber
                                : kKitBlue,
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Text(subject.name,
                        style: TextStyle(
                            color: context.kitInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      subject.code.isEmpty ? 'No code' : subject.code,
                      style: TextStyle(
                          color: context.kitSubtle, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildTimetable() {
    final periods = _periods.isEmpty
        ? const [
            _PeriodRecord(
                label: 'P1', startsAt: '08:00', endsAt: '08:45', type: 'lesson')
          ]
        : _periods;
    return Column(
      children: [
        KitPanel(
          title: 'Weekly timetable',
          subtitle: 'Lessons for every class in one grid',
          trailing: TextButton.icon(
            onPressed: _addPeriod,
            icon: const Icon(Icons.schedule, size: 16),
            label: const Text('Add period'),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: _lessons.isEmpty
              ? const KitEmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'No lessons scheduled',
                  message:
                      'Add a lesson to build the weekly timetable for your classes.',
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const SizedBox(width: 96),
                        for (final day in _weekdays)
                          Container(
                            width: 138,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            child: Text(
                              day.substring(0, 3).toUpperCase(),
                              style: TextStyle(
                                color: context.kitSubtle,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .8,
                              ),
                            ),
                          ),
                      ]),
                      const KitDivider(),
                      for (final period in periods)
                        _TimetableRow(
                          period: period,
                          days: _weekdays,
                          lessonAt: (weekday) {
                            for (final lesson in _lessons) {
                              if (lesson.weekday == weekday &&
                                  lesson.periodLabel == period.label) {
                                return lesson;
                              }
                            }
                            return null;
                          },
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildExams() {
    return KitPanel(
      title: 'Examinations',
      subtitle: 'Lifecycle: draft → scheduled → marks entry → published',
      trailing: TextButton.icon(
        onPressed: _addExam,
        icon: const Icon(Icons.add, size: 16),
        label: const Text('New exam'),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _exams.length; i++) ...[
            if (i > 0) const KitDivider(),
            _ExamRow(
              exam: _exams[i],
              onAdvance: _advanceExam,
              onResultAction: _resultAction,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssignments() {
    return KitPanel(
      title: 'Class assignments',
      subtitle: 'Learning tasks shared with students',
      trailing: TextButton.icon(
        onPressed: _addAssignment,
        icon: const Icon(Icons.add, size: 16),
        label: const Text('New assignment'),
      ),
      child: _assignments.isEmpty
          ? const KitEmptyState(
              icon: Icons.edit_note_outlined,
              title: 'No assignments yet',
              message:
                  'Create a task, set a due date and share it with a class.',
            )
          : Column(
              children: [
                for (var i = 0; i < _assignments.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  KitRecordRow(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: kKitGreen.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.assignment_outlined,
                          size: 18, color: kKitGreen),
                    ),
                    title: _assignments[i].title,
                    subtitle: _assignments[i].instructions,
                    meta: [
                      KitBadge(
                          label: _assignments[i].classLabel,
                          color: kKitBlue),
                      KitBadge(
                          label: _assignments[i].subject,
                          color: kKitPurple),
                      KitBadge(
                        label: 'Due ${kitDate(_assignments[i].dueOn)}',
                        color: kKitAmber,
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

String _isoDate(DateTime value) =>
    value.toIso8601String().substring(0, 10);

class _TimetableRow extends StatelessWidget {
  const _TimetableRow({
    required this.period,
    required this.days,
    required this.lessonAt,
  });

  final _PeriodRecord period;
  final List<String> days;
  final _LessonRecord? Function(int weekday) lessonAt;

  @override
  Widget build(BuildContext context) {
    final isBreak = period.type != 'lesson';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(period.label,
                    style: TextStyle(
                        color: context.kitInk,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${period.startsAt}–${period.endsAt}',
                  style: TextStyle(color: context.kitSubtle, fontSize: 9.5),
                ),
              ],
            ),
          ),
        ),
        for (var day = 1; day <= days.length; day++)
          Container(
            width: 138,
            height: 58,
            margin: const EdgeInsets.all(3),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isBreak
                  ? context.kitCanvas
                  : lessonAt(day) == null
                      ? context.kitSurface
                      : kKitBlue.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: lessonAt(day) == null
                      ? context.kitLine
                      : context.kitWashLine(kKitBlue)),
            ),
            child: isBreak
                ? Center(
                    child: Text(
                      period.type == 'assembly' ? 'Assembly' : 'Break',
                      style: TextStyle(color: context.kitSubtle, fontSize: 9.5),
                    ),
                  )
                : lessonAt(day) == null
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lessonAt(day)!.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.kitInk,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${lessonAt(day)!.classLabel} · ${lessonAt(day)!.room}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.kitSubtle, fontSize: 9),
                          ),
                        ],
                      ),
          ),
      ],
    );
  }
}

class _ExamRow extends StatelessWidget {
  const _ExamRow({
    required this.exam,
    required this.onAdvance,
    required this.onResultAction,
  });

  final _ExamRecord exam;
  final Future<void> Function(_ExamRecord exam, String status) onAdvance;
  final Future<void> Function(_ExamRecord exam, String action) onResultAction;

  static const _next = <String, String>{
    'draft': 'scheduled',
    'scheduled': 'marks_entry',
    'marks_entry': 'published',
  };

  Color get _color {
    switch (exam.status) {
      case 'published':
        return kKitGreen;
      case 'marks_entry':
        return kKitBlue;
      case 'scheduled':
        return kKitAmber;
      case 'cancelled':
        return kKitRed;
      default:
        return const Color(0xFF718096);
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = _next[exam.status];
    return KitRecordRow(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.assignment_outlined, size: 19, color: _color),
      ),
      title: exam.name,
      subtitle: '${kitDate(exam.startsOn)} → ${kitDate(exam.endsOn)}',
      meta: [
        KitBadge(label: kitTitleCase(exam.status), color: _color),
        if (exam.status == 'marks_entry')
          KitBadge(label: 'Verify before publish', color: context.kitSubtle),
      ],
      trailing: PopupMenuButton<String>(
        tooltip: 'Exam actions',
        onSelected: (value) {
          if (value == 'verify' || value == 'publish') {
            onResultAction(exam, value);
          } else {
            onAdvance(exam, value);
          }
        },
        itemBuilder: (_) => [
          if (next != null)
            PopupMenuItem(
              value: next,
              child: Text('Move to ${kitTitleCase(next)}'),
            ),
          if (exam.status == 'marks_entry')
            const PopupMenuItem(value: 'verify', child: Text('Verify marks')),
          if (exam.status == 'marks_entry')
            const PopupMenuItem(
                value: 'publish', child: Text('Publish results')),
          if (exam.status == 'draft' || exam.status == 'scheduled')
            const PopupMenuItem(value: 'cancelled', child: Text('Cancel exam')),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: context.kitLine),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Text('Manage',
                style: TextStyle(
                    color: context.kitInk,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
            SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 15, color: context.kitSubtle),
          ]),
        ),
      ),
    );
  }
}
