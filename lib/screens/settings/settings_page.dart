import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _YearRecord {
  const _YearRecord({
    required this.label,
    required this.startsOn,
    required this.endsOn,
    required this.isCurrent,
    this.id,
  });

  final String label;
  final String startsOn;
  final String endsOn;
  final bool isCurrent;
  final String? id;
}

class _ClassRecord {
  const _ClassRecord({
    required this.name,
    required this.section,
    this.id,
    this.yearId,
  });

  final String name;
  final String section;
  final String? id;
  final String? yearId;
}

class _AuditRecord {
  const _AuditRecord({
    required this.action,
    required this.entityType,
    required this.createdAt,
    this.actor,
  });

  final String action;
  final String entityType;
  final String createdAt;
  final String? actor;
}

class _SettingsPageState extends State<SettingsPage> {
  static const _knownKeys = [
    'general.timezone',
    'general.date_format',
    'general.currency',
    'attendance.late_after_minutes',
    'attendance.allow_corrections',
    'fees.grace_days',
    'admissions.application_open',
    'notifications.parent_absence_alerts',
  ];

  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;

  final Map<String, String> _settings = {
    'general.timezone': 'Asia/Kolkata',
    'general.date_format': 'DD/MM/YYYY',
    'general.currency': 'INR',
    'attendance.late_after_minutes': '10',
    'attendance.allow_corrections': 'true',
    'fees.grace_days': '7',
    'admissions.application_open': 'true',
    'notifications.parent_absence_alerts': 'true',
  };

  final List<_YearRecord> _years = [
    const _YearRecord(
        label: '2026–27',
        startsOn: '2026-04-01',
        endsOn: '2027-03-31',
        isCurrent: true),
    const _YearRecord(
        label: '2025–26',
        startsOn: '2025-04-01',
        endsOn: '2026-03-31',
        isCurrent: false),
  ];

  final List<_ClassRecord> _classes = [
    const _ClassRecord(name: 'Grade 8', section: 'A'),
    const _ClassRecord(name: 'Grade 8', section: 'B'),
    const _ClassRecord(name: 'Grade 7', section: 'A'),
    const _ClassRecord(name: 'Grade 9', section: 'A'),
    const _ClassRecord(name: 'Grade 10', section: 'C'),
  ];

  final List<_AuditRecord> _audit = [
    const _AuditRecord(
        action: 'fee_payment.recorded',
        entityType: 'fee_transaction',
        createdAt: '2026-12-14T08:12:00.000Z',
        actor: 'School admin'),
    const _AuditRecord(
        action: 'attendance.batch_marked',
        entityType: 'attendance_record',
        createdAt: '2026-12-14T07:45:00.000Z',
        actor: 'R. Kulkarni'),
    const _AuditRecord(
        action: 'admission.status_changed',
        entityType: 'admission',
        createdAt: '2026-12-13T15:20:00.000Z',
        actor: 'Admissions desk'),
    const _AuditRecord(
        action: 'notification.published',
        entityType: 'notification',
        createdAt: '2026-12-13T11:05:00.000Z',
        actor: 'Principal'),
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
      final classes = await _api.get('/classes');
      final settings = await _api.get('/settings');
      final audit = await _api.get('/audit/events', query: {'limit': '30'});

      if (!mounted) return;
      setState(() {
        _years
          ..clear()
          ..addAll((years['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _YearRecord(
                    label: row['label']?.toString() ?? 'Academic year',
                    startsOn: row['starts_on']?.toString() ?? '',
                    endsOn: row['ends_on']?.toString() ?? '',
                    isCurrent: row['is_current'] == true,
                    id: row['academic_year_id']?.toString(),
                  )));
        _classes
          ..clear()
          ..addAll((classes['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _ClassRecord(
                    name: row['name']?.toString() ?? '',
                    section: row['section']?.toString() ?? '',
                    id: row['class_id']?.toString(),
                    yearId: row['academic_year_id']?.toString(),
                  )));

        final rows = (settings['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        _settings.clear();
        for (final row in rows) {
          final key = row['setting_key']?.toString();
          if (key == null) continue;
          final value = row['value'];
          _settings[key] = value is String ? value : jsonEncode(value);
        }
        for (final key in _knownKeys) {
          _settings.putIfAbsent(key, () => _defaultForKey(key));
        }

        _audit
          ..clear()
          ..addAll((audit['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _AuditRecord(
                    action: row['action']?.toString() ?? 'event',
                    entityType: row['entity_type']?.toString() ?? '',
                    createdAt: row['created_at']?.toString() ?? '',
                    actor: row['actor_firebase_uid']?.toString(),
                  )));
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

  String _defaultForKey(String key) {
    switch (key) {
      case 'general.timezone':
        return 'Asia/Kolkata';
      case 'general.date_format':
        return 'DD/MM/YYYY';
      case 'general.currency':
        return 'INR';
      case 'attendance.late_after_minutes':
        return '10';
      case 'attendance.allow_corrections':
        return 'true';
      case 'fees.grace_days':
        return '7';
      case 'admissions.application_open':
        return 'true';
      default:
        return 'true';
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _saveSetting(String key, String value) async {
    if (_live) {
      Object parsed;
      final text = value.trim();
      if (text == 'true' || text == 'false') {
        parsed = text == 'true';
      } else if (int.tryParse(text) != null) {
        parsed = int.parse(text);
      } else if (text.startsWith('{') || text.startsWith('[')) {
        try {
          parsed = jsonDecode(text);
        } on FormatException {
          throw 'Enter valid JSON for this setting.';
        }
      } else {
        parsed = text;
      }
      await _api.put('/settings/${Uri.encodeComponent(key)}',
          body: {'value': parsed});
    }
    setState(() => _settings[key] = value);
    _notify('${kitTitleCase(key)} saved.');
  }

  Future<void> _addYear() async {
    final label = TextEditingController(text: '2027–28');
    var startsOn = DateTime(2027, 4, 1);
    var endsOn = DateTime(2028, 3, 31);
    var isCurrent = false;
    final saved = await showKitForm(
      context: context,
      controllers: [label],
      title: 'New academic year',
      subtitle:
          'Marking a year current moves the active workspace to that session.',
      fields: [
        KitField(
          label: 'Label',
          controller: label,
          hintText: '2027–28',
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a label.' : null,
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
        StatefulBuilder(
          builder: (context, setLocal) => CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: isCurrent,
            onChanged: (value) => setLocal(() => isCurrent = value ?? false),
            title: Text('Set as the current academic year',
                style: TextStyle(fontSize: 12, color: context.kitInk)),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
      ],
      onSubmit: () async {
        final record = _YearRecord(
          label: label.text.trim(),
          startsOn: startsOn.toIso8601String().substring(0, 10),
          endsOn: endsOn.toIso8601String().substring(0, 10),
          isCurrent: isCurrent,
        );
        if (_live) {
          final response = await _api.post('/academic-years', body: {
            'label': record.label,
            'startsOn': record.startsOn,
            'endsOn': record.endsOn,
            'isCurrent': record.isCurrent,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() {
            if (isCurrent) {
              for (var i = 0; i < _years.length; i++) {
                _years[i] = _YearRecord(
                  label: _years[i].label,
                  startsOn: _years[i].startsOn,
                  endsOn: _years[i].endsOn,
                  isCurrent: false,
                  id: _years[i].id,
                );
              }
            }
            _years.insert(
              0,
              _YearRecord(
                label: row?['label']?.toString() ?? record.label,
                startsOn: row?['starts_on']?.toString() ?? record.startsOn,
                endsOn: row?['ends_on']?.toString() ?? record.endsOn,
                isCurrent: row?['is_current'] == true || isCurrent,
                id: row?['academic_year_id']?.toString(),
              ),
            );
          });
        } else {
          setState(() => _years.insert(0, record));
        }
      },
    );
    if (saved) _notify('Academic year created.');
  }

  Future<void> _addClass() async {
    final currentYear = _years.where((year) => year.isCurrent).toList();
    final year = currentYear.isEmpty
        ? (_years.isEmpty ? null : _years.first)
        : currentYear.first;
    if (year == null) {
      _notify('Create an academic year before adding classes.');
      return;
    }
    final name = TextEditingController(text: 'Grade 1');
    final section = TextEditingController(text: 'A');
    final capacity = TextEditingController(text: '40');
    final saved = await showKitForm(
      context: context,
      controllers: [name, section, capacity],
      title: 'New class',
      subtitle: 'Classes belong to ${year.label}.',
      fields: [
        KitField(
          label: 'Class name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a class name.' : null,
        ),
        KitField(
          label: 'Section',
          controller: section,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a section.' : null,
        ),
        KitField(
          label: 'Capacity',
          controller: capacity,
          keyboardType: TextInputType.number,
        ),
      ],
      onSubmit: () async {
        final record = _ClassRecord(
          name: name.text.trim(),
          section: section.text.trim().toUpperCase(),
        );
        if (_live) {
          final payload = {
            'academicYearId': year.id,
            'name': record.name,
            'section': record.section,
          };
          if (year.id == null) {
            throw 'This academic year is not saved in the API yet.';
          }
          final response = await _api.post('/classes', body: payload);
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _classes.add(_ClassRecord(
                name: row?['name']?.toString() ?? record.name,
                section: row?['section']?.toString() ?? record.section,
                id: row?['class_id']?.toString(),
              )));
        } else {
          setState(() => _classes.add(record));
        }
      },
    );
    if (saved) _notify('Class created.');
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Settings',
          subtitle: 'School structure, configuration and the audit trail',
          actions: [
            OutlinedButton.icon(
              onPressed: _addClass,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('New class'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.kitInk,
                side: BorderSide(color: context.kitLine),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            FilledButton.icon(
              onPressed: _addYear,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Academic year'),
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
        LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 1000;
          final setup = KitPanel(
            title: 'School setup',
            subtitle: 'Academic sessions and class sections',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final year in _years)
                  KitRecordRow(
                    leading: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: kKitBlue.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.event_note_outlined,
                          size: 17, color: kKitBlue),
                    ),
                    title: year.label,
                    subtitle:
                        '${kitDate(year.startsOn)} → ${kitDate(year.endsOn)}',
                    trailing: year.isCurrent
                        ? const KitBadge(
                            label: 'Current', color: kKitGreen, filled: true)
                        : null,
                  ),
                const SizedBox(height: 6),
                const KitDivider(),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: Text('Classes',
                        style: TextStyle(
                            color: context.kitInk,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700)),
                  ),
                  Text('${_classes.length}',
                      style: TextStyle(
                          color: context.kitSubtle,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                if (_classes.isEmpty)
                  const KitEmptyState(
                    icon: Icons.class_outlined,
                    title: 'No classes yet',
                    message: 'Add a class to start enrolling students.',
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final room in _classes)
                        KitBadge(
                          label: '${room.name} ${room.section}'.trim(),
                          color: kKitPurple,
                        ),
                    ],
                  ),
              ],
            ),
          );
          final prefs = KitPanel(
            title: 'School preferences',
            subtitle: 'Allowlisted settings saved per school',
            child: Column(
              children: [
                for (var i = 0; i < _settings.length; i++)
                  _SettingRow(
                    settingKey: _settings.keys.elementAt(i),
                    value: _settings.values.elementAt(i),
                    onSave: _saveSetting,
                  ),
              ],
            ),
          );
          if (!wide) {
            return Column(children: [setup, const SizedBox(height: 16), prefs]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: setup),
              const SizedBox(width: 16),
              Expanded(flex: 7, child: prefs),
            ],
          );
        }),
        const SizedBox(height: 16),
        _AppearancePanel(),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Audit trail',
          subtitle: 'Recent recorded actions in this school',
          trailing: _live
              ? TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text('Refresh'),
                )
              : null,
          child: _audit.isEmpty
              ? const KitEmptyState(
                  icon: Icons.history,
                  title: 'No audit events yet',
                  message: 'Workflow actions will appear here once recorded.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _audit.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: kKitGreen.withValues(alpha: .08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.shield_outlined,
                              size: 16, color: kKitGreen),
                        ),
                        title: kitTitleCase(_audit[i].action),
                        subtitle:
                            '${_audit[i].entityType} · ${_audit[i].actor ?? 'system'}',
                        trailing: Text(
                          kitRelative(_audit[i].createdAt),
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
              'Demo preview · Settings changes stay in this session. The audit trail shows sample events.',
          liveMessage:
              'Live workspace · Settings, classes and audit events are read from the school API.',
        ),
      ],
    );
  }
}

class _SettingRow extends StatefulWidget {
  const _SettingRow({
    required this.settingKey,
    required this.value,
    required this.onSave,
  });

  final String settingKey;
  final String value;
  final Future<void> Function(String key, String value) onSave;

  @override
  State<_SettingRow> createState() => _SettingRowState();
}

class _SettingRowState extends State<_SettingRow> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(widget.settingKey, _controller.text.trim());
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(error.toString()),
              behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.settingKey.split('.').last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kitTitleCase(label),
                    style: TextStyle(
                        color: context.kitInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(widget.settingKey,
                    style: TextStyle(
                        color: context.kitSubtle, fontSize: 9.5)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: _controller,
                style: TextStyle(fontSize: 12, color: context.kitInk),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: context.kitCanvas,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: TextButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save', style: TextStyle(fontSize: 11.5)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Light / dark / follow-device choice, stored on the device.
class _AppearancePanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<ThemeNotifier?>();
    final mode = notifier?.mode ?? ThemeMode.system;
    return KitPanel(
      title: 'Appearance',
      subtitle: 'Choose light, dark or follow the device',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ThemeOption(
                icon: Icons.brightness_auto_outlined,
                label: 'System',
                selected: mode == ThemeMode.system,
                onTap: () => notifier?.setMode(ThemeMode.system),
              ),
              _ThemeOption(
                icon: Icons.light_mode_outlined,
                label: 'Light',
                selected: mode == ThemeMode.light,
                onTap: () => notifier?.setMode(ThemeMode.light),
              ),
              _ThemeOption(
                icon: Icons.dark_mode_outlined,
                label: 'Dark',
                selected: mode == ThemeMode.dark,
                onTap: () => notifier?.setMode(ThemeMode.dark),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Your choice is saved on this device and applies to every screen.',
            style: TextStyle(color: context.kitSubtle, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 132,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? context.kitWash(accent) : context.kitSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? accent : context.kitLine,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: selected ? accent : context.kitSubtle),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? accent : context.kitInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
