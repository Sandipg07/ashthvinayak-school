import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffRecord {
  const _StaffRecord({
    required this.name,
    required this.employeeNumber,
    required this.designation,
    required this.email,
    required this.phone,
    required this.status,
    this.id,
    this.joinedOn,
  });

  final String name;
  final String employeeNumber;
  final String designation;
  final String email;
  final String phone;
  final String status;
  final String? id;
  final String? joinedOn;
}

class _LeaveRecord {
  const _LeaveRecord({
    required this.staffName,
    required this.startsOn,
    required this.endsOn,
    required this.reason,
    required this.status,
  });

  final String staffName;
  final String startsOn;
  final String endsOn;
  final String reason;
  final String status;
}

class _StaffPageState extends State<StaffPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String _filter = 'All staff';

  final List<_StaffRecord> _staff = [
    const _StaffRecord(
        name: 'Rhea Kulkarni',
        employeeNumber: 'EMP-1042',
        designation: 'Mathematics Teacher',
        email: 'rhea.kulkarni@ashthvinayak.edu',
        phone: '+91 98200 41822',
        status: 'active',
        joinedOn: '2021-06-14'),
    const _StaffRecord(
        name: 'Anil Verma',
        employeeNumber: 'EMP-1036',
        designation: 'Science Teacher',
        email: 'anil.verma@ashthvinayak.edu',
        phone: '+91 98211 20933',
        status: 'active',
        joinedOn: '2019-04-02'),
    const _StaffRecord(
        name: 'Sofia D’Souza',
        employeeNumber: 'EMP-1061',
        designation: 'Primary Coordinator',
        email: 'sofia.dsouza@ashthvinayak.edu',
        phone: '+91 98330 11740',
        status: 'active',
        joinedOn: '2022-07-18'),
    const _StaffRecord(
        name: 'Imran Shaikh',
        employeeNumber: 'EMP-1027',
        designation: 'Accounts Officer',
        email: 'imran.shaikh@ashthvinayak.edu',
        phone: '+91 98450 66321',
        status: 'active',
        joinedOn: '2018-11-05'),
    const _StaffRecord(
        name: 'Leena George',
        employeeNumber: 'EMP-1055',
        designation: 'Librarian',
        email: 'leena.george@ashthvinayak.edu',
        phone: '+91 98670 55218',
        status: 'active',
        joinedOn: '2020-01-09'),
    const _StaffRecord(
        name: 'Vikram Rao',
        employeeNumber: 'EMP-1073',
        designation: 'Transport Manager',
        email: 'vikram.rao@ashthvinayak.edu',
        phone: '+91 98920 77410',
        status: 'inactive',
        joinedOn: '2023-02-20'),
  ];

  final List<_LeaveRecord> _leaves = [
    const _LeaveRecord(
        staffName: 'Anil Verma',
        startsOn: '2026-12-18',
        endsOn: '2026-12-19',
        reason: 'Family function',
        status: 'pending'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _live = _api.isLiveMode;
    if (_live) {
      _leaves.clear();
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _api.get('/staff');
      final leaveRows = <_LeaveRecord>[];
      try {
        final leaves = await _api.get('/staff/leave-requests');
        for (final row in (leaves['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          leaveRows.add(_LeaveRecord(
            staffName: row['staff_name']?.toString() ?? 'Staff member',
            startsOn: row['starts_on']?.toString() ?? '',
            endsOn: row['ends_on']?.toString() ?? '',
            reason: row['reason']?.toString() ?? '',
            status: row['status']?.toString() ?? 'pending',
          ));
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }
      if (!mounted) return;
      setState(() {
        _staff
          ..clear()
          ..addAll((response['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _StaffRecord(
                    name: row['full_name']?.toString() ?? 'Staff member',
                    employeeNumber: row['employee_number']?.toString() ?? '—',
                    designation: row['designation']?.toString() ?? '—',
                    email: row['email']?.toString() ?? '—',
                    phone: row['primary_phone']?.toString() ?? '—',
                    status: row['status']?.toString() ?? 'active',
                    id: row['staff_id']?.toString(),
                    joinedOn: row['joined_on']?.toString(),
                  )));
        _leaves
          ..clear()
          ..addAll(leaveRows);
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

  Future<void> _addStaff() async {
    final name = TextEditingController();
    final employeeNumber = TextEditingController();
    final designation = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    var joinedOn = DateTime.now();
    final saved = await showKitForm(
      context: context,
      controllers: [name, employeeNumber, designation, email, phone],
      title: 'Add a staff member',
      subtitle: 'Staff records power HR, timetables and workload reports.',
      fields: [
        KitField(
          label: 'Full name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a full name.' : null,
        ),
        Row(children: [
          Expanded(
            child: KitField(
              label: 'Employee number',
              controller: employeeNumber,
              hintText: 'EMP-1080',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Designation',
              controller: designation,
              hintText: 'Teacher',
            ),
          ),
        ]),
        KitField(
          label: 'Email',
          controller: email,
          keyboardType: TextInputType.emailAddress,
        ),
        KitField(
          label: 'Primary phone',
          controller: phone,
          keyboardType: TextInputType.phone,
        ),
        KitDateField(
          label: 'Joined on',
          initial: joinedOn,
          onChanged: (value) => joinedOn = value,
        ),
      ],
      onSubmit: () async {
        final record = _StaffRecord(
          name: name.text.trim(),
          employeeNumber: employeeNumber.text.trim().isEmpty
              ? '—'
              : employeeNumber.text.trim(),
          designation: designation.text.trim().isEmpty
              ? 'Staff member'
              : designation.text.trim(),
          email: email.text.trim().isEmpty ? '—' : email.text.trim(),
          phone: phone.text.trim().isEmpty ? '—' : phone.text.trim(),
          status: 'active',
          joinedOn: joinedOn.toIso8601String().substring(0, 10),
        );
        if (_live) {
          final response = await _api.post('/staff', body: {
            'fullName': record.name,
            'employeeNumber': employeeNumber.text.trim().isEmpty
                ? null
                : employeeNumber.text.trim(),
            'designation': designation.text.trim().isEmpty
                ? null
                : designation.text.trim(),
            'email': email.text.trim().isEmpty ? null : email.text.trim(),
            'primaryPhone': phone.text.trim().isEmpty ? null : phone.text.trim(),
            'joinedOn': record.joinedOn,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _staff.add(_StaffRecord(
                name: row?['full_name']?.toString() ?? record.name,
                employeeNumber:
                    row?['employee_number']?.toString() ?? record.employeeNumber,
                designation:
                    row?['designation']?.toString() ?? record.designation,
                email: row?['email']?.toString() ?? record.email,
                phone: row?['primary_phone']?.toString() ?? record.phone,
                status: row?['status']?.toString() ?? 'active',
                id: row?['staff_id']?.toString(),
                joinedOn: row?['joined_on']?.toString() ?? record.joinedOn,
              )));
        } else {
          setState(() => _staff.add(record));
        }
      },
    );
    if (saved) _notify('Staff member added.');
  }

  Future<void> _requestLeave(_StaffRecord member) async {
    var startsOn = DateTime.now().add(const Duration(days: 1));
    var endsOn = DateTime.now().add(const Duration(days: 2));
    final reason = TextEditingController();
    final saved = await showKitForm(
      context: context,
      title: 'Leave request · ${member.name}',
      controllers: [reason],
      subtitle: 'Requests are saved for HR review.',
      fields: [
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
        KitField(
          label: 'Reason',
          controller: reason,
          maxLines: 3,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a reason.' : null,
        ),
      ],
      onSubmit: () async {
        if (_live) {
          if (member.id == null) throw 'This staff record has no API id.';
          await _api.post('/staff/${member.id}/leave-requests', body: {
            'startsOn': _iso(startsOn),
            'endsOn': _iso(endsOn),
            'reason': reason.text.trim(),
          });
        }
        setState(() => _leaves.insert(
              0,
              _LeaveRecord(
                staffName: member.name,
                startsOn: _iso(startsOn),
                endsOn: _iso(endsOn),
                reason: reason.text.trim(),
                status: 'pending',
              ),
            ));
      },
    );
    if (saved) _notify('Leave request recorded for review.');
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
    final query = _search.text.toLowerCase().trim();
    final filtered = _staff.where((member) {
      final matchesQuery = query.isEmpty ||
          member.name.toLowerCase().contains(query) ||
          member.designation.toLowerCase().contains(query) ||
          member.employeeNumber.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All staff' ||
          (_filter == 'Teaching' &&
              (member.designation.toLowerCase().contains('teacher') ||
                  member.designation.toLowerCase().contains('coordinator'))) ||
          (_filter == 'On leave' && member.status != 'active');
      return matchesQuery && matchesFilter;
    }).toList();
    final teaching = _staff
        .where((member) =>
            member.designation.toLowerCase().contains('teacher') ||
            member.designation.toLowerCase().contains('coordinator'))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Staff & HR',
          subtitle: 'Directory, designations and leave requests',
          actions: [
            FilledButton.icon(
              onPressed: _addStaff,
              icon: const Icon(Icons.person_add_alt_1, size: 18),
              label: const Text('Add staff'),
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
              label: 'Staff members',
              value: '${_staff.length}',
              icon: Icons.badge_outlined,
              color: kKitBlue,
              caption: 'in the school directory'),
          KitStat(
              label: 'Teaching staff',
              value: '$teaching',
              icon: Icons.co_present_outlined,
              color: kKitPurple,
              caption: 'teachers and coordinators'),
          KitStat(
              label: 'On leave today',
              value: _leaves
                  .where((leave) => leave.status == 'pending')
                  .length
                  .toString(),
              icon: Icons.event_busy_outlined,
              color: kKitAmber,
              caption: 'pending requests'),
          KitStat(
              label: 'Inactive records',
              value: _staff.where((member) => member.status != 'active').length
                  .toString(),
              icon: Icons.person_off_outlined,
              color: context.kitSubtle,
              caption: 'archived or exited'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Staff directory',
          subtitle: 'Search by name, designation or employee number',
          trailing: KitSearchField(
            controller: _search,
            hintText: 'Search staff',
            onChanged: (_) => setState(() {}),
            width: 210,
          ),
          child: Column(
            children: [
              KitSegmented(
                options: const ['All staff', 'Teaching', 'On leave'],
                selected: _filter,
                onSelected: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KitEmptyState(
                  icon: Icons.person_search_outlined,
                  title: 'No staff match',
                  message: 'Try a different search or filter.',
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  KitRecordRow(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: kKitBlue.withValues(alpha: .09),
                      child: Text(
                        kitInitials(filtered[i].name),
                        style: const TextStyle(
                            color: kKitBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: filtered[i].name,
                    subtitle:
                        '${filtered[i].designation} · ${filtered[i].employeeNumber}',
                    meta: [
                      KitBadge(
                        label: filtered[i].status == 'active'
                            ? 'Active'
                            : kitTitleCase(filtered[i].status),
                        color: filtered[i].status == 'active'
                            ? kKitGreen
                            : context.kitSubtle,
                      ),
                      if (filtered[i].joinedOn != null)
                        KitBadge(
                            label: 'Joined ${kitDate(filtered[i].joinedOn)}',
                            color: context.kitSubtle),
                    ],
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Staff actions',
                      onSelected: (value) {
                        if (value == 'leave') _requestLeave(filtered[i]);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'leave', child: Text('Request leave')),
                      ],
                      child: Icon(Icons.more_horiz, color: context.kitSubtle),
                    ),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Leave requests',
          subtitle: 'Submitted requests in this session',
          child: _leaves.isEmpty
              ? const KitEmptyState(
                  icon: Icons.beach_access_outlined,
                  title: 'No leave requests',
                  message: 'Staff leave requests will be listed here.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _leaves.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: kKitAmber.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(Icons.event_busy_outlined,
                              size: 17, color: kKitAmber),
                        ),
                        title: _leaves[i].staffName,
                        subtitle:
                            '${kitDate(_leaves[i].startsOn)} → ${kitDate(_leaves[i].endsOn)} · ${_leaves[i].reason}',
                        trailing: KitBadge(
                          label: kitTitleCase(_leaves[i].status),
                          color: kKitAmber,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        KitModeNote(
          live: _live,
          demoMessage:
              'Demo preview · Staff and leave records are sample data. New records stay in this session.',
          liveMessage:
              'Live workspace · Staff records and leave requests are saved through the school API.',
        ),
      ],
    );
  }
}

String _iso(DateTime value) => value.toIso8601String().substring(0, 10);
