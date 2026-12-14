import 'package:flutter/material.dart';

import '../../widgets/module_kit.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';

const _studentBlue = Color(0xFF2864E8);

class StudentRecord {
  const StudentRecord({
    required this.name,
    required this.id,
    required this.grade,
    required this.section,
    required this.guardian,
    required this.status,
    this.recordId,
    this.dateOfBirth,
    this.gender,
  });

  final String name;
  final String id;
  final String grade;
  final String section;
  final String guardian;
  final String status;
  final String? recordId;
  final String? dateOfBirth;
  final String? gender;
}

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _apiMode = false;
  bool _loading = false;
  String? _apiError;
  final Map<String, String> _classes = {};
  String _grade = 'All grades';
  final List<StudentRecord> _students = [
    const StudentRecord(
        name: 'Aarav Patel',
        id: 'EN-2026-1042',
        grade: 'Grade 6',
        section: 'A',
        guardian: 'Kiran Patel',
        status: 'Active'),
    const StudentRecord(
        name: 'Meera Shah',
        id: 'EN-2026-1038',
        grade: 'Grade 8',
        section: 'B',
        guardian: 'Nisha Shah',
        status: 'Active'),
    const StudentRecord(
        name: 'Ishaan Kulkarni',
        id: 'EN-2026-1029',
        grade: 'Grade 4',
        section: 'A',
        guardian: 'Rohit Kulkarni',
        status: 'Active'),
    const StudentRecord(
        name: 'Anaya Deshmukh',
        id: 'EN-2026-1017',
        grade: 'Grade 10',
        section: 'C',
        guardian: 'Sonal Deshmukh',
        status: 'Pending'),
    const StudentRecord(
        name: 'Kabir Joshi',
        id: 'EN-2026-1009',
        grade: 'Grade 7',
        section: 'A',
        guardian: 'Amit Joshi',
        status: 'Active'),
    const StudentRecord(
        name: 'Sara Fernandes',
        id: 'EN-2026-0994',
        grade: 'Grade 5',
        section: 'B',
        guardian: 'Lena Fernandes',
        status: 'Active'),
    const StudentRecord(
        name: 'Reyansh Gupta',
        id: 'EN-2026-0981',
        grade: 'Grade 9',
        section: 'A',
        guardian: 'Neha Gupta',
        status: 'Pending'),
    const StudentRecord(
        name: 'Diya Nair',
        id: 'EN-2026-0968',
        grade: 'Grade 3',
        section: 'C',
        guardian: 'Suresh Nair',
        status: 'Active'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _apiMode = _api.isLiveMode;
    if (_apiMode) {
      _students.clear();
      _loadClasses().then((_) => _loadStudents());
    }
  }

  Future<void> _loadClasses() async {
    try {
      final response = await _api.get('/classes');
      _classes.clear();
      for (final row in (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()) {
        final className = row['name']?.toString() ?? '';
        final section = row['section']?.toString() ?? '';
        final label =
            [className, section].where((part) => part.isNotEmpty).join(' ');
        final id = row['class_id']?.toString();
        if (label.isNotEmpty && id != null) _classes[label] = id;
      }
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
    }
  }

  Future<void> _loadStudents() async {
    setState(() {
      _loading = true;
      _apiError = null;
    });
    try {
      final response = await _api.get('/students');
      final rows = (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) {
        final first = row['first_name'] as String? ?? '';
        final last = row['last_name'] as String? ?? '';
        return StudentRecord(
          name: '$first $last'.trim(),
          id: row['enrollment_number'] as String? ?? '',
          grade: row['class_name'] as String? ?? 'Unassigned',
          section: row['section'] as String? ?? '',
          guardian: row['guardian_name'] as String? ?? '—',
          status: (row['status'] as String? ?? 'active') == 'active'
              ? 'Active'
              : 'Pending',
          recordId: row['student_id'] as String?,
          dateOfBirth: row['date_of_birth'] as String?,
          gender: row['gender'] as String?,
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _students
          ..clear()
          ..addAll(rows);
        _loading = false;
      });
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _apiError = error.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_apiMode && _loading)
      return const Center(child: CircularProgressIndicator());
    if (_apiMode && _apiError != null) {
      return _ApiErrorState(message: _apiError!, onRetry: _loadStudents);
    }
    final gradeOptions = <String>[
      'All grades',
      ...(_apiMode && _classes.isNotEmpty
          ? _classes.keys
          : List.generate(10, (i) => 'Grade ${i + 1}')),
    ];
    final gradeValue = gradeOptions.contains(_grade) ? _grade : 'All grades';
    final query = _search.text.toLowerCase().trim();
    final filtered = _students.where((student) {
      final gradeMatches =
          gradeValue == 'All grades' || student.grade == gradeValue;
      final queryMatches = query.isEmpty ||
          student.name.toLowerCase().contains(query) ||
          student.id.toLowerCase().contains(query) ||
          student.guardian.toLowerCase().contains(query);
      return gradeMatches && queryMatches;
    }).toList();
    final width = MediaQuery.sizeOf(context).width;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        final title = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Students',
                  style: TextStyle(
                      color: context.kitInk,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6)),
              SizedBox(height: 6),
              Text('Student records and guardian contacts',
                  style: TextStyle(color: context.kitSubtle, fontSize: 13)),
            ]);
        final actions = Row(mainAxisSize: MainAxisSize.min, children: [
          OutlinedButton.icon(
            onPressed: () => _message(
                'Import will be available when school data is connected.'),
            icon: const Icon(Icons.upload_file_outlined, size: 17),
            label: const Text('Import'),
            style: OutlinedButton.styleFrom(
                foregroundColor: context.kitInk,
                side: BorderSide(color: context.kitLine),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _addStudent,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add student'),
            style: FilledButton.styleFrom(
                backgroundColor: _studentBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13)),
          ),
        ]);
        if (box.maxWidth < 650)
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 14), actions]);
        return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Expanded(child: title), actions]);
      }),
      const SizedBox(height: 22),
      Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: width < 600 ? double.infinity : 330,
              height: 44,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search name, student ID, guardian...',
                  hintStyle:
                      TextStyle(color: context.kitSubtle, fontSize: 11),
                  prefixIcon:
                      Icon(Icons.search, size: 18, color: context.kitSubtle),
                  filled: true,
                  fillColor: context.kitSurface,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.kitLine)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.kitLine)),
                ),
              ),
            ),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  color: context.kitSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.kitLine)),
              child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                value: gradeValue,
                style: TextStyle(color: context.kitInk, fontSize: 12),
                items: gradeOptions
                    .map((grade) =>
                        DropdownMenuItem(value: grade, child: Text(grade)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _grade = value ?? 'All grades'),
              )),
            ),
            Text('${filtered.length} students',
                style: TextStyle(color: context.kitSubtle, fontSize: 12)),
          ]),
      const SizedBox(height: 16),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
            color: context.kitSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.kitLine)),
        child: filtered.isEmpty
            ? Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                    child: Text('No students match your search.',
                        style: TextStyle(color: context.kitSubtle))))
            : width < 760
                ? Column(children: [
                    for (var i = 0; i < filtered.length; i++)
                      _MobileStudent(
                          student: filtered[i],
                          divider: i < filtered.length - 1,
                          onTap: () => _showDetails(filtered[i]))
                  ])
                : _StudentTable(students: filtered, onSelect: _showDetails),
      ),
      const SizedBox(height: 16),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
            color: context.kitWash(kKitAmber),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.kitWashLine(kKitAmber))),
        child: Row(children: [
          Icon(Icons.visibility_outlined, size: 16, color: Color(0xFF9D7628)),
          SizedBox(width: 9),
          Expanded(
              child: Text(
                  _apiMode
                      ? 'Live school data · Student records are loaded from the school API.'
                      : 'Demo preview · Student records are sample data and are not saved to a school database.',
                  style: TextStyle(color: Color(0xFF836A38), fontSize: 11)))
        ]),
      ),
    ]);
  }

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));

  Future<void> _addStudent() async {
    final name = TextEditingController();
    final guardian = TextEditingController();
    final dateOfBirth = TextEditingController(text: '2018-01-01');
    var grade = _classes.isEmpty ? 'Grade 1' : _classes.keys.first;
    var gender = 'unspecified';
    final record = await showDialog<StudentRecord>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
                title: Text(_apiMode ? 'Add a student' : 'Add a demo student'),
                content: SizedBox(
                    width: 420,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: name,
                          autofocus: true,
                          decoration:
                              const InputDecoration(labelText: 'Student name')),
                      const SizedBox(height: 14),
                      TextField(
                          controller: dateOfBirth,
                          decoration: const InputDecoration(
                              labelText: 'Date of birth (YYYY-MM-DD)')),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                          initialValue: gender,
                          decoration:
                              const InputDecoration(labelText: 'Gender'),
                          items: const [
                            DropdownMenuItem(
                                value: 'unspecified',
                                child: Text('Prefer not to say')),
                            DropdownMenuItem(
                                value: 'female', child: Text('Female')),
                            DropdownMenuItem(
                                value: 'male', child: Text('Male')),
                            DropdownMenuItem(
                                value: 'other', child: Text('Other')),
                          ],
                          onChanged: (value) =>
                              refresh(() => gender = value ?? gender)),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                          initialValue: grade,
                          decoration: const InputDecoration(labelText: 'Grade'),
                          items: (_apiMode && _classes.isNotEmpty
                                  ? _classes.keys.toList()
                                  : List.generate(10, (i) => 'Grade ${i + 1}'))
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (value) =>
                              refresh(() => grade = value ?? grade)),
                      const SizedBox(height: 14),
                      TextField(
                          controller: guardian,
                          decoration: const InputDecoration(
                              labelText: 'Guardian name')),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        if (name.text.trim().isEmpty ||
                            guardian.text.trim().isEmpty) return;
                        final suffix =
                            DateTime.now().millisecondsSinceEpoch.toString();
                        Navigator.pop(
                            dialogContext,
                            StudentRecord(
                                name: name.text.trim(),
                                id: 'DEMO-${suffix.substring(suffix.length - 5)}',
                                grade: grade,
                                section: 'A',
                                guardian: guardian.text.trim(),
                                status: 'Pending',
                                dateOfBirth: dateOfBirth.text.trim(),
                                gender: gender));
                      },
                      child: Text(_apiMode ? 'Save student' : 'Add to demo')),
                ],
              )),
    );
    if (record == null || !mounted) return;
    if (_apiMode) {
      try {
        final parts = record.name.split(RegExp(r'\s+'));
        final response = await _api.post('/students', body: {
          'firstName': parts.first,
          'lastName': parts.skip(1).join(' '),
          'dateOfBirth': record.dateOfBirth,
          'gender': record.gender,
        });
        final data = response['data'] as Map<String, dynamic>;
        final studentId = data['student_id'] as String;
        final classId = _classes[record.grade];
        if (classId != null) {
          await _api.patch('/students/$studentId', body: {'classId': classId});
        }
        if (record.guardian.isNotEmpty) {
          await _api.post('/students/$studentId/guardians', body: {
            'fullName': record.guardian,
            'relationType': 'guardian',
            'isPrimary': true,
          });
        }
        await _loadStudents();
        _message('Student saved to the school database.');
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
        if (mounted) _message('Student could not be saved: $error');
      }
    } else {
      setState(() => _students.insert(0, record));
    }
  }

  void _showDetails(StudentRecord student) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
            title: Text(student.name),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow('Student ID', student.id),
                  _DetailRow('Class', '${student.grade} ${student.section}'),
                  _DetailRow('Guardian', student.guardian),
                  _DetailRow('Status', student.status),
                ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'))
            ],
          ));
}

class _ApiErrorState extends StatelessWidget {
  const _ApiErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_outlined,
                size: 36, color: context.kitSubtle),
            const SizedBox(height: 12),
            const Text('Could not load school data',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.kitSubtle)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry')),
          ]),
        ),
      );
}

class _StudentTable extends StatelessWidget {
  const _StudentTable({required this.students, required this.onSelect});
  final List<StudentRecord> students;
  final ValueChanged<StudentRecord> onSelect;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 48,
          dataRowMinHeight: 62,
          dataRowMaxHeight: 62,
          horizontalMargin: 22,
          columnSpacing: 34,
          headingTextStyle: TextStyle(
              color: context.kitSubtle, fontSize: 10, fontWeight: FontWeight.w700),
          columns: const [
            DataColumn(label: Text('STUDENT')),
            DataColumn(label: Text('STUDENT ID')),
            DataColumn(label: Text('CLASS')),
            DataColumn(label: Text('GUARDIAN')),
            DataColumn(label: Text('STATUS')),
            DataColumn(label: Text(''))
          ],
          rows: students
              .map((student) => DataRow(cells: [
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      CircleAvatar(
                          radius: 16,
                          backgroundColor: context.kitWash(kKitBlue),
                          child: Text(
                              student.name
                                  .split(' ')
                                  .map((part) => part[0])
                                  .take(2)
                                  .join(),
                              style: const TextStyle(
                                  color: _studentBlue,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700))),
                      const SizedBox(width: 10),
                      Text(student.name,
                          style: TextStyle(
                              color: context.kitInk,
                              fontSize: 11,
                              fontWeight: FontWeight.w600))
                    ])),
                    DataCell(Text(student.id,
                        style: TextStyle(
                            color: context.kitSubtle, fontSize: 11))),
                    DataCell(Text('${student.grade} ${student.section}',
                        style: TextStyle(
                            color: context.kitInk, fontSize: 11))),
                    DataCell(Text(student.guardian,
                        style: TextStyle(
                            color: context.kitSubtle, fontSize: 11))),
                    DataCell(_StatusPill(student.status)),
                    DataCell(IconButton(
                        tooltip: 'View student details',
                        onPressed: () => onSelect(student),
                        icon: Icon(Icons.more_horiz,
                            size: 19, color: context.kitSubtle))),
                  ]))
              .toList(),
        ),
      );
}

class _MobileStudent extends StatelessWidget {
  const _MobileStudent(
      {required this.student, required this.divider, required this.onTap});
  final StudentRecord student;
  final bool divider;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(children: [
        ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          leading: CircleAvatar(
              backgroundColor: context.kitWash(kKitBlue),
              child: Text(
                  student.name.split(' ').map((part) => part[0]).take(2).join(),
                  style: const TextStyle(
                      color: _studentBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700))),
          title: Text(student.name,
              style: TextStyle(
                  color: context.kitInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  '${student.id}  ·  ${student.grade} ${student.section}',
                  style: TextStyle(color: context.kitSubtle, fontSize: 10))),
          trailing: Icon(Icons.chevron_right, color: context.kitSubtle),
        ),
        if (divider)
          Divider(
              height: 1, indent: 70, endIndent: 14, color: context.kitLine),
      ]);
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final active = status == 'Active';
    final color = active ? context.kitGood : context.kitWarn;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
            color: active ? context.kitWash(kKitGreen) : context.kitWash(kKitAmber),
            borderRadius: BorderRadius.circular(16)),
        child: Text(status,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w700)));
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        SizedBox(
            width: 90,
            child: Text(label,
                style: TextStyle(color: context.kitSubtle, fontSize: 12))),
        Expanded(
            child: Text(value,
                style: TextStyle(
                    color: context.kitInk,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)))
      ]));
}
