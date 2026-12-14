import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class VisitorsPage extends StatefulWidget {
  const VisitorsPage({super.key});

  @override
  State<VisitorsPage> createState() => _VisitorsPageState();
}

class _VisitRecord {
  const _VisitRecord({
    required this.name,
    required this.purpose,
    required this.host,
    required this.checkedInAt,
    this.organization = '',
    this.phone = '',
    this.status = 'checked_in',
    this.id,
    this.checkedOutAt,
  });

  final String name;
  final String purpose;
  final String host;
  final String checkedInAt;
  final String organization;
  final String phone;
  final String status;
  final String? id;
  final String? checkedOutAt;

  bool get onSite => status == 'checked_in';

  _VisitRecord copyWith({
    String? status,
    String? checkedOutAt,
    String? id,
  }) =>
      _VisitRecord(
        name: name,
        purpose: purpose,
        host: host,
        checkedInAt: checkedInAt,
        organization: organization,
        phone: phone,
        status: status ?? this.status,
        id: id ?? this.id,
        checkedOutAt: checkedOutAt ?? this.checkedOutAt,
      );
}

class _VisitorsPageState extends State<VisitorsPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  String _filter = 'On site';

  final List<_VisitRecord> _visits = [
    _VisitRecord(
        name: 'Priya Menon',
        organization: 'Oxford Publications',
        phone: '+91 98200 11223',
        host: 'Sofia D’Souza',
        purpose: 'Textbook samples',
        checkedInAt:
            DateTime.now().subtract(const Duration(minutes: 35)).toIso8601String()),
    _VisitRecord(
        name: 'Rakesh Iyer',
        organization: 'Parent',
        phone: '+91 98450 67331',
        host: 'Class teacher · Grade 6A',
        purpose: 'Parent meeting',
        checkedInAt:
            DateTime.now().subtract(const Duration(hours: 2)).toIso8601String()),
    _VisitRecord(
        name: 'Sameer Qureshi',
        organization: 'City Electricals',
        phone: '+91 98920 33112',
        host: 'Facilities desk',
        purpose: 'Maintenance inspection',
        checkedInAt: DateTime.now()
            .subtract(const Duration(hours: 4))
            .toIso8601String(),
        status: 'checked_out',
        checkedOutAt: DateTime.now()
            .subtract(const Duration(hours: 2, minutes: 20))
            .toIso8601String()),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _live = _api.isLiveMode;
    if (_live) {
      _visits.clear();
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final response = await _api.get('/visitors');
      final rows = (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) => _VisitRecord(
                name: row['full_name']?.toString() ?? 'Visitor',
                organization: row['organization']?.toString() ?? '',
                phone: row['phone']?.toString() ?? '',
                host: row['host_name']?.toString() ?? '—',
                purpose: row['purpose']?.toString() ?? '',
                checkedInAt: row['checked_in_at']?.toString() ?? '',
                checkedOutAt: row['checked_out_at']?.toString(),
                status: row['status']?.toString() ?? 'checked_in',
                id: row['visit_id']?.toString(),
              ))
          .toList();
      if (!mounted) return;
      setState(() {
        _visits
          ..clear()
          ..addAll(rows);
      });
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _checkIn() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final organization = TextEditingController();
    final host = TextEditingController();
    final purpose = TextEditingController();
    final saved = await showKitForm(
      context: context,
      controllers: [name, phone, organization, host, purpose],
      title: 'Check in a visitor',
      subtitle: 'A gate pass is recorded for every visitor.',
      fields: [
        KitField(
          label: 'Visitor name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter the visitor name.' : null,
        ),
        Row(children: [
          Expanded(
            child: KitField(
              label: 'Phone',
              controller: phone,
              keyboardType: TextInputType.phone,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(label: 'Organisation', controller: organization),
          ),
        ]),
        KitField(
          label: 'Host at school',
          controller: host,
          hintText: 'Who are they visiting?',
        ),
        KitField(
          label: 'Purpose',
          controller: purpose,
          maxLines: 2,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter the visit purpose.' : null,
        ),
      ],
      onSubmit: () async {
        final now = DateTime.now().toIso8601String();
        if (_live) {
          final response = await _api.post('/visitors', body: {
            'fullName': name.text.trim(),
            'phone': phone.text.trim().isEmpty ? null : phone.text.trim(),
            'organization':
                organization.text.trim().isEmpty ? null : organization.text.trim(),
            'hostName': host.text.trim().isEmpty ? null : host.text.trim(),
            'purpose': purpose.text.trim(),
          });
          final data = response['data'] as Map<String, dynamic>?;
          final visit = data?['visit'] as Map<String, dynamic>?;
          final visitor = data?['visitor'] as Map<String, dynamic>?;
          setState(() => _visits.insert(
                0,
                _VisitRecord(
                  name: visitor?['full_name']?.toString() ?? name.text.trim(),
                  organization:
                      visitor?['organization']?.toString() ?? organization.text.trim(),
                  phone: visitor?['phone']?.toString() ?? phone.text.trim(),
                  host: visit?['host_name']?.toString() ?? host.text.trim(),
                  purpose: visit?['purpose']?.toString() ?? purpose.text.trim(),
                  checkedInAt:
                      visit?['checked_in_at']?.toString() ?? now,
                  status: 'checked_in',
                  id: visit?['visit_id']?.toString(),
                ),
              ));
        } else {
          setState(() => _visits.insert(
                0,
                _VisitRecord(
                  name: name.text.trim(),
                  organization: organization.text.trim(),
                  phone: phone.text.trim(),
                  host: host.text.trim(),
                  purpose: purpose.text.trim(),
                  checkedInAt: now,
                ),
              ));
        }
      },
    );
    if (saved) _notify('Visitor checked in.');
  }

  Future<void> _checkOut(_VisitRecord visit) async {
    if (_live) {
      if (visit.id == null) return;
      try {
        await _api.post('/visits/${visit.id}/check-out');
      } catch (error) {
        _notify(error.toString());
        return;
      }
    }
    setState(() {
      final index = _visits.indexOf(visit);
      if (index >= 0) {
        _visits[index] = visit.copyWith(
          status: 'checked_out',
          checkedOutAt: DateTime.now().toIso8601String(),
        );
      }
    });
    _notify('Visitor checked out.');
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.toLowerCase().trim();
    final filtered = _visits.where((visit) {
      final matchesQuery = query.isEmpty ||
          visit.name.toLowerCase().contains(query) ||
          visit.host.toLowerCase().contains(query) ||
          visit.purpose.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All visitors' ||
          (_filter == 'On site' && visit.onSite) ||
          (_filter == 'Checked out' && !visit.onSite);
      return matchesQuery && matchesFilter;
    }).toList();
    final onSite = _visits.where((visit) => visit.onSite).length;
    final checkedOut = _visits.where((visit) => !visit.onSite).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Visitors & gate',
          subtitle: 'Check-in, host details and gate passes',
          actions: [
            FilledButton.icon(
              onPressed: _checkIn,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Check in visitor'),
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
              label: 'On site now',
              value: '$onSite',
              icon: Icons.meeting_room_outlined,
              color: kKitGreen,
              caption: 'active gate passes'),
          KitStat(
              label: 'Checked out',
              value: '$checkedOut',
              icon: Icons.logout,
              color: context.kitSubtle,
              caption: 'completed visits'),
          KitStat(
              label: 'Visitors today',
              value: '${_visits.length}',
              icon: Icons.people_outline,
              color: kKitBlue,
              caption: 'recorded entries'),
          KitStat(
              label: 'Appointments',
              value: '0',
              icon: Icons.event_available_outlined,
              color: kKitPurple,
              caption: 'pre-registration not connected'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Gate log',
          subtitle: 'Every visit is logged with a host and purpose',
          trailing: KitSearchField(
            controller: _search,
            hintText: 'Search visitors',
            onChanged: (_) => setState(() {}),
            width: 200,
          ),
          child: Column(
            children: [
              KitSegmented(
                options: const ['On site', 'Checked out', 'All visitors'],
                selected: _filter,
                onSelected: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KitEmptyState(
                  icon: Icons.badge_outlined,
                  title: 'No visitors in this view',
                  message: 'Check in a visitor to start the gate log.',
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  KitRecordRow(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: (filtered[i].onSite
                              ? kKitGreen
                              : context.kitSubtle)
                          .withValues(alpha: .1),
                      child: Text(
                        kitInitials(filtered[i].name),
                        style: TextStyle(
                          color:
                              filtered[i].onSite ? kKitGreen : context.kitSubtle,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: filtered[i].name,
                    subtitle:
                        '${filtered[i].purpose} · Host: ${filtered[i].host.isEmpty ? 'Not set' : filtered[i].host}',
                    meta: [
                      KitBadge(
                        label: filtered[i].onSite ? 'On site' : 'Checked out',
                        color: filtered[i].onSite ? kKitGreen : context.kitSubtle,
                      ),
                      KitBadge(
                        label: 'In ${kitRelative(filtered[i].checkedInAt)}',
                        color: kKitBlue,
                      ),
                      if (filtered[i].organization.isNotEmpty)
                        KitBadge(
                            label: filtered[i].organization,
                            color: kKitPurple),
                    ],
                    trailing: filtered[i].onSite
                        ? TextButton(
                            onPressed: () => _checkOut(filtered[i]),
                            child: const Text('Check out',
                                style: TextStyle(fontSize: 11.5)),
                          )
                        : Text(
                            kitRelative(filtered[i].checkedOutAt),
                            style: TextStyle(
                                color: context.kitSubtle, fontSize: 10),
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
              'Demo preview · The gate log shows sample visits. New entries stay in this session.',
          liveMessage:
              'Live workspace · Check-in and check-out are saved through the school API. The API has no visit list yet, so this screen shows visits from the current session.',
        ),
      ],
    );
  }
}
