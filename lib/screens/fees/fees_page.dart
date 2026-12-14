import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';

import '../../services/edunexa_api.dart';

const _feeNavy = Color(0xFF14233B);
const _feeBlue = Color(0xFF2864E8);
const _feeMuted = Color(0xFF718096);

class _FeeAccount {
  _FeeAccount(
      {required this.name,
      required this.id,
      required this.grade,
      required this.guardian,
      required this.total,
      required this.paid,
      this.accountId,
      this.studentId});
  final String name;
  final String id;
  final String grade;
  final String guardian;
  final int total;
  int paid;
  final String? accountId;
  final String? studentId;
  int get balance => total - paid;
  String get status => balance == 0
      ? 'Paid'
      : paid == 0
          ? 'Due'
          : 'Partial';
}

class FeesPage extends StatefulWidget {
  const FeesPage({super.key});

  @override
  State<FeesPage> createState() => _FeesPageState();
}

class _FeesPageState extends State<FeesPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _apiMode = false;
  bool _loading = false;
  String? _apiError;
  String _status = 'All';
  late final List<_FeeAccount> _accounts = [
    _FeeAccount(
        name: 'Meera Shah',
        id: 'EN-2026-1038',
        grade: 'Grade 8 B',
        guardian: 'Nisha Shah',
        total: 84000,
        paid: 72000),
    _FeeAccount(
        name: 'Aarav Patel',
        id: 'EN-2026-1042',
        grade: 'Grade 6 A',
        guardian: 'Kiran Patel',
        total: 76000,
        paid: 76000),
    _FeeAccount(
        name: 'Kabir Joshi',
        id: 'EN-2026-1009',
        grade: 'Grade 7 A',
        guardian: 'Amit Joshi',
        total: 78000,
        paid: 48000),
    _FeeAccount(
        name: 'Anaya Deshmukh',
        id: 'EN-2026-1017',
        grade: 'Grade 10 C',
        guardian: 'Sonal Deshmukh',
        total: 96000,
        paid: 36000),
    _FeeAccount(
        name: 'Sara Fernandes',
        id: 'EN-2026-0994',
        grade: 'Grade 5 B',
        guardian: 'Lena Fernandes',
        total: 68000,
        paid: 68000),
    _FeeAccount(
        name: 'Reyansh Gupta',
        id: 'EN-2026-0981',
        grade: 'Grade 9 A',
        guardian: 'Neha Gupta',
        total: 92000,
        paid: 22000),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _apiMode = _api.isLiveMode;
    if (_apiMode) {
      _accounts.clear();
      _loadAccounts();
    }
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _loading = true;
      _apiError = null;
    });
    try {
      final response = await _api.get('/fees/accounts');
      final rows = (response['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) {
        int paise(Object? value) => int.tryParse(value?.toString() ?? '') ?? 0;
        return _FeeAccount(
          name: '${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'.trim(),
          id: row['enrollment_number']?.toString() ?? '',
          grade: 'Enrolled student',
          guardian: '—',
          total: paise(row['amount_due_paise']) ~/ 100,
          paid: paise(row['amount_paid_paise']) ~/ 100,
          accountId: row['fee_account_id']?.toString(),
          studentId: row['student_id']?.toString(),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _accounts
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
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined, size: 36, color: _feeMuted),
        const SizedBox(height: 10),
        const Text('Could not load fee accounts'),
        const SizedBox(height: 6),
        Text(_apiError!, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        OutlinedButton.icon(
            onPressed: _loadAccounts,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry')),
      ]));
    }
    final query = _search.text.toLowerCase().trim();
    final accounts = _accounts.where((account) {
      final matchesQuery = query.isEmpty ||
          account.name.toLowerCase().contains(query) ||
          account.id.toLowerCase().contains(query) ||
          account.guardian.toLowerCase().contains(query);
      final matchesStatus = _status == 'All' || account.status == _status;
      return matchesQuery && matchesStatus;
    }).toList();
    final collected =
        _accounts.fold<int>(0, (total, account) => total + account.paid);
    final assigned =
        _accounts.fold<int>(0, (total, account) => total + account.total);
    final outstanding = assigned - collected;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        const title =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Fees & collection',
              style: TextStyle(
                  color: _feeNavy,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6)),
          SizedBox(height: 6),
          Text('Review balances and record school fee payments',
              style: TextStyle(color: _feeMuted, fontSize: 13)),
        ]);
        final action = FilledButton.icon(
            onPressed: _recordPayment,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Record payment'),
            style: FilledButton.styleFrom(
                backgroundColor: _feeBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13)));
        if (box.maxWidth < 650)
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 14), action]);
        return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, action]);
      }),
      const SizedBox(height: 22),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 900
            ? 3
            : box.maxWidth >= 520
                ? 2
                : 1;
        const gap = 12.0;
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          SizedBox(
              width: width,
              child: _FeeSummaryCard(
                  label: 'Collected',
                  value: _formatRupees(collected),
                  caption: 'Across listed accounts',
                  color: const Color(0xFF15966A),
                  icon: Icons.payments_outlined)),
          SizedBox(
              width: width,
              child: _FeeSummaryCard(
                  label: 'Outstanding',
                  value: _formatRupees(outstanding),
                  caption: 'Remaining balance',
                  color: const Color(0xFFE19A35),
                  icon: Icons.account_balance_wallet_outlined)),
          SizedBox(
              width: width,
              child: _FeeSummaryCard(
                  label: 'Collection rate',
                  value: assigned == 0
                      ? '0%'
                      : '${(collected * 100 / assigned).round()}%',
                  caption: 'For displayed demo records',
                  color: _feeBlue,
                  icon: Icons.trending_up_rounded)),
        ]);
      }),
      const SizedBox(height: 20),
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
                hintText: 'Search student or guardian...',
                hintStyle:
                    const TextStyle(color: Color(0xFF9AA5B5), fontSize: 11),
                prefixIcon:
                    const Icon(Icons.search, size: 18, color: _feeMuted),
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
          for (final choice in ['All', 'Due', 'Partial', 'Paid'])
            _StatusFilter(
                label: choice,
                selected: _status == choice,
                onTap: () => setState(() => _status = choice)),
          Text('${accounts.length} accounts',
              style: const TextStyle(color: _feeMuted, fontSize: 11)),
        ],
      ),
      const SizedBox(height: 14),
      Container(
          width: double.infinity,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEBEFF5))),
          child: accounts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(38),
                  child: Center(
                      child: Text('No fee accounts match your filters.',
                          style: TextStyle(color: _feeMuted))))
              : MediaQuery.sizeOf(context).width < 760
                  ? Column(children: [
                      for (var i = 0; i < accounts.length; i++)
                        _MobileFeeRow(
                            account: accounts[i],
                            divider: i < accounts.length - 1,
                            onReceipt: () => _showReceipt(accounts[i]),
                            onReminder: () => _showReminder(accounts[i]))
                    ])
                  : _FeeTable(
                      accounts: accounts,
                      onReceipt: _showReceipt,
                      onReminder: _showReminder)),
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
                        ? 'Live school data · Fee balances are loaded from the school API. Recording here creates a manual ledger entry; no payment gateway is called.'
                        : 'Demo preview · Fee balances are sample data. Payments are simulated and no money is collected.',
                    style: TextStyle(color: Color(0xFF836A38), fontSize: 11)))
          ])),
    ]);
  }

  Future<void> _recordPayment() async {
    if (_accounts.every((account) => account.balance == 0)) {
      _message('All demo balances are paid.');
      return;
    }
    var selected = _accounts.firstWhere((account) => account.balance > 0);
    var method = 'UPI';
    final amount = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result =
        await showDialog<({int amount, _FeeAccount account, String method})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
                title: Text(_apiMode
                    ? 'Record a manual payment'
                    : 'Record a demo payment'),
                content: SizedBox(
                    width: 430,
                    child: Form(
                        key: formKey,
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          DropdownButtonFormField<_FeeAccount>(
                              initialValue: selected,
                              isExpanded: true,
                              decoration:
                                  const InputDecoration(labelText: 'Student'),
                              items: _accounts
                                  .where((account) => account.balance > 0)
                                  .map((account) => DropdownMenuItem(
                                      value: account,
                                      child: Text(
                                          '${account.name} · ${_formatRupees(account.balance)} due',
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (value) {
                                if (value != null)
                                  refresh(() => selected = value);
                              }),
                          const SizedBox(height: 14),
                          TextFormField(
                              controller: amount,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Amount received',
                                  prefixText: '₹ '),
                              validator: (value) {
                                final parsed = int.tryParse(value ?? '');
                                if (parsed == null || parsed <= 0)
                                  return 'Enter a valid amount';
                                if (parsed > selected.balance)
                                  return 'Amount is above the remaining balance';
                                return null;
                              }),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                              initialValue: method,
                              decoration: const InputDecoration(
                                  labelText: 'Payment method'),
                              items: const [
                                'UPI',
                                'Bank transfer',
                                'Cash',
                                'Card'
                              ]
                                  .map((value) => DropdownMenuItem(
                                      value: value, child: Text(value)))
                                  .toList(),
                              onChanged: (value) {
                                if (value != null)
                                  refresh(() => method = value);
                              }),
                        ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        Navigator.pop(dialogContext, (
                          amount: int.parse(amount.text),
                          account: selected,
                          method: method
                        ));
                      },
                      child: Text(_apiMode
                          ? 'Save payment record'
                          : 'Add demo payment'))
                ],
              )),
    );
    amount.dispose();
    if (result == null || !mounted) return;
    if (_apiMode) {
      final accountId = result.account.accountId;
      if (accountId == null) {
        _message('This fee account has no API identifier.');
        return;
      }
      final method = switch (result.method) {
        'UPI' => 'upi',
        'Bank transfer' => 'bank_transfer',
        'Cash' => 'cash',
        _ => 'card',
      };
      final entropy = Random.secure();
      final idempotencyKey =
          '${DateTime.now().microsecondsSinceEpoch}-${List.generate(12, (_) => entropy.nextInt(16).toRadixString(16)).join()}';
      try {
        await _api.post('/fees/accounts/$accountId/payments', body: {
          'amountPaise': result.amount * 100,
          'paymentMethod': method,
          'idempotencyKey': idempotencyKey,
        });
        await _loadAccounts();
        _message('Manual payment record saved for ${result.account.name}.');
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
        if (mounted) _message('Payment record was not saved: $error');
      }
    } else {
      setState(() => result.account.paid += result.amount);
      _message(
          '${_formatRupees(result.amount)} demo ${result.method} payment recorded for ${result.account.name}.');
    }
  }

  void _showReceipt(_FeeAccount account) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
              title: const Text('Demo receipt'),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(account.id),
                    const SizedBox(height: 12),
                    Text('Paid to date: ${_formatRupees(account.paid)}'),
                    Text('Balance: ${_formatRupees(account.balance)}'),
                    const SizedBox(height: 14),
                    const Text('SAMPLE ONLY · NOT A VALID PAYMENT RECEIPT',
                        style: TextStyle(
                            color: Color(0xFFB77B15),
                            fontSize: 10,
                            fontWeight: FontWeight.w700))
                  ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'))
              ]));
  void _showReminder(_FeeAccount account) => _message(
      'Reminder for ${account.guardian} is a demo action and was not sent.');
  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}

String _formatRupees(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return '₹$digits';
  final lastThree = digits.substring(digits.length - 3);
  final rest = digits.substring(0, digits.length - 3);
  final grouped =
      rest.replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (match) => ',');
  return '₹$grouped,$lastThree';
}

class _FeeSummaryCard extends StatelessWidget {
  const _FeeSummaryCard(
      {required this.label,
      required this.value,
      required this.caption,
      required this.color,
      required this.icon});
  final String label;
  final String value;
  final String caption;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEBEFF5))),
      child: Row(children: [
        Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: color, size: 19)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: _feeMuted, fontSize: 11)),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(
                  color: _feeNavy, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(caption,
              style: const TextStyle(color: Color(0xFF9AA5B5), fontSize: 9))
        ]))
      ]));
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
              color: selected ? const Color(0xFFEFF3FF) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected
                      ? const Color(0xFFCFDAFF)
                      : const Color(0xFFE8EDF4))),
          child: Text(label,
              style: TextStyle(
                  color: selected ? _feeBlue : _feeMuted,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500))));
}

class _FeeTable extends StatelessWidget {
  const _FeeTable(
      {required this.accounts,
      required this.onReceipt,
      required this.onReminder});
  final List<_FeeAccount> accounts;
  final ValueChanged<_FeeAccount> onReceipt;
  final ValueChanged<_FeeAccount> onReminder;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
          headingRowHeight: 47,
          dataRowMinHeight: 62,
          dataRowMaxHeight: 62,
          horizontalMargin: 20,
          columnSpacing: 24,
          headingTextStyle: const TextStyle(
              color: _feeMuted, fontSize: 10, fontWeight: FontWeight.w700),
          columns: const [
            DataColumn(label: Text('STUDENT')),
            DataColumn(label: Text('CLASS')),
            DataColumn(label: Text('ASSIGNED')),
            DataColumn(label: Text('PAID')),
            DataColumn(label: Text('BALANCE')),
            DataColumn(label: Text('STATUS')),
            DataColumn(label: Text('ACTIONS'))
          ],
          rows: accounts
              .map((account) => DataRow(cells: [
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      CircleAvatar(
                          radius: 15,
                          backgroundColor: const Color(0xFFEAF0FF),
                          child: Text(
                              account.name
                                  .split(' ')
                                  .map((part) => part[0])
                                  .take(2)
                                  .join(),
                              style: const TextStyle(
                                  color: _feeBlue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700))),
                      const SizedBox(width: 9),
                      Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(account.name,
                                style: const TextStyle(
                                    color: _feeNavy,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(account.id,
                                style: const TextStyle(
                                    color: _feeMuted, fontSize: 9))
                          ])
                    ])),
                    DataCell(Text(account.grade,
                        style:
                            const TextStyle(color: _feeMuted, fontSize: 10))),
                    DataCell(Text(_formatRupees(account.total),
                        style: const TextStyle(color: _feeNavy, fontSize: 10))),
                    DataCell(Text(_formatRupees(account.paid),
                        style: const TextStyle(color: _feeNavy, fontSize: 10))),
                    DataCell(Text(_formatRupees(account.balance),
                        style: TextStyle(
                            color: account.balance == 0
                                ? _feeMuted
                                : const Color(0xFFB77B15),
                            fontSize: 10,
                            fontWeight: FontWeight.w700))),
                    DataCell(_FeeStatus(account.status)),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          tooltip: 'View demo receipt',
                          onPressed: () => onReceipt(account),
                          icon: const Icon(Icons.receipt_long_outlined,
                              color: _feeBlue, size: 18)),
                      if (account.balance > 0)
                        IconButton(
                            tooltip: 'Send demo reminder',
                            onPressed: () => onReminder(account),
                            icon: const Icon(Icons.notifications_none_rounded,
                                color: _feeMuted, size: 18))
                    ]))
                  ]))
              .toList()));
}

class _MobileFeeRow extends StatelessWidget {
  const _MobileFeeRow(
      {required this.account,
      required this.divider,
      required this.onReceipt,
      required this.onReminder});
  final _FeeAccount account;
  final bool divider;
  final VoidCallback onReceipt;
  final VoidCallback onReminder;
  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(15, 13, 12, 13),
            child: Row(children: [
              CircleAvatar(
                  backgroundColor: const Color(0xFFEAF0FF),
                  child: Text(
                      account.name
                          .split(' ')
                          .map((part) => part[0])
                          .take(2)
                          .join(),
                      style: const TextStyle(
                          color: _feeBlue,
                          fontSize: 10,
                          fontWeight: FontWeight.w700))),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(account.name,
                        style: const TextStyle(
                            color: _feeNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('${account.grade} · ${account.id}',
                        style: const TextStyle(color: _feeMuted, fontSize: 9)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      Text('Paid ${_formatRupees(account.paid)}',
                          style:
                              const TextStyle(color: _feeMuted, fontSize: 9)),
                      Text('Due ${_formatRupees(account.balance)}',
                          style: const TextStyle(
                              color: Color(0xFFB77B15),
                              fontSize: 9,
                              fontWeight: FontWeight.w700))
                    ])
                  ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                _FeeStatus(account.status),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'View demo receipt',
                      onPressed: onReceipt,
                      icon: const Icon(Icons.receipt_long_outlined,
                          color: _feeBlue, size: 18)),
                  if (account.balance > 0)
                    IconButton(
                        tooltip: 'Send demo reminder',
                        onPressed: onReminder,
                        icon: const Icon(Icons.notifications_none_rounded,
                            color: _feeMuted, size: 18))
                ])
              ])
            ])),
        if (divider)
          const Divider(
              height: 1, indent: 15, endIndent: 15, color: Color(0xFFEEF1F6))
      ]);
}

class _FeeStatus extends StatelessWidget {
  const _FeeStatus(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Paid' => const Color(0xFF15966A),
      'Partial' => const Color(0xFFB77B15),
      _ => const Color(0xFFE35F69)
    };
    final background = switch (status) {
      'Paid' => const Color(0xFFE9F8F1),
      'Partial' => const Color(0xFFFFF5E3),
      _ => const Color(0xFFFFECEE)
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
