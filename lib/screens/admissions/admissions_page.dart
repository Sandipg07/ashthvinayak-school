import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';

const _admissionNavy = Color(0xFF14233B);
const _admissionBlue = Color(0xFF2864E8);
const _admissionMuted = Color(0xFF718096);

class _Application {
  _Application(
      {required this.id,
      required this.name,
      required this.grade,
      required this.guardian,
      required this.submitted,
      required this.documentsReceived,
      required this.verifiedDocuments,
      required this.source,
      this.workflowStatus,
      this.recordId});
  final String id;
  final String name;
  final String grade;
  final String guardian;
  final String submitted;
  final String source;
  final Set<String> documentsReceived;
  final Set<String> verifiedDocuments;
  final String? workflowStatus;
  final String? recordId;
  static const requiredDocuments = [
    'Birth certificate',
    'Address proof',
    'Student photo'
  ];
  String get status {
    switch (workflowStatus) {
      case 'new':
        return 'New';
      case 'in_review':
        return 'In review';
      case 'needs_documents':
        return 'Needs documents';
      case 'ready_for_review':
        return 'Ready for review';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'withdrawn':
        return 'Withdrawn';
      case 'confirmed':
        return 'Confirmed';
    }
    if (documentsReceived.length < requiredDocuments.length)
      return 'Needs documents';
    if (verifiedDocuments.length == requiredDocuments.length)
      return 'Ready for review';
    return 'In review';
  }
}

class AdmissionsPage extends StatefulWidget {
  const AdmissionsPage({super.key});

  @override
  State<AdmissionsPage> createState() => _AdmissionsPageState();
}

class _AdmissionsPageState extends State<AdmissionsPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _apiMode = false;
  bool _loading = false;
  String? _apiError;
  String _filter = 'All';
  final _applications = <_Application>[
    _Application(
        id: 'ADM-260184',
        name: 'Aarav Patil',
        grade: 'Grade 6',
        guardian: 'Kiran Patil',
        submitted: '12 Dec 2026',
        source: 'School website',
        documentsReceived: {
          'Birth certificate',
          'Address proof',
          'Student photo'
        },
        verifiedDocuments: {
          'Birth certificate'
        }),
    _Application(
        id: 'ADM-260183',
        name: 'Rhea Mehta',
        grade: 'Grade 1',
        guardian: 'Anjali Mehta',
        submitted: '12 Dec 2026',
        source: 'Walk-in',
        documentsReceived: {'Birth certificate', 'Student photo'},
        verifiedDocuments: {}),
    _Application(
        id: 'ADM-260181',
        name: 'Vivaan Rao',
        grade: 'Grade 8',
        guardian: 'Sameer Rao',
        submitted: '11 Dec 2026',
        source: 'Referral',
        documentsReceived: {
          'Birth certificate',
          'Address proof',
          'Student photo'
        },
        verifiedDocuments: {
          'Birth certificate',
          'Address proof',
          'Student photo'
        }),
    _Application(
        id: 'ADM-260176',
        name: 'Sana Khan',
        grade: 'Grade 4',
        guardian: 'Farah Khan',
        submitted: '10 Dec 2026',
        source: 'School website',
        documentsReceived: {'Birth certificate'},
        verifiedDocuments: {}),
    _Application(
        id: 'ADM-260171',
        name: 'Neil Fernandes',
        grade: 'Grade 9',
        guardian: 'Maria Fernandes',
        submitted: '09 Dec 2026',
        source: 'Open house',
        documentsReceived: {
          'Birth certificate',
          'Address proof',
          'Student photo'
        },
        verifiedDocuments: {
          'Birth certificate',
          'Address proof'
        }),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _apiMode = _api.isLiveMode;
    if (_apiMode) {
      _applications.clear();
      _loadApplications();
    }
  }

  Future<void> _loadApplications() async {
    setState(() {
      _loading = true;
      _apiError = null;
    });
    try {
      final response = await _api.get('/admissions');
      final applications = (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) {
        final submittedAt = row['submitted_at']?.toString() ?? '';
        return _Application(
          id: row['application_number']?.toString() ?? '',
          name: row['child_name']?.toString() ?? '',
          grade: row['applying_for']?.toString() ?? '',
          guardian: row['guardian_name']?.toString() ?? '',
          submitted: submittedAt.length >= 10
              ? submittedAt.substring(0, 10)
              : submittedAt,
          source: (row['source']?.toString() ?? 'other').replaceAll('_', ' '),
          documentsReceived: <String>{},
          verifiedDocuments: <String>{},
          workflowStatus: row['status']?.toString(),
          recordId: row['admission_id']?.toString(),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _applications
          ..clear()
          ..addAll(applications);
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
        const Icon(Icons.cloud_off_outlined, size: 36, color: _admissionMuted),
        const SizedBox(height: 10),
        const Text('Could not load admissions'),
        const SizedBox(height: 6),
        Text(_apiError!, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        OutlinedButton.icon(
            onPressed: _loadApplications,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry')),
      ]));
    }
    final query = _search.text.toLowerCase().trim();
    final filtered = _applications.where((application) {
      final matchesQuery = query.isEmpty ||
          application.name.toLowerCase().contains(query) ||
          application.guardian.toLowerCase().contains(query) ||
          application.id.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All' || application.status == _filter;
      return matchesQuery && matchesFilter;
    }).toList();
    final needsDocs =
        _applications.where((item) => item.status == 'Needs documents').length;
    final inReview =
        _applications.where((item) => item.status == 'In review').length;
    final ready =
        _applications.where((item) => item.status == 'Ready for review').length;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        const title =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Admissions',
              style: TextStyle(
                  color: _admissionNavy,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6)),
          SizedBox(height: 6),
          Text('Review applications and required documents',
              style: TextStyle(color: _admissionMuted, fontSize: 13)),
        ]);
        final button = FilledButton.icon(
            onPressed: _addApplication,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add application'),
            style: FilledButton.styleFrom(
                backgroundColor: _admissionBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13)));
        if (box.maxWidth < 650)
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 14), button]);
        return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, button]);
      }),
      const SizedBox(height: 20),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 850
            ? 3
            : box.maxWidth >= 520
                ? 2
                : 1;
        const gap = 12.0;
        final cardWidth = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          SizedBox(
              width: cardWidth,
              child: _AdmissionSummary(
                  label: 'Needs documents',
                  count: needsDocs,
                  color: const Color(0xFFE19A35),
                  icon: Icons.upload_file_outlined)),
          SizedBox(
              width: cardWidth,
              child: _AdmissionSummary(
                  label: 'In review',
                  count: inReview,
                  color: _admissionBlue,
                  icon: Icons.fact_check_outlined)),
          SizedBox(
              width: cardWidth,
              child: _AdmissionSummary(
                  label: 'Ready for review',
                  count: ready,
                  color: const Color(0xFF15966A),
                  icon: Icons.task_alt_outlined)),
        ]);
      }),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width:
                MediaQuery.sizeOf(context).width < 600 ? double.infinity : 330,
            height: 44,
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search student, guardian or ID...',
                hintStyle:
                    const TextStyle(color: Color(0xFF9AA5B5), fontSize: 11),
                prefixIcon:
                    const Icon(Icons.search, size: 18, color: _admissionMuted),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EDF4))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EDF4))),
              ),
            ),
          ),
          for (final status in const [
            'All',
            'New',
            'Needs documents',
            'In review',
            'Ready for review'
          ])
            _AdmissionFilter(
                label: status,
                selected: _filter == status,
                onTap: () => setState(() => _filter = status)),
          Text('${filtered.length} applications',
              style: const TextStyle(color: _admissionMuted, fontSize: 11)),
        ],
      ),
      const SizedBox(height: 14),
      Container(
          width: double.infinity,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEBEFF5))),
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(38),
                  child: Center(
                      child: Text('No applications match your filters.',
                          style: TextStyle(color: _admissionMuted))))
              : Column(children: [
                  for (var i = 0; i < filtered.length; i++)
                    _ApplicationRow(
                        application: filtered[i],
                        divider: i < filtered.length - 1,
                        onReview: () => _review(filtered[i]))
                ])),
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
                        ? 'Live school data · Applications are loaded from the school API. Document uploads and verification are not connected yet.'
                        : 'Demo preview · Application records and document checks are sample data saved only for this session. Admission decisions are not made here.',
                    style: TextStyle(color: Color(0xFF836A38), fontSize: 11)))
          ])),
    ]);
  }

  Future<void> _review(_Application application) async {
    var nextStatus = 'in_review';
    final transitions = switch (application.workflowStatus) {
      'new' => const ['in_review', 'withdrawn'],
      'in_review' => const [
          'needs_documents',
          'ready_for_review',
          'rejected',
          'withdrawn'
        ],
      'needs_documents' => const ['in_review', 'withdrawn'],
      'ready_for_review' => const ['approved', 'rejected', 'needs_documents'],
      'approved' => const ['confirmed', 'withdrawn'],
      _ => const <String>[],
    };
    if (transitions.isNotEmpty) nextStatus = transitions.first;
    await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
                  title: Text(application.name,
                      style: const TextStyle(color: _admissionNavy)),
                  content: SizedBox(
                      width: 480,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${application.grade} · ${application.id}',
                                style: const TextStyle(
                                    color: _admissionMuted, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text('Guardian: ${application.guardian}',
                                style: const TextStyle(
                                    color: _admissionMuted, fontSize: 12)),
                            const SizedBox(height: 16),
                            const Text('Required documents',
                                style: TextStyle(
                                    color: _admissionNavy,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13)),
                            const SizedBox(height: 5),
                            for (final document
                                in _Application.requiredDocuments)
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                value: application.verifiedDocuments
                                    .contains(document),
                                title: Text(document,
                                    style: const TextStyle(fontSize: 12)),
                                subtitle: Text(
                                    application.documentsReceived
                                            .contains(document)
                                        ? 'Received'
                                        : 'Not provided',
                                    style: TextStyle(
                                        color: application.documentsReceived
                                                .contains(document)
                                            ? _admissionMuted
                                            : const Color(0xFFB77B15),
                                        fontSize: 10)),
                                onChanged: _apiMode
                                    ? null
                                    : application.documentsReceived
                                            .contains(document)
                                        ? (checked) => refresh(() {
                                              if (checked == true) {
                                                application.verifiedDocuments
                                                    .add(document);
                                              } else {
                                                application.verifiedDocuments
                                                    .remove(document);
                                              }
                                              setState(() {});
                                            })
                                        : null,
                              ),
                            const SizedBox(height: 8),
                            Text('Status: ${application.status}',
                                style: const TextStyle(
                                    color: _admissionBlue,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12)),
                            if (_apiMode && transitions.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue: nextStatus,
                                decoration: const InputDecoration(
                                    labelText: 'Update application status'),
                                items: transitions
                                    .map((status) => DropdownMenuItem(
                                        value: status,
                                        child:
                                            Text(status.replaceAll('_', ' '))))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null)
                                    refresh(() => nextStatus = value);
                                },
                              ),
                            ],
                          ])),
                  actions: [
                    if (_apiMode && transitions.isNotEmpty)
                      FilledButton(
                        onPressed: application.recordId == null
                            ? null
                            : () async {
                                try {
                                  await _api.patch(
                                      '/admissions/${application.recordId}/status',
                                      body: {'status': nextStatus});
                                  if (dialogContext.mounted)
                                    Navigator.pop(dialogContext);
                                  await _loadApplications();
                                  if (mounted)
                                    _message('Application status updated.');
                                } catch (error, stackTrace) {
                                  logApiError(error, stackTrace);
                                  if (mounted)
                                    _message(
                                        'Status could not be updated: $error');
                                }
                              },
                        child: const Text('Save status'),
                      ),
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Done'))
                  ],
                )));
  }

  Future<void> _addApplication() async {
    final student = TextEditingController();
    final guardian = TextEditingController();
    var grade = 'Grade 1';
    final created = await showDialog<_Application>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
                  title: const Text('Add a demo application'),
                  content: SizedBox(
                      width: 420,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        TextField(
                            controller: student,
                            autofocus: true,
                            decoration: const InputDecoration(
                                labelText: 'Student name')),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                            initialValue: grade,
                            decoration: const InputDecoration(
                                labelText: 'Applying for'),
                            items: List.generate(
                                    12, (index) => 'Grade ${index + 1}')
                                .map((value) => DropdownMenuItem(
                                    value: value, child: Text(value)))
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
                          if (student.text.trim().isEmpty ||
                              guardian.text.trim().isEmpty) return;
                          final suffix =
                              DateTime.now().millisecondsSinceEpoch.toString();
                          Navigator.pop(
                              dialogContext,
                              _Application(
                                  id: 'DEMO-${suffix.substring(suffix.length - 5)}',
                                  name: student.text.trim(),
                                  grade: grade,
                                  guardian: guardian.text.trim(),
                                  submitted: 'Today',
                                  source: 'Demo entry',
                                  documentsReceived: {},
                                  verifiedDocuments: {}));
                        },
                        child: const Text('Add to demo')),
                  ],
                )));
    student.dispose();
    guardian.dispose();
    if (created == null || !mounted) return;
    if (_apiMode) {
      try {
        await _api.post('/admissions', body: {
          'childName': created.name,
          'guardianName': created.guardian,
          'applyingFor': created.grade,
          'source': 'other',
        });
        await _loadApplications();
        _message('Admission application saved.');
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
        if (mounted) _message('Application could not be saved: $error');
      }
    } else {
      setState(() => _applications.insert(0, created));
    }
  }

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}

class _AdmissionSummary extends StatelessWidget {
  const _AdmissionSummary(
      {required this.label,
      required this.count,
      required this.color,
      required this.icon});
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEBEFF5))),
      child: Row(children: [
        Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color)),
        const SizedBox(width: 11),
        Expanded(
            child: Text(label,
                style: const TextStyle(color: _admissionMuted, fontSize: 11))),
        Text('$count',
            style: const TextStyle(
                color: _admissionNavy,
                fontSize: 20,
                fontWeight: FontWeight.w700))
      ]));
}

class _AdmissionFilter extends StatelessWidget {
  const _AdmissionFilter(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
              color: selected ? const Color(0xFFEFF3FF) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected
                      ? const Color(0xFFCFDAFF)
                      : const Color(0xFFE8EDF4))),
          child: Text(label,
              style: TextStyle(
                  color: selected ? _admissionBlue : _admissionMuted,
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500))));
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow(
      {required this.application,
      required this.divider,
      required this.onReview});
  final _Application application;
  final bool divider;
  final VoidCallback onReview;
  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: LayoutBuilder(builder: (context, box) {
              final compact = box.maxWidth < 650;
              final identity = Row(children: [
                CircleAvatar(
                    radius: 17,
                    backgroundColor: const Color(0xFFEAF0FF),
                    child: Text(
                        application.name
                            .split(' ')
                            .map((part) => part[0])
                            .take(2)
                            .join(),
                        style: const TextStyle(
                            color: _admissionBlue,
                            fontSize: 10,
                            fontWeight: FontWeight.w700))),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(application.name,
                          style: const TextStyle(
                              color: _admissionNavy,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('${application.grade} · ${application.id}',
                          style: const TextStyle(
                              color: _admissionMuted, fontSize: 9))
                    ]))
              ]);
              final status = _ApplicationStatus(application.status);
              final action =
                  TextButton(onPressed: onReview, child: const Text('Review'));
              if (compact)
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      identity,
                      const SizedBox(height: 9),
                      Row(children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(application.guardian,
                                  style: const TextStyle(
                                      color: _admissionNavy, fontSize: 10)),
                              Text(
                                  'Submitted ${application.submitted} · ${application.source}',
                                  style: const TextStyle(
                                      color: _admissionMuted, fontSize: 9))
                            ])),
                        status,
                        action
                      ])
                    ]);
              return Row(children: [
                Expanded(flex: 4, child: identity),
                Expanded(
                    flex: 3,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(application.guardian,
                              style: const TextStyle(
                                  color: _admissionNavy, fontSize: 10)),
                          const SizedBox(height: 3),
                          Text(application.source,
                              style: const TextStyle(
                                  color: _admissionMuted, fontSize: 9))
                        ])),
                Expanded(
                    flex: 2,
                    child: Text(application.submitted,
                        style: const TextStyle(
                            color: _admissionMuted, fontSize: 10))),
                Expanded(
                    flex: 2,
                    child:
                        Align(alignment: Alignment.centerLeft, child: status)),
                action
              ]);
            })),
        if (divider)
          const Divider(
              height: 1, indent: 16, endIndent: 16, color: Color(0xFFEEF1F6)),
      ]);
}

class _ApplicationStatus extends StatelessWidget {
  const _ApplicationStatus(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Needs documents' => const Color(0xFFB77B15),
      'Ready for review' => const Color(0xFF15966A),
      _ => _admissionBlue
    };
    final background = switch (status) {
      'Needs documents' => const Color(0xFFFFF5E3),
      'Ready for review' => const Color(0xFFE9F8F1),
      _ => const Color(0xFFEFF3FF)
    };
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(16)),
        child: Text(status,
            style: TextStyle(
                color: color, fontSize: 9, fontWeight: FontWeight.w700)));
  }
}
