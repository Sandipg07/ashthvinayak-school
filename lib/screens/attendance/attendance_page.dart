import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';

const _attendanceNavy = Color(0xFF14233B);
const _attendanceBlue = Color(0xFF2864E8);
const _attendanceMuted = Color(0xFF718096);

class _AttendanceStudent {
  _AttendanceStudent(this.name, this.id, this.grade, this.section, this.status,
      {this.studentId});
  final String name;
  final String id;
  final String grade;
  final String section;
  String status;
  final String? studentId;
}

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _apiMode = false;
  bool _loading = false;
  bool _saving = false;
  String? _apiError;
  String _class = 'Grade 8 A';
  final _students = <_AttendanceStudent>[
    _AttendanceStudent('Meera Shah', 'EN-2026-1038', 'Grade 8', 'A', 'Present'),
    _AttendanceStudent(
        'Kabir Joshi', 'EN-2026-1009', 'Grade 8', 'A', 'Present'),
    _AttendanceStudent(
        'Aanya Kulkarni', 'EN-2026-0954', 'Grade 8', 'A', 'Absent'),
    _AttendanceStudent(
        'Rohan Desai', 'EN-2026-0917', 'Grade 8', 'A', 'Present'),
    _AttendanceStudent('Zoya Khan', 'EN-2026-0901', 'Grade 8', 'A', 'Late'),
    _AttendanceStudent(
        'Arjun Patil', 'EN-2026-0888', 'Grade 8', 'A', 'Present'),
    _AttendanceStudent('Tara Iyer', 'EN-2026-0866', 'Grade 8', 'A', 'Present'),
    _AttendanceStudent('Vivaan Shah', 'EN-2026-0833', 'Grade 8', 'A', 'Absent'),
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
      _loadAttendance();
    }
  }

  Future<void> _loadAttendance() async {
    setState(() {
      _loading = true;
      _apiError = null;
    });
    final now = DateTime.now();
    final date =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    try {
      final response = await _api.get('/attendance', query: {'date': date});
      final rows = (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) {
        final rawStatus = row['status']?.toString() ?? 'unmarked';
        final status = switch (rawStatus) {
          'present' => 'Present',
          'absent' => 'Absent',
          'late' => 'Late',
          'excused' => 'Excused',
          _ => 'Unmarked',
        };
        final className = row['class_name']?.toString() ?? 'Unassigned';
        return _AttendanceStudent(
          '${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'.trim(),
          row['enrollment_number']?.toString() ?? '',
          className,
          row['section']?.toString() ?? '',
          status,
          studentId: row['student_id']?.toString(),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _students
          ..clear()
          ..addAll(rows);
        _class = 'All classes';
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
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined, size: 36, color: _attendanceMuted),
        const SizedBox(height: 10),
        const Text('Could not load attendance'),
        const SizedBox(height: 6),
        Text(_apiError!, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        OutlinedButton.icon(
            onPressed: _loadAttendance,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry')),
      ]));
    }
    final query = _search.text.toLowerCase().trim();
    final visibleStudents = _students
        .where((student) =>
            (_class == 'All classes' ||
                '${student.grade} ${student.section}'.trim() == _class) &&
            (student.name.toLowerCase().contains(query) ||
                student.id.toLowerCase().contains(query)))
        .toList();
    final present =
        _students.where((student) => student.status == 'Present').length;
    final absent =
        _students.where((student) => student.status == 'Absent').length;
    final late = _students.where((student) => student.status == 'Late').length;
    final width = MediaQuery.sizeOf(context).width;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        const title =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Attendance',
              style: TextStyle(
                  color: _attendanceNavy,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6)),
          SizedBox(height: 6),
          Text('Record today’s attendance by class',
              style: TextStyle(color: _attendanceMuted, fontSize: 13)),
        ]);
        final save = FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.check, size: 17),
          label: Text(_saving ? 'Saving…' : 'Save attendance'),
          style: FilledButton.styleFrom(
              backgroundColor: _attendanceBlue,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        );
        if (box.maxWidth < 650)
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 14), save]);
        return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, save]);
      }),
      const SizedBox(height: 22),
      Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _FilterDropdown(
                label: 'Class',
                value: _class,
                values: _apiMode
                    ? [
                        'All classes',
                        ..._students
                            .map((student) =>
                                '${student.grade} ${student.section}'.trim())
                            .toSet()
                            .where((value) => value != 'Unassigned')
                      ]
                    : const ['Grade 8 A', 'Grade 8 B', 'Grade 6 A'],
                onChanged: (value) => setState(() => _class = value)),
            OutlinedButton.icon(
              onPressed: () => _message(
                  'The date picker will use your school calendar when configured.'),
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text('Today · ${_todayLabel()}'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: _attendanceNavy,
                  side: const BorderSide(color: Color(0xFFE0E6EF)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 13)),
            ),
            SizedBox(
              width: width < 600 ? double.infinity : 250,
              height: 44,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    hintText: 'Search students...',
                    hintStyle:
                        const TextStyle(color: Color(0xFF9AA5B5), fontSize: 11),
                    prefixIcon: const Icon(Icons.search,
                        size: 18, color: _attendanceMuted),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE8EDF4))),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Color(0xFFE8EDF4)))),
              ),
            ),
          ]),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth > 820
            ? 4
            : box.maxWidth > 500
                ? 2
                : 1;
        final gap = 12.0;
        final cardWidth = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          SizedBox(
              width: cardWidth,
              child: _CountCard(
                  label: 'Students',
                  value: '${_students.length}',
                  color: _attendanceBlue,
                  icon: Icons.groups_2_outlined)),
          SizedBox(
              width: cardWidth,
              child: _CountCard(
                  label: 'Present',
                  value: '$present',
                  color: const Color(0xFF15966A),
                  icon: Icons.check_circle_outline)),
          SizedBox(
              width: cardWidth,
              child: _CountCard(
                  label: 'Absent',
                  value: '$absent',
                  color: const Color(0xFFE35F69),
                  icon: Icons.cancel_outlined)),
          SizedBox(
              width: cardWidth,
              child: _CountCard(
                  label: 'Late',
                  value: '$late',
                  color: const Color(0xFFCC8A20),
                  icon: Icons.schedule_outlined)),
        ]);
      }),
      const SizedBox(height: 18),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFEBEFF5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Row(children: [
                const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Class roster',
                          style: TextStyle(
                              color: _attendanceNavy,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Text('Tap a status to update attendance',
                          style:
                              TextStyle(color: _attendanceMuted, fontSize: 11))
                    ])),
                TextButton(
                    onPressed: () => setState(() {
                          for (final student in _students) {
                            student.status = 'Present';
                          }
                        }),
                    child: const Text('Mark all present')),
              ])),
          const Divider(height: 1, color: Color(0xFFEEF1F6)),
          if (visibleStudents.isEmpty)
            const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                    child: Text('No students match your search.',
                        style: TextStyle(color: _attendanceMuted))))
          else
            for (var i = 0; i < visibleStudents.length; i++) ...[
              _AttendanceRow(
                  student: visibleStudents[i],
                  compact: width < 700,
                  onStatus: (status) =>
                      setState(() => visibleStudents[i].status = status)),
              if (i < visibleStudents.length - 1)
                const Divider(
                    height: 1,
                    indent: 18,
                    endIndent: 18,
                    color: Color(0xFFEEF1F6)),
            ],
          const SizedBox(height: 4),
        ]),
      ),
      const SizedBox(height: 16),
      Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF8E8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF5E7C2))),
          child: Row(children: [
            Icon(Icons.visibility_outlined, size: 16, color: Color(0xFF9D7628)),
            SizedBox(width: 9),
            Expanded(
                child: Text(
                    _apiMode
                        ? 'Live school data · Marked attendance is loaded from and saved to the school API.'
                        : 'Demo preview · Attendance changes are held in memory and are not submitted to a school database.',
                    style: TextStyle(color: Color(0xFF836A38), fontSize: 11)))
          ])),
    ]);
  }

  Future<void> _save() async {
    if (!_apiMode) {
      _message(
          'Attendance saved in this demo session. No school records were changed.');
      return;
    }
    final records = _students
        .where((student) =>
            student.studentId != null && student.status != 'Unmarked')
        .map((student) => {
              'studentId': student.studentId,
              'status': switch (student.status) {
                'Present' => 'present',
                'Absent' => 'absent',
                'Late' => 'late',
                'Excused' => 'excused',
                _ => 'present',
              },
            })
        .toList();
    setState(() {
      _saving = true;
      _apiError = null;
    });
    try {
      final now = DateTime.now();
      final date =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      await _api.put('/attendance', body: {'date': date, 'records': records});
      if (mounted) _message('Attendance saved to the school database.');
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
      if (mounted) {
        setState(() => _apiError = error.toString());
        _message('Attendance could not be saved: $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _todayLabel() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final today = DateTime.now();
    return '${today.day} ${months[today.month - 1]} ${today.year}';
  }

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown(
      {required this.label,
      required this.value,
      required this.values,
      required this.onChanged});
  final String label;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE8EDF4))),
      child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
              value: value,
              style: const TextStyle(color: _attendanceNavy, fontSize: 12),
              items: values
                  .map((option) => DropdownMenuItem(
                      value: option, child: Text('$label: $option')))
                  .toList(),
              onChanged: (next) {
                if (next != null) onChanged(next);
              })));
}

class _CountCard extends StatelessWidget {
  const _CountCard(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFEBEFF5))),
      child: Row(children: [
        Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 11),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: _attendanceMuted, fontSize: 11)),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(
                  color: _attendanceNavy,
                  fontSize: 19,
                  fontWeight: FontWeight.w700))
        ]))
      ]));
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow(
      {required this.student, required this.compact, required this.onStatus});
  final _AttendanceStudent student;
  final bool compact;
  final ValueChanged<String> onStatus;
  @override
  Widget build(BuildContext context) {
    final identity = Row(children: [
      CircleAvatar(
          radius: 16,
          backgroundColor: const Color(0xFFEAF0FF),
          child: Text(
              student.name.split(' ').map((part) => part[0]).take(2).join(),
              style: const TextStyle(
                  color: _attendanceBlue,
                  fontSize: 10,
                  fontWeight: FontWeight.w700))),
      const SizedBox(width: 10),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(student.name,
            style: const TextStyle(
                color: _attendanceNavy,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(student.id,
            style: const TextStyle(color: _attendanceMuted, fontSize: 9)),
      ])),
    ]);
    final statuses = Wrap(spacing: 6, children: [
      _StatusChoice(
          label: 'Present',
          selected: student.status == 'Present',
          color: const Color(0xFF15966A),
          onTap: () => onStatus('Present')),
      _StatusChoice(
          label: 'Absent',
          selected: student.status == 'Absent',
          color: const Color(0xFFE35F69),
          onTap: () => onStatus('Absent')),
      _StatusChoice(
          label: 'Late',
          selected: student.status == 'Late',
          color: const Color(0xFFCC8A20),
          onTap: () => onStatus('Late')),
      _StatusChoice(
          label: 'Excused',
          selected: student.status == 'Excused',
          color: const Color(0xFF718096),
          onTap: () => onStatus('Excused')),
    ]);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 10), statuses])
          : Row(children: [
              Expanded(flex: 4, child: identity),
              Expanded(
                  flex: 2,
                  child: Text('${student.grade} ${student.section}',
                      style: const TextStyle(
                          color: _attendanceMuted, fontSize: 11))),
              statuses
            ]),
    );
  }
}

class _StatusChoice extends StatelessWidget {
  const _StatusChoice(
      {required this.label,
      required this.selected,
      required this.color,
      required this.onTap});
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: .1) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected
                      ? color.withValues(alpha: .32)
                      : const Color(0xFFE8EDF4))),
          child: Text(label,
              style: TextStyle(
                  color: selected ? color : _attendanceMuted,
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500))));
}
