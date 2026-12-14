import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _NoticeRecord {
  const _NoticeRecord({
    required this.title,
    required this.body,
    required this.audience,
    required this.status,
    required this.createdAt,
    this.classLabel,
    this.id,
  });

  final String title;
  final String body;
  final String audience;
  final String status;
  final String createdAt;
  final String? classLabel;
  final String? id;

  _NoticeRecord copyWith({String? status, String? createdAt}) => _NoticeRecord(
        title: title,
        body: body,
        audience: audience,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
        classLabel: classLabel,
        id: id,
      );
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String _filter = 'All notices';
  final Map<String, String> _classIds = {};

  final List<_NoticeRecord> _notices = [
    _NoticeRecord(
        title: 'Winter break begins 22 December',
        body:
            'The school will remain closed from 22 December to 1 January. Classes resume on 2 January with the regular timetable.',
        audience: 'all',
        status: 'published',
        createdAt:
            DateTime.now().subtract(const Duration(days: 1)).toIso8601String()),
    _NoticeRecord(
        title: 'Term 2 fee installment due',
        body:
            'The second term installment is due on 18 December. Please use the parent portal or the accounts office.',
        audience: 'parents',
        status: 'published',
        createdAt:
            DateTime.now().subtract(const Duration(days: 3)).toIso8601String()),
    _NoticeRecord(
        title: 'Science exhibition registrations',
        body:
            'Students in Grades 6 to 10 can register their projects with the science department by 20 December.',
        audience: 'students',
        status: 'draft',
        createdAt:
            DateTime.now().subtract(const Duration(hours: 5)).toIso8601String()),
    _NoticeRecord(
        title: 'Grade 10 board preparation schedule',
        body:
            'Extra preparation classes start on 11 January. The detailed subject schedule is shared with parents.',
        audience: 'class',
        classLabel: 'Grade 10 C',
        status: 'scheduled',
        createdAt:
            DateTime.now().subtract(const Duration(days: 2)).toIso8601String()),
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
      final notices = await _api.get('/notifications');
      try {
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
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }
      if (!mounted) return;
      setState(() {
        _notices
          ..clear()
          ..addAll((notices['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _NoticeRecord(
                    title: row['title']?.toString() ?? 'Announcement',
                    body: row['body']?.toString() ?? '',
                    audience: row['audience']?.toString() ?? 'all',
                    status: row['status']?.toString() ?? 'draft',
                    createdAt: row['created_at']?.toString() ??
                        row['publish_at']?.toString() ??
                        '',
                    id: row['notification_id']?.toString(),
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

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _compose() async {
    final title = TextEditingController();
    final body = TextEditingController();
    var audience = 'all';
    var className = _classIds.isEmpty ? 'Grade 10 C' : _classIds.keys.first;
    final saved = await showKitForm(
      context: context,
      controllers: [title, body],
      title: 'New announcement',
      subtitle:
          'Announcements are saved as drafts first. Publish when you are ready.',
      fields: [
        KitField(
          label: 'Title',
          controller: title,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a title.' : null,
        ),
        KitField(
          label: 'Message',
          controller: body,
          maxLines: 4,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Write the message.' : null,
        ),
        KitSelect(
          label: 'Audience',
          value: audience,
          options: const ['all', 'parents', 'students', 'staff', 'class'],
          onChanged: (value) => audience = value ?? 'all',
        ),
        if (audience == 'class')
          KitSelect(
            label: 'Class',
            value: className,
            options: _classIds.isEmpty
                ? const ['Grade 10 C', 'Grade 8 A', 'Grade 7 B']
                : _classIds.keys.toList(),
            onChanged: (value) => className = value ?? className,
          ),
      ],
      onSubmit: () async {
        final now = DateTime.now().toIso8601String();
        final record = _NoticeRecord(
          title: title.text.trim(),
          body: body.text.trim(),
          audience: audience,
          status: 'draft',
          classLabel: audience == 'class' ? className : null,
          createdAt: now,
        );
        if (_live) {
          final response = await _api.post('/notifications', body: {
            'title': record.title,
            'body': record.body,
            'audience': audience,
            if (audience == 'class') 'classId': _classIds[className],
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _notices.insert(
                0,
                _NoticeRecord(
                  title: row?['title']?.toString() ?? record.title,
                  body: row?['body']?.toString() ?? record.body,
                  audience: row?['audience']?.toString() ?? audience,
                  status: row?['status']?.toString() ?? 'draft',
                  classLabel: record.classLabel,
                  createdAt: row?['created_at']?.toString() ?? now,
                  id: row?['notification_id']?.toString(),
                ),
              ));
        } else {
          setState(() => _notices.insert(0, record));
        }
      },
    );
    if (saved) _notify('Draft saved. Publish it when ready.');
  }

  Future<void> _publish(_NoticeRecord notice) async {
    if (_live) {
      if (notice.id == null) return;
      try {
        await _api.post('/notifications/${notice.id}/publish');
      } catch (error) {
        _notify(error.toString());
        return;
      }
    }
    setState(() {
      final index = _notices.indexOf(notice);
      if (index >= 0) {
        _notices[index] = notice.copyWith(
          status: 'published',
          createdAt: DateTime.now().toIso8601String(),
        );
      }
    });
    _notify('Announcement published to the in-app feed.');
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
    final filtered = _notices.where((notice) {
      final matchesQuery = query.isEmpty ||
          notice.title.toLowerCase().contains(query) ||
          notice.body.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All notices' ||
          (_filter == 'Published' && notice.status == 'published') ||
          (_filter == 'Drafts' &&
              (notice.status == 'draft' || notice.status == 'scheduled'));
      return matchesQuery && matchesFilter;
    }).toList();
    final published =
        _notices.where((notice) => notice.status == 'published').length;
    final drafts = _notices
        .where((notice) =>
            notice.status == 'draft' || notice.status == 'scheduled')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Announcements',
          subtitle: 'School notices, audiences and publication status',
          actions: [
            FilledButton.icon(
              onPressed: _compose,
              icon: const Icon(Icons.campaign_outlined, size: 18),
              label: const Text('New announcement'),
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
              label: 'Published',
              value: '$published',
              icon: Icons.campaign_outlined,
              color: kKitGreen,
              caption: 'visible in the in-app feed'),
          KitStat(
              label: 'Drafts',
              value: '$drafts',
              icon: Icons.edit_note_outlined,
              color: kKitAmber,
              caption: 'waiting for review'),
          KitStat(
              label: 'Total notices',
              value: '${_notices.length}',
              icon: Icons.forum_outlined,
              color: kKitBlue,
              caption: 'in this workspace'),
          KitStat(
              label: 'External delivery',
              value: 'Not set',
              icon: Icons.notifications_off_outlined,
              color: context.kitSubtle,
              caption: 'email / SMS / push not configured'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Notice board',
          subtitle: 'Publishing reaches the in-app feed only',
          trailing: KitSearchField(
            controller: _search,
            hintText: 'Search notices',
            onChanged: (_) => setState(() {}),
            width: 200,
          ),
          child: Column(
            children: [
              KitSegmented(
                options: const ['All notices', 'Published', 'Drafts'],
                selected: _filter,
                onSelected: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KitEmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No notices here',
                  message: 'Compose an announcement to share school news.',
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                filtered[i].title,
                                style: TextStyle(
                                    color: context.kitInk,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            KitBadge(
                              label: kitTitleCase(filtered[i].status),
                              color: filtered[i].status == 'published'
                                  ? kKitGreen
                                  : filtered[i].status == 'scheduled'
                                      ? kKitBlue
                                      : kKitAmber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          filtered[i].body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.kitSubtle, fontSize: 11.5, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            KitBadge(
                              label: 'To ${filtered[i].classLabel ?? kitTitleCase(filtered[i].audience)}',
                              color: kKitPurple,
                              icon: Icons.groups_2_outlined,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              kitRelative(filtered[i].createdAt),
                              style: TextStyle(
                                  color: context.kitSubtle, fontSize: 10),
                            ),
                            const Spacer(),
                            if (filtered[i].status != 'published')
                              TextButton(
                                onPressed: () => _publish(filtered[i]),
                                child: const Text('Publish',
                                    style: TextStyle(fontSize: 11.5)),
                              ),
                          ],
                        ),
                      ],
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
              'Demo preview · Notices are sample records. Publishing updates this session only.',
          liveMessage:
              'Live workspace · Notices are saved and published through the school API. Publishing writes to the in-app feed; no external messages are sent.',
        ),
      ],
    );
  }
}
