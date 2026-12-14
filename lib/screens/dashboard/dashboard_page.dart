import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';
import '../academics/academics_page.dart';
import '../admissions/admissions_page.dart';
import '../attendance/attendance_page.dart';
import '../communication/communication_page.dart';
import '../fees/fees_page.dart';
import '../inventory/inventory_page.dart';
import '../library/library_page.dart';
import '../reports/reports_page.dart';
import '../settings/settings_page.dart';
import '../staff/staff_page.dart';
import '../students/students_page.dart';
import '../transport/transport_page.dart';
import '../visitors/visitors_page.dart';

const _blue = Color(0xFF2864E8);

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  _WorkspaceSection _section = _WorkspaceSection.overview;
  String _period = 'This week';
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _apiMode = false;
  bool _reportLoading = false;
  String? _reportError;
  Map<String, dynamic>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _apiMode = _api.isLiveMode;
    if (_apiMode) _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _reportLoading = true;
      _reportError = null;
    });
    try {
      final response = await _api.get('/reports/overview');
      if (!mounted) return;
      setState(() {
        _report = response['data'] as Map<String, dynamic>?;
        _reportLoading = false;
      });
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _reportError = error.toString();
        _reportLoading = false;
      });
    }
  }

  static const _navGroups = <_NavGroup>[
    _NavGroup('SCHOOL WORKSPACE', [
      _NavItem(_WorkspaceSection.overview, 'Overview', Icons.grid_view_rounded),
      _NavItem(_WorkspaceSection.students, 'Students', Icons.groups_2_outlined),
      _NavItem(_WorkspaceSection.admissions, 'Admissions',
          Icons.person_add_alt_1_outlined),
      _NavItem(_WorkspaceSection.attendance, 'Attendance',
          Icons.fact_check_outlined),
    ]),
    _NavGroup('ACADEMICS', [
      _NavItem(_WorkspaceSection.academics, 'Academics',
          Icons.menu_book_outlined),
    ]),
    _NavGroup('FINANCE', [
      _NavItem(_WorkspaceSection.fees, 'Fees',
          Icons.account_balance_wallet_outlined),
      _NavItem(_WorkspaceSection.reports, 'Reports', Icons.bar_chart_rounded),
    ]),
    _NavGroup('OPERATIONS', [
      _NavItem(_WorkspaceSection.staff, 'Staff & HR', Icons.badge_outlined),
      _NavItem(_WorkspaceSection.library, 'Library', Icons.auto_stories_outlined),
      _NavItem(_WorkspaceSection.transport, 'Transport',
          Icons.directions_bus_outlined),
      _NavItem(_WorkspaceSection.inventory, 'Inventory',
          Icons.inventory_2_outlined),
      _NavItem(_WorkspaceSection.visitors, 'Visitors & gate',
          Icons.meeting_room_outlined),
    ]),
    _NavGroup('ENGAGEMENT', [
      _NavItem(_WorkspaceSection.announcements, 'Announcements',
          Icons.campaign_outlined),
    ]),
    _NavGroup('ADMINISTRATION', [
      _NavItem(_WorkspaceSection.settings, 'Settings & audit',
          Icons.settings_outlined),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1120;
    final user = context.watch<AuthService>().user;

    return Scaffold(
      backgroundColor: context.kitCanvas,
      drawer:
          wide ? null : Drawer(child: _buildSidebar(context, compact: true)),
      appBar: wide
          ? null
          : AppBar(
              backgroundColor: context.kitSurface,
              surfaceTintColor: Colors.transparent,
              title: const _BrandMark(compact: true),
              actions: [
                const ThemeToggleButton(),
                _profileButton(context, user?.email),
              ],
            ),
      body: Row(
        children: [
          if (wide) SizedBox(width: 248, child: _buildSidebar(context)),
          Expanded(
            child: Column(
              children: [
                if (wide) _buildTopbar(context, user?.email),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        wide ? 34 : 20, 28, wide ? 34 : 20, 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1360),
                        child: _buildSection(context, width),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, double width) {
    switch (_section) {
      case _WorkspaceSection.students:
        return const StudentsPage();
      case _WorkspaceSection.admissions:
        return const AdmissionsPage();
      case _WorkspaceSection.attendance:
        return const AttendancePage();
      case _WorkspaceSection.academics:
        return const AcademicsPage();
      case _WorkspaceSection.fees:
        return const FeesPage();
      case _WorkspaceSection.reports:
        return const ReportsPage();
      case _WorkspaceSection.staff:
        return const StaffPage();
      case _WorkspaceSection.library:
        return const LibraryPage();
      case _WorkspaceSection.transport:
        return const TransportPage();
      case _WorkspaceSection.inventory:
        return const InventoryPage();
      case _WorkspaceSection.visitors:
        return const VisitorsPage();
      case _WorkspaceSection.announcements:
        return const AnnouncementsPage();
      case _WorkspaceSection.settings:
        return const SettingsPage();
      case _WorkspaceSection.overview:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcome(context),
            const SizedBox(height: 24),
            _buildStats(context, width),
            const SizedBox(height: 20),
            if (!_apiMode) ...[
              _buildInsights(context, width),
              const SizedBox(height: 20),
              _buildBottomRow(context, width),
            ] else ...[
              const SizedBox(height: 20),
              _buildLiveOverviewStatus(),
            ],
            const SizedBox(height: 18),
            _apiMode ? const _LiveDataNote() : const _DemoNote(),
          ],
        );
    }
  }

  Widget _buildSidebar(BuildContext context, {bool compact = false}) {
    return Container(
      color: context.kitSurface,
      padding:
          EdgeInsets.fromLTRB(compact ? 22 : 20, compact ? 28 : 26, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact)
            const _BrandMark()
          else
            Text('Workspace', style: TextStyle(color: context.kitSubtle)),
          const SizedBox(height: 26),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var groupIndex = 0;
                      groupIndex < _navGroups.length;
                      groupIndex++) ...[
                    if (groupIndex > 0) const SizedBox(height: 16),
                    _Eyebrow(_navGroups[groupIndex].label),
                    const SizedBox(height: 8),
                    for (final item in _navGroups[groupIndex].items)
                      _SidebarItem(
                        item: item,
                        selected: _section == item.section,
                        onTap: () {
                          setState(() => _section = item.section);
                          if (compact) Navigator.pop(context);
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.kitWash(kKitBlue),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.help_outline_rounded, color: _blue, size: 19),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Need a hand?',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.kitInk,
                              fontSize: 12)),
                      SizedBox(height: 4),
                      Text('Your school workspace guide',
                          style: TextStyle(color: context.kitSubtle, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('ASHTHVINAYAK SCHOOL  •  PREVIEW',
              style: TextStyle(
                  color: context.kitSubtle, fontSize: 10, letterSpacing: 1.1)),
        ],
      ),
    );
  }

  Widget _buildTopbar(BuildContext context, String? email) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 34),
      decoration: BoxDecoration(
          color: context.kitSurface,
          border: Border(bottom: BorderSide(color: context.kitLine))),
      child: Row(
        children: [
          Text('School workspace',
              style: TextStyle(color: context.kitSubtle, fontSize: 13)),
          const Spacer(),
          SizedBox(
            width: 250,
            height: 42,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search modules...',
                hintStyle:
                    TextStyle(color: context.kitSubtle, fontSize: 12),
                prefixIcon: Icon(Icons.search, size: 18, color: context.kitSubtle),
                filled: true,
                fillColor: context.kitCanvas,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide.none),
              ),
              onSubmitted: _openModule,
            ),
          ),
          const SizedBox(width: 14),
          const ThemeToggleButton(),
          const SizedBox(width: 2),
          _profileButton(context, email),
        ],
      ),
    );
  }

  Widget _profileButton(BuildContext context, String? email) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: PopupMenuButton<String>(
        tooltip: 'Account menu',
        onSelected: (value) async {
          if (value == 'exit') {
            await context.read<AuthService>().signOut();
            if (context.mounted)
              Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
              value: 'exit',
              child: Text(email == null ? 'Exit demo' : 'Sign out')),
        ],
        child: Row(
          children: [
            CircleAvatar(
                radius: 17,
                backgroundColor: context.kitWash(kKitBlue),
                child: Icon(Icons.person_outline, size: 19, color: _blue)),
            if (MediaQuery.sizeOf(context).width >= 700) ...[
              const SizedBox(width: 9),
              Text(email == null ? 'School Admin' : email,
                  style: TextStyle(
                      color: context.kitInk, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(width: 5),
              Icon(Icons.keyboard_arrow_down, color: context.kitSubtle, size: 18),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final stacked = constraints.maxWidth < 640;
      final heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Good morning, School Admin 👋',
              style: TextStyle(
                  color: context.kitInk,
                  fontSize: constraints.maxWidth < 500 ? 22 : 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6)),
          const SizedBox(height: 6),
          Text('Here’s what’s happening at your school today.',
              style: TextStyle(color: context.kitSubtle, fontSize: 13)),
        ],
      );
      final controls = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButton.icon(
            onPressed: () => _showMessage(
                'Calendar is part of the upcoming school setup workflow.'),
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(kitDate(DateTime.now().toIso8601String())),
            style: OutlinedButton.styleFrom(
                foregroundColor: context.kitInk,
                side: BorderSide(color: context.kitLine),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _showQuickActions,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Quick action'),
            style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13)),
          ),
        ],
      );
      if (stacked)
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 16), controls]);
      return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Expanded(child: heading), controls]);
    });
  }

  Widget _buildStats(BuildContext context, double screenWidth) {
    if (_apiMode && _report == null) {
      return _Panel(
        child: _reportLoading
            ? const LinearProgressIndicator()
            : Row(children: [
                const Expanded(
                    child: Text('Live school summary could not be loaded.')),
                TextButton(
                    onPressed: _loadOverview, child: const Text('Retry')),
              ]),
      );
    }
    final columns = screenWidth >= 1450
        ? 4
        : screenWidth >= 850
            ? 2
            : 1;
    final stats = _apiMode
        ? _liveStats()
        : <_StatData>[
            const _StatData('Total students', '1,284', '+8.2%',
                Icons.groups_2_outlined, Color(0xFF2864E8), 'from last month'),
            const _StatData(
                'Present today',
                '1,196',
                '93.1%',
                Icons.fact_check_outlined,
                Color(0xFF19A773),
                'attendance rate'),
            const _StatData(
                'Fees collected',
                '₹8.42L',
                '+12.4%',
                Icons.account_balance_wallet_outlined,
                Color(0xFFF19A38),
                'this month'),
            const _StatData(
                'Pending admissions',
                '24',
                '8 new',
                Icons.person_add_alt_1_outlined,
                Color(0xFF8B64D9),
                'applications to review'),
          ];
    return LayoutBuilder(builder: (context, box) {
      final gap = 14.0;
      final itemWidth = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final stat in stats)
          SizedBox(width: itemWidth, child: _StatCard(data: stat)),
      ]);
    });
  }

  List<_StatData> _liveStats() {
    final studentRows = (_report?['students'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    final admissionRows = (_report?['admissions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    final attendanceRows =
        (_report?['attendanceToday'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>();
    int count(List<Map<String, dynamic>> rows, String? status) => rows
        .where((row) => status == null || row['status'] == status)
        .fold<int>(
            0,
            (sum, row) =>
                sum +
                ((row['count'] as num?)?.toInt() ??
                    int.tryParse('${row['count']}') ??
                    0));
    final totalStudents = count(studentRows.toList(), null);
    final present = count(attendanceRows.toList(), 'present');
    final attendanceTotal = count(attendanceRows.toList(), null);
    final fees = _report?['fees'] as Map<String, dynamic>? ?? const {};
    final collectedPaise = int.tryParse('${fees['paid_paise'] ?? 0}') ?? 0;
    final pendingAdmissions = count(admissionRows.toList(), null);
    return [
      _StatData('Total students', '$totalStudents', 'Live',
          Icons.groups_2_outlined, const Color(0xFF2864E8), 'school records'),
      _StatData(
          'Present today',
          '$present',
          attendanceTotal == 0
              ? '—'
              : '${(present * 100 / attendanceTotal).round()}%',
          Icons.fact_check_outlined,
          const Color(0xFF19A773),
          'marked today'),
      _StatData(
          'Fees collected',
          '₹${(collectedPaise / 100).toStringAsFixed(0)}',
          'Live',
          Icons.account_balance_wallet_outlined,
          const Color(0xFFF19A38),
          'recorded payments'),
      _StatData(
          'Admissions',
          '$pendingAdmissions',
          'Live',
          Icons.person_add_alt_1_outlined,
          const Color(0xFF8B64D9),
          'applications'),
    ];
  }

  Widget _buildLiveOverviewStatus() {
    if (_reportLoading) return const LinearProgressIndicator();
    if (_reportError != null) {
      return _Panel(
          child: Row(children: [
        Icon(Icons.cloud_off_outlined, color: context.kitSubtle),
        const SizedBox(width: 10),
        Expanded(child: Text('Live summary unavailable: $_reportError')),
        TextButton(onPressed: _loadOverview, child: const Text('Retry')),
      ]));
    }
    return _Panel(
        child: Text(
            'Summary values come from the school database. Detailed charts and activity feed are not connected yet.',
            style: TextStyle(color: context.kitSubtle)));
  }

  Widget _buildInsights(BuildContext context, double width) {
    final split = width >= 1000;
    return LayoutBuilder(builder: (context, box) {
      final left = _AttendanceCard(
        period: _period,
        onPeriodChanged: (value) => setState(() => _period = value),
      );
      final right = const _ClassStrengthCard();
      if (!split)
        return Column(children: [left, const SizedBox(height: 18), right]);
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 6, child: left),
        const SizedBox(width: 18),
        Expanded(flex: 4, child: right)
      ]);
    });
  }

  Widget _buildBottomRow(BuildContext context, double width) {
    final split = width >= 1000;
    const events = _UpcomingCard();
    const activity = _ActivityCard();
    if (!split)
      return Column(children: [events, const SizedBox(height: 18), activity]);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Expanded(child: events),
      const SizedBox(width: 18),
      const Expanded(child: activity)
    ]);
  }

  void _showQuickActions() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.kitSurface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quick actions',
                    style: TextStyle(
                        color: context.kitInk,
                        fontSize: 20,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                for (final action in const [
                  (
                    'Add a student',
                    Icons.person_add_alt_1_outlined,
                    _WorkspaceSection.students
                  ),
                  (
                    'Take attendance',
                    Icons.fact_check_outlined,
                    _WorkspaceSection.attendance
                  ),
                  (
                    'Record a fee payment',
                    Icons.payments_outlined,
                    _WorkspaceSection.fees
                  ),
                  (
                    'Post an announcement',
                    Icons.campaign_outlined,
                    _WorkspaceSection.announcements
                  ),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                        backgroundColor: context.kitWash(kKitBlue),
                        child: Icon(action.$2, color: _blue, size: 19)),
                    title: Text(action.$1,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: context.kitInk)),
                    trailing: Icon(Icons.arrow_forward_ios_rounded,
                        size: 14, color: context.kitSubtle),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _section = action.$3);
                    },
                  ),
              ]),
        ),
      ),
    );
  }

  /// Opens the sidebar module whose name matches the search text.
  void _openModule(String query) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return;
    for (final group in _navGroups) {
      for (final item in group.items) {
        if (item.label.toLowerCase().contains(term)) {
          setState(() => _section = item.section);
          _showMessage('Opened ${item.label}.');
          return;
        }
      }
    }
    _showMessage(
        'No module matches “$query”. Try students, fees, library or reports.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              color: _blue, borderRadius: BorderRadius.circular(10)),
          child:
              const Icon(Icons.school_rounded, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 160,
          child: Text('ASHTHVINAYAK\nINTERNATIONAL SCHOOL',
              maxLines: 2,
              style: TextStyle(
                  color: context.kitInk,
                  fontSize: compact ? 10 : 11,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .2)),
        ),
      ]);
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(label,
      style: TextStyle(
          color: context.kitSubtle,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2));
}

class _NavItem {
  const _NavItem(this.section, this.label, this.icon);
  final _WorkspaceSection section;
  final String label;
  final IconData icon;
}

class _NavGroup {
  const _NavGroup(this.label, this.items);
  final String label;
  final List<_NavItem> items;
}

enum _WorkspaceSection {
  overview,
  students,
  admissions,
  attendance,
  academics,
  fees,
  reports,
  staff,
  library,
  transport,
  inventory,
  visitors,
  announcements,
  settings,
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem(
      {required this.item, required this.selected, required this.onTap});
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Material(
          color: selected ? context.kitWash(kKitBlue) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(children: [
                Icon(item.icon, size: 19, color: selected ? _blue : context.kitSubtle),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: selected ? _blue : context.kitSubtle,
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                          color: _blue, shape: BoxShape.circle)),
                ],
              ]),
            ),
          ),
        ),
      );
}

class _StatData {
  const _StatData(
      this.label, this.value, this.delta, this.icon, this.color, this.caption);
  final String label;
  final String value;
  final String delta;
  final IconData icon;
  final Color color;
  final String caption;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});
  final _StatData data;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: context.kitSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.kitLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: context.kitSubtle, fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 8),
            Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    color: data.color.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(data.icon, color: data.color, size: 18)),
          ]),
          const SizedBox(height: 15),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(data.value,
                style: TextStyle(
                    color: context.kitInk,
                    fontSize: 25,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8)),
            const SizedBox(width: 8),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                    color: context.kitWash(kKitGreen),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(data.delta,
                    style: TextStyle(
                        color: context.kitGood,
                        fontSize: 10,
                        fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 8),
          Text(data.caption,
              style: TextStyle(color: context.kitSubtle, fontSize: 11)),
        ]),
      );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
            color: context.kitSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.kitLine)),
        child: child,
      );
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.period, required this.onPeriodChanged});
  final String period;
  final ValueChanged<String> onPeriodChanged;
  @override
  Widget build(BuildContext context) => _Panel(
        padding: const EdgeInsets.fromLTRB(20, 19, 20, 15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: _PanelTitle(
                    title: 'Attendance overview',
                    subtitle: 'Daily student attendance')),
            DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                    value: period,
                    style: TextStyle(color: context.kitSubtle, fontSize: 11),
                    items: const [
                      DropdownMenuItem(
                          value: 'This week', child: Text('This week')),
                      DropdownMenuItem(
                          value: 'Last week', child: Text('Last week'))
                    ],
                    onChanged: (value) {
                      if (value != null) onPeriodChanged(value);
                    })),
          ]),
          const SizedBox(height: 12),
          SizedBox(
              height: 175,
              child: CustomPaint(
                  size: Size.infinite,
                  painter: _AttendanceChartPainter(
                      isLastWeek: period == 'Last week',
                      gridColor: context.kitLine,
                      labelColor: context.kitSubtle))),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _LegendDot(color: _blue, label: 'Present'),
            SizedBox(width: 24),
            _LegendDot(color: context.kitWashLine(kKitBlue), label: 'Absent / late'),
          ]),
        ]),
      );
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: TextStyle(
                color: context.kitInk, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle,
            style: TextStyle(color: context.kitSubtle, fontSize: 11)),
      ]);
}

class _AttendanceChartPainter extends CustomPainter {
  _AttendanceChartPainter({
    required this.isLastWeek,
    required this.gridColor,
    required this.labelColor,
  });
  final bool isLastWeek;
  final Color gridColor;
  final Color labelColor;
  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const bottom = 22.0;
    const top = 10.0;
    final chart =
        Rect.fromLTRB(left, top, size.width - 8, size.height - bottom);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final textStyle = TextStyle(color: labelColor, fontSize: 9);
    for (var i = 0; i < 4; i++) {
      final y = chart.top + chart.height * i / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final label = ['100%', '90%', '80%', '70%'][i];
      final tp = TextPainter(
          text: TextSpan(text: label, style: textStyle),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }
    const points = <double>[.83, .91, .88, .96, .9, .95];
    final values = isLastWeek ? <double>[.79, .85, .92, .89, .87, .93] : points;
    final line = Path();
    for (var i = 0; i < values.length; i++) {
      final x = chart.left + chart.width * i / (values.length - 1);
      final y = chart.bottom - chart.height * ((values[i] - .7) / .3);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    final fill = Path.from(line)
      ..lineTo(chart.right, chart.bottom)
      ..lineTo(chart.left, chart.bottom)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0x332864E8), Color(0x002864E8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter)
              .createShader(chart));
    canvas.drawPath(
        line,
        Paint()
          ..color = _blue
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < values.length; i++) {
      final x = chart.left + chart.width * i / (values.length - 1);
      final y = chart.bottom - chart.height * ((values[i] - .7) / .3);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = _blue);
      final tp = TextPainter(
          text: TextSpan(
              text: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][i],
              style: textStyle),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, chart.bottom + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceChartPainter oldDelegate) =>
      oldDelegate.isLastWeek != isLastWeek;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: context.kitSubtle, fontSize: 10))
      ]);
}

class _ClassStrengthCard extends StatelessWidget {
  const _ClassStrengthCard();
  static const _classes = [
    ('Nursery', 68, .55),
    ('Primary', 342, .74),
    ('Middle', 418, .9),
    ('Secondary', 456, .98)
  ];
  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PanelTitle(
              title: 'Student strength',
              subtitle: 'Enrollment by school stage'),
          const SizedBox(height: 18),
          for (var i = 0; i < _classes.length; i++) ...[
            Row(children: [
              Expanded(
                  child: Text(_classes[i].$1,
                      style: TextStyle(
                          color: context.kitSubtle, fontSize: 11))),
              Text('${_classes[i].$2}',
                  style: TextStyle(
                      color: context.kitInk, fontSize: 11, fontWeight: FontWeight.w700))
            ]),
            const SizedBox(height: 7),
            ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                    value: _classes[i].$3,
                    minHeight: 7,
                    backgroundColor: context.kitLine,
                    color: [
                      const Color(0xFF86A7FF),
                      const Color(0xFF5D85F1),
                      const Color(0xFF3D6CE8),
                      const Color(0xFF244EC4)
                    ][i])),
            if (i < _classes.length - 1) const SizedBox(height: 16),
          ],
          const SizedBox(height: 18),
          Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: context.kitCanvas,
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Icon(Icons.info_outline, size: 15, color: context.kitSubtle),
                SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Enrollment snapshot for the current academic year',
                        style: TextStyle(color: context.kitSubtle, fontSize: 10)))
              ])),
        ]),
      );
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard();
  @override
  Widget build(BuildContext context) => _Panel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _PanelTitle(
            title: 'Upcoming at school',
            subtitle: 'Important dates and reminders'),
        const SizedBox(height: 12),
        const _EventRow(
            day: '15',
            month: 'DEC',
            title: 'Grade 10 • Mathematics',
            subtitle: 'Unit test · 9:00 AM',
            color: Color(0xFF2864E8)),
        Divider(height: 1, color: context.kitLine),
        const _EventRow(
            day: '18',
            month: 'DEC',
            title: 'Fee installment due',
            subtitle: 'Term 2 · 36 students pending',
            color: Color(0xFFF19A38)),
        Divider(height: 1, color: context.kitLine),
        const _EventRow(
            day: '22',
            month: 'DEC',
            title: 'Winter break begins',
            subtitle: 'School calendar · All grades',
            color: Color(0xFF19A773)),
      ]));
}

class _EventRow extends StatelessWidget {
  const _EventRow(
      {required this.day,
      required this.month,
      required this.title,
      required this.subtitle,
      required this.color});
  final String day;
  final String month;
  final String title;
  final String subtitle;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(
            width: 40,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
                color: color.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(9)),
            child: Column(children: [
              Text(day,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w800, fontSize: 15)),
              Text(month,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 8,
                      letterSpacing: .6))
            ])),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  color: context.kitInk, fontWeight: FontWeight.w600, fontSize: 11)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: context.kitSubtle, fontSize: 10))
        ])),
        Icon(Icons.chevron_right, color: context.kitSubtle, size: 18),
      ]));
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard();
  @override
  Widget build(BuildContext context) => _Panel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _PanelTitle(
            title: 'Recent activity',
            subtitle: 'Latest updates across your school'),
        const SizedBox(height: 12),
        const _ActivityRow(
            icon: Icons.person_add_alt_1_outlined,
            color: Color(0xFF2864E8),
            title: 'New admission application',
            detail: 'Aarav Patel · Grade 6',
            time: '10 min ago'),
        const _ActivityRow(
            icon: Icons.payments_outlined,
            color: Color(0xFF19A773),
            title: 'Fee payment recorded',
            detail: '₹12,500 · Meera Shah',
            time: '42 min ago'),
        const _ActivityRow(
            icon: Icons.fact_check_outlined,
            color: Color(0xFF8B64D9),
            title: 'Attendance submitted',
            detail: 'Grade 8A · R. Kulkarni',
            time: '1 hr ago'),
      ]));
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow(
      {required this.icon,
      required this.color,
      required this.title,
      required this.detail,
      required this.time});
  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String time;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  color: context.kitInk, fontWeight: FontWeight.w600, fontSize: 11)),
          const SizedBox(height: 4),
          Text(detail, style: TextStyle(color: context.kitSubtle, fontSize: 10))
        ])),
        Text(time,
            style: TextStyle(color: context.kitSubtle, fontSize: 9)),
      ]));
}

class _DemoNote extends StatelessWidget {
  const _DemoNote();
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
          color: context.kitWash(kKitAmber),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.kitWashLine(kKitAmber))),
      child: const Row(children: [
        Icon(Icons.visibility_outlined, size: 16, color: Color(0xFF9D7628)),
        SizedBox(width: 9),
        Expanded(
            child: Text(
                'Demo preview · The figures and activity shown here are sample data, not live school records.',
                style: TextStyle(color: Color(0xFF836A38), fontSize: 11)))
      ]));
}

class _LiveDataNote extends StatelessWidget {
  const _LiveDataNote();
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
          color: context.kitWash(kKitGreen),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.kitWashLine(kKitGreen))),
      child: Row(children: [
        Icon(Icons.cloud_done_outlined, size: 16, color: context.kitGood),
        SizedBox(width: 9),
        Expanded(
            child: Text(
                'Live workspace · Summary values are loaded from the school API.',
                style: TextStyle(color: Color(0xFF3C745B), fontSize: 11)))
      ]));
}
