import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String _range = 'This term';

  Map<String, dynamic>? _overview;

  final List<_MonthPoint> _demoMonths = const [
    _MonthPoint('Jul', 82, 96, 420000),
    _MonthPoint('Aug', 94, 104, 512000),
    _MonthPoint('Sep', 88, 118, 468000),
    _MonthPoint('Oct', 101, 126, 594000),
    _MonthPoint('Nov', 96, 112, 552000),
    _MonthPoint('Dec', 108, 138, 642000),
  ];

  final List<_StagePoint> _demoStages = const [
    _StagePoint('Enquiries', 248, Color(0xFF718096)),
    _StagePoint('Applications', 182, kKitBlue),
    _StagePoint('Shortlisted', 121, kKitPurple),
    _StagePoint('Admitted', 96, kKitGreen),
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
      final response = await _api.get('/reports/overview');
      if (!mounted) return;
      setState(() {
        _overview = response['data'] as Map<String, dynamic>?;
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

  int _countRows(List<dynamic>? rows, {String? status}) {
    var total = 0;
    for (final row in (rows ?? const []).whereType<Map<String, dynamic>>()) {
      if (status != null && row['status'] != status) continue;
      total += (row['count'] as num?)?.toInt() ??
          int.tryParse('${row['count']}') ??
          0;
    }
    return total;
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

    final studentRows = _overview?['students'] as List<dynamic>?;
    final admissionRows = _overview?['admissions'] as List<dynamic>?;
    final attendanceRows = _overview?['attendanceToday'] as List<dynamic>?;
    final fees = _overview?['fees'] as Map<String, dynamic>? ?? const {};

    final totalStudents =
        _live ? _countRows(studentRows) : 1284;
    final present = _live ? _countRows(attendanceRows, status: 'present') : 1196;
    final marked = _live ? _countRows(attendanceRows) : 1208;
    final attendanceRate =
        marked == 0 ? 0.0 : (present * 100 / marked).clamp(0, 100).toDouble();
    final paidPaise =
        int.tryParse('${fees['paid_paise'] ?? 0}') ?? 0;
    final duePaise = int.tryParse('${fees['due_paise'] ?? 0}') ?? 0;
    final collected = _live ? paidPaise : 84200000;
    final pendingFees =
        _live ? (duePaise - paidPaise).clamp(0, 1 << 62).toInt() : 31500000;
    final admissions = _live ? _countRows(admissionRows) : 138;
    final feeProgress = duePaise <= 0 ? 0.0 : (paidPaise / duePaise).clamp(0, 1).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Reports',
          subtitle: 'Enrollment, attendance, admissions and fee collection',
          actions: [
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                        'Scheduled report exports arrive with the reporting service.'),
                  ),
                );
              },
              icon: const Icon(Icons.download_outlined, size: 17),
              label: const Text('Export'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.kitInk,
                side: BorderSide(color: context.kitLine),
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
              label: 'Students enrolled',
              value: '$totalStudents',
              icon: Icons.groups_2_outlined,
              color: kKitBlue,
              caption: 'active school records'),
          KitStat(
              label: 'Attendance today',
              value: '${attendanceRate.toStringAsFixed(1)}%',
              icon: Icons.fact_check_outlined,
              color: kKitGreen,
              caption: '$present of $marked marked'),
          KitStat(
              label: 'Fees collected',
              value: kitMoney(collected),
              icon: Icons.account_balance_wallet_outlined,
              color: kKitAmber,
              caption: 'recorded payments'),
          KitStat(
              label: 'Admissions',
              value: '$admissions',
              icon: Icons.person_add_alt_1_outlined,
              color: kKitPurple,
              caption: 'applications this term'),
        ]),
        const SizedBox(height: 18),
        LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 960;
          final left = KitPanel(
            title: 'Admissions and enrollment',
            subtitle: 'Monthly applications versus enrolled students',
            trailing: _PeriodChip(
              value: _range,
              onChanged: (value) => setState(() => _range = value),
            ),
            child: SizedBox(
              height: 210,
              child: CustomPaint(
                size: Size.infinite,
                painter: _GroupedBarPainter(
                  months: _demoMonths,
                  accent: kKitPurple,
                  secondary: kKitBlue,
                  gridColor: context.kitLine,
                  labelColor: context.kitSubtle,
                ),
              ),
            ),
          );
          final right = KitPanel(
            title: 'Fee collection',
            subtitle: 'Collected against the assigned total',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(kitMoney(collected),
                        style: TextStyle(
                            color: context.kitInk,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8)),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        _live
                            ? '${(feeProgress * 100).round()}% of assigned'
                            : '72% of assigned',
                        style: TextStyle(
                            color: context.kitSubtle, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                KitBar(
                    fraction: _live ? feeProgress : .72,
                    color: kKitGreen,
                    height: 10),
                const SizedBox(height: 16),
                _KeyRow(
                    label: 'Outstanding balance',
                    value: kitMoney(pendingFees),
                    color: kKitAmber),
                const SizedBox(height: 10),
                _KeyRow(
                    label: 'Payment records',
                    value: _live ? 'Live ledger' : 'Manual + gateway',
                    color: kKitBlue),
                const SizedBox(height: 10),
                _KeyRow(
                    label: 'Reconciliation',
                    value: _live ? 'Pending review' : 'Sample period',
                    color: kKitPurple),
                const SizedBox(height: 16),
                Text(
                  'This summary counts recorded payments only. It does not settle any payment method or gateway.',
                  style: TextStyle(color: context.kitSubtle, fontSize: 10.5),
                ),
              ],
            ),
          );
          if (!wide) {
            return Column(children: [left, const SizedBox(height: 16), right]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: left),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: right),
            ],
          );
        }),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 960;
          final funnel = KitPanel(
            title: 'Admission pipeline',
            subtitle: 'Applications by review stage',
            child: Column(
              children: [
                for (var i = 0; i < _demoStages.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  Row(children: [
                    SizedBox(
                      width: 92,
                      child: Text(_demoStages[i].label,
                          style: TextStyle(
                              color: context.kitInk, fontSize: 11.5)),
                    ),
                    Expanded(
                      child: KitBar(
                        fraction: _demoStages[i].value /
                            _demoStages.first.value.toDouble(),
                        color: _demoStages[i].color,
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${_demoStages[i].value}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            color: context.kitInk,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ]),
                ],
              ],
            ),
          );
          final growth = KitPanel(
            title: 'Attendance trend',
            subtitle: 'Daily marked-present rate',
            child: SizedBox(
              height: 165,
              child: CustomPaint(
                size: Size.infinite,
                painter: _LinePainter(
                  values: const [.90, .94, .89, .96, .93, .97, .95],
                  labels: const ['M', 'T', 'W', 'T', 'F', 'S'],
                  gridColor: context.kitLine,
                  labelColor: context.kitSubtle,
                ),
              ),
            ),
          );
          if (!wide) {
            return Column(children: [funnel, const SizedBox(height: 16), growth]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: funnel),
              const SizedBox(width: 16),
              Expanded(flex: 7, child: growth),
            ],
          );
        }),
        const SizedBox(height: 16),
        KitModeNote(
          live: _live,
          demoMessage:
              'Demo preview · Charts mix sample trends with the overview figures. Trends are illustrative until historical data is recorded.',
          liveMessage:
              'Live workspace · Headline figures and fee totals come from the school API. Trend lines remain illustrative until history accumulates.',
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        style: TextStyle(color: context.kitSubtle, fontSize: 11),
        items: const [
          DropdownMenuItem(value: 'This term', child: Text('This term')),
          DropdownMenuItem(value: 'Last term', child: Text('Last term')),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label,
              style: TextStyle(color: context.kitSubtle, fontSize: 11)),
        ),
        Text(value,
            style: TextStyle(
                color: context.kitInk,
                fontSize: 11,
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _MonthPoint {
  const _MonthPoint(this.label, this.applications, this.enrolled, this.fees);
  final String label;
  final int applications;
  final int enrolled;
  final int fees;
}

class _StagePoint {
  const _StagePoint(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _GroupedBarPainter extends CustomPainter {
  _GroupedBarPainter({
    required this.months,
    required this.accent,
    required this.secondary,
    required this.gridColor,
    required this.labelColor,
  });

  final List<_MonthPoint> months;
  final Color accent;
  final Color secondary;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const bottom = 24.0;
    const top = 8.0;
    const left = 6.0;
    final chart = Rect.fromLTRB(left, top, size.width - 4, size.height - bottom);
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final textStyle = TextStyle(color: labelColor, fontSize: 9);
    for (var i = 0; i <= 3; i++) {
      final y = chart.top + chart.height * i / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
    }
    final maxValue = months
        .map((month) =>
            month.applications > month.enrolled
                ? month.applications
                : month.enrolled)
        .fold<int>(1, (best, value) => value > best ? value : best)
        .toDouble();
    final slot = chart.width / months.length;
    final barWidth = (slot - 18) / 2;
    for (var i = 0; i < months.length; i++) {
      final startX = chart.left + slot * i + 9;
      for (var series = 0; series < 2; series++) {
        final value =
            series == 0 ? months[i].applications : months[i].enrolled;
        final height = chart.height * (value / maxValue) * .92;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            startX + series * (barWidth + 4),
            chart.bottom - height,
            barWidth,
            height,
          ),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          rect,
          Paint()..color = (series == 0 ? accent : secondary).withValues(alpha: .85),
        );
      }
      final tp = TextPainter(
        text: TextSpan(text: months[i].label, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(chart.left + slot * i + slot / 2 - tp.width / 2,
            chart.bottom + 8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter oldDelegate) => false;
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.labels,
    required this.gridColor,
    required this.labelColor,
  });
  final List<double> values;
  final List<String> labels;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0;
    const bottom = 20.0;
    const top = 8.0;
    final chart = Rect.fromLTRB(left, top, size.width - 6, size.height - bottom);
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final textStyle = TextStyle(color: labelColor, fontSize: 9);
    for (var i = 0; i < 4; i++) {
      final y = chart.top + chart.height * i / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
      final label = '${100 - i * 5}%';
      final tp = TextPainter(
          text: TextSpan(text: label, style: textStyle),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = chart.left +
          chart.width * (values.length == 1 ? 0 : i / (values.length - 1));
      final y = chart.bottom - chart.height * ((values[i] - .8) / .2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(chart.right, chart.bottom)
      ..lineTo(chart.left, chart.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x3319A773), Color(0x0019A773)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(chart),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = kKitGreen
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < values.length; i++) {
      final x = chart.left +
          chart.width * (values.length == 1 ? 0 : i / (values.length - 1));
      final y = chart.bottom - chart.height * ((values[i] - .8) / .2);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(x, y), 2.4, Paint()..color = kKitGreen);
      final tp = TextPainter(
          text: TextSpan(
              text: labels[i % labels.length], style: textStyle),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, chart.bottom + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.values != values;
}
