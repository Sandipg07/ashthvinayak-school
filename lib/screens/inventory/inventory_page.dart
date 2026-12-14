import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _ItemRecord {
  const _ItemRecord({
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.reorderLevel,
    this.sku = '',
    this.id,
  });

  final String name;
  final String category;
  final String unit;
  final int quantity;
  final int reorderLevel;
  final String sku;
  final String? id;

  bool get lowStock => quantity <= reorderLevel;

  _ItemRecord copyWith({int? quantity}) => _ItemRecord(
        name: name,
        category: category,
        unit: unit,
        quantity: quantity ?? this.quantity,
        reorderLevel: reorderLevel,
        sku: sku,
        id: id,
      );
}

class _MovementRecord {
  const _MovementRecord({
    required this.itemName,
    required this.delta,
    required this.reason,
    required this.reference,
  });

  final String itemName;
  final int delta;
  final String reason;
  final String reference;
}

class _InventoryPageState extends State<InventoryPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String _filter = 'All items';

  final List<_ItemRecord> _items = [
    const _ItemRecord(
        name: 'A4 copier paper',
        sku: 'STA-001',
        category: 'Stationery',
        unit: 'ream',
        quantity: 42,
        reorderLevel: 20),
    const _ItemRecord(
        name: 'Whiteboard marker',
        sku: 'STA-014',
        category: 'Stationery',
        unit: 'box',
        quantity: 8,
        reorderLevel: 10),
    const _ItemRecord(
        name: 'Basketball',
        sku: 'SPT-022',
        category: 'Sports',
        unit: 'piece',
        quantity: 6,
        reorderLevel: 4),
    const _ItemRecord(
        name: 'First aid bandage',
        sku: 'MED-007',
        category: 'Medical',
        unit: 'pack',
        quantity: 3,
        reorderLevel: 8),
    const _ItemRecord(
        name: 'LED tube light',
        sku: 'MNT-031',
        category: 'Maintenance',
        unit: 'piece',
        quantity: 15,
        reorderLevel: 6),
    const _ItemRecord(
        name: 'Hand sanitiser',
        sku: 'MED-002',
        category: 'Medical',
        unit: 'bottle',
        quantity: 0,
        reorderLevel: 12),
  ];

  final List<_MovementRecord> _movements = [
    const _MovementRecord(
        itemName: 'A4 copier paper',
        delta: -5,
        reason: 'issued',
        reference: 'Admin office'),
    const _MovementRecord(
        itemName: 'Basketball',
        delta: 4,
        reason: 'received',
        reference: 'PO-2026-118'),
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
      final response = await _api.get('/inventory/items');
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll((response['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _ItemRecord(
                    name: row['name']?.toString() ?? 'Item',
                    sku: row['sku']?.toString() ?? '',
                    category: row['category']?.toString() ?? 'General',
                    unit: row['unit']?.toString() ?? 'unit',
                    quantity: (row['quantity'] as num?)?.toInt() ?? 0,
                    reorderLevel:
                        (row['reorder_level'] as num?)?.toInt() ?? 0,
                    id: row['item_id']?.toString(),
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

  Future<void> _addItem() async {
    final name = TextEditingController();
    final sku = TextEditingController();
    final category = TextEditingController(text: 'Stationery');
    final unit = TextEditingController(text: 'unit');
    final quantity = TextEditingController(text: '0');
    final reorder = TextEditingController(text: '5');
    final saved = await showKitForm(
      context: context,
      controllers: [name, sku, category, unit, quantity, reorder],
      title: 'Add an inventory item',
      subtitle: 'Low-stock alerts compare quantity with the reorder level.',
      fields: [
        KitField(
          label: 'Item name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter an item name.' : null,
        ),
        Row(children: [
          Expanded(
            child: KitField(label: 'SKU', controller: sku, hintText: 'STA-020'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(label: 'Category', controller: category),
          ),
        ]),
        Row(children: [
          Expanded(child: KitField(label: 'Unit', controller: unit)),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Opening quantity',
              controller: quantity,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Reorder level',
              controller: reorder,
              keyboardType: TextInputType.number,
            ),
          ),
        ]),
      ],
      onSubmit: () async {
        final qty = int.tryParse(quantity.text.trim()) ?? 0;
        final level = int.tryParse(reorder.text.trim()) ?? 0;
        final record = _ItemRecord(
          name: name.text.trim(),
          sku: sku.text.trim(),
          category:
              category.text.trim().isEmpty ? 'General' : category.text.trim(),
          unit: unit.text.trim().isEmpty ? 'unit' : unit.text.trim(),
          quantity: qty,
          reorderLevel: level,
        );
        if (_live) {
          final response = await _api.post('/inventory/items', body: {
            'name': record.name,
            'sku': record.sku.isEmpty ? null : record.sku,
            'category': record.category,
            'unit': record.unit,
            'quantity': qty,
            'reorderLevel': level,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _items.add(_ItemRecord(
                name: row?['name']?.toString() ?? record.name,
                sku: row?['sku']?.toString() ?? record.sku,
                category: row?['category']?.toString() ?? record.category,
                unit: row?['unit']?.toString() ?? record.unit,
                quantity: (row?['quantity'] as num?)?.toInt() ?? qty,
                reorderLevel:
                    (row?['reorder_level'] as num?)?.toInt() ?? level,
                id: row?['item_id']?.toString(),
              )));
        } else {
          setState(() => _items.add(record));
        }
      },
    );
    if (saved) _notify('Inventory item added.');
  }

  Future<void> _recordMovement(_ItemRecord item) async {
    var reason = 'received';
    final amount = TextEditingController(text: '10');
    final reference = TextEditingController();
    final saved = await showKitForm(
      context: context,
      title: 'Stock movement · ${item.name}',
      controllers: [amount, reference],
      subtitle: 'Received and return add stock; issued removes it.',
      fields: [
        KitSelect(
          label: 'Reason',
          value: reason,
          options: const ['received', 'issued', 'return', 'adjustment'],
          onChanged: (value) => reason = value ?? 'received',
        ),
        KitField(
          label: 'Quantity',
          controller: amount,
          keyboardType: TextInputType.number,
          hintText: 'Use a negative number for an adjustment',
        ),
        KitField(
          label: 'Reference',
          controller: reference,
          hintText: 'PO number, room or note',
        ),
      ],
      onSubmit: () async {
        final entered = int.tryParse(amount.text.trim()) ?? 0;
        if (entered == 0) throw 'Enter a quantity other than zero.';
        final delta = reason == 'issued'
            ? -entered.abs()
            : reason == 'adjustment'
                ? entered
                : entered.abs();
        if (!_live && item.quantity + delta < 0) {
          throw 'Stock cannot become negative.';
        }
        if (_live) {
          if (item.id == null) throw 'This item has no API id.';
          await _api.post('/inventory/items/${item.id}/stock-transactions',
              body: {
                'quantityDelta': delta,
                'reason': reason,
                'reference':
                    reference.text.trim().isEmpty ? null : reference.text.trim(),
              });
        }
        setState(() {
          final index = _items.indexOf(item);
          if (index >= 0) {
            _items[index] = item.copyWith(quantity: item.quantity + delta);
          }
          _movements.insert(
            0,
            _MovementRecord(
              itemName: item.name,
              delta: delta,
              reason: reason,
              reference: reference.text.trim(),
            ),
          );
        });
      },
    );
    if (saved) _notify('Stock movement recorded.');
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
    final filtered = _items.where((item) {
      final matchesQuery = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All items' ||
          (_filter == 'Low stock' && item.lowStock);
      return matchesQuery && matchesFilter;
    }).toList();
    final lowStock = _items.where((item) => item.lowStock).length;
    final units = _items.fold<int>(0, (sum, item) => sum + item.quantity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Inventory',
          subtitle: 'Stock levels, reorder alerts and movements',
          actions: [
            FilledButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add item'),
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
              label: 'Item types',
              value: '${_items.length}',
              icon: Icons.inventory_2_outlined,
              color: kKitBlue,
              caption: 'in the store'),
          KitStat(
              label: 'Units in stock',
              value: '$units',
              icon: Icons.stacked_line_chart,
              color: kKitGreen,
              caption: 'across all categories'),
          KitStat(
              label: 'Low stock',
              value: '$lowStock',
              icon: Icons.warning_amber_outlined,
              color: kKitAmber,
              caption: 'at or below reorder level'),
          KitStat(
              label: 'Movements',
              value: '${_movements.length}',
              icon: Icons.swap_vert,
              color: kKitPurple,
              caption: 'recorded in this session'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Stock register',
          subtitle: 'Quantity compared with the reorder level',
          trailing: KitSearchField(
            controller: _search,
            hintText: 'Search items',
            onChanged: (_) => setState(() {}),
            width: 200,
          ),
          child: Column(
            children: [
              KitSegmented(
                options: const ['All items', 'Low stock'],
                selected: _filter,
                onSelected: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KitEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No items match',
                  message: 'Try another search or add a new stock item.',
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  KitRecordRow(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: (filtered[i].lowStock ? kKitAmber : kKitBlue)
                            .withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: filtered[i].lowStock ? kKitAmber : kKitBlue,
                      ),
                    ),
                    title: filtered[i].name,
                    subtitle:
                        '${filtered[i].sku.isEmpty ? 'No SKU' : filtered[i].sku} · ${filtered[i].category}',
                    meta: [
                      KitBadge(
                        label:
                            '${filtered[i].quantity} ${filtered[i].unit}${filtered[i].quantity == 1 ? '' : 's'}',
                        color: filtered[i].lowStock ? kKitRed : kKitGreen,
                      ),
                      if (filtered[i].lowStock)
                        const KitBadge(
                            label: 'Reorder', color: kKitAmber),
                      KitBadge(
                          label: 'Min ${filtered[i].reorderLevel}',
                          color: context.kitSubtle),
                    ],
                    trailing: TextButton(
                      onPressed: () => _recordMovement(filtered[i]),
                      child: const Text('Movement',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Recent movements',
          subtitle: 'Stock ledger entries from this session',
          child: _movements.isEmpty
              ? const KitEmptyState(
                  icon: Icons.swap_vert,
                  title: 'No movements yet',
                  message: 'Received or issued stock will appear here.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _movements.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: (_movements[i].delta >= 0
                                    ? kKitGreen
                                    : kKitRed)
                                .withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _movements[i].delta >= 0
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            size: 16,
                            color: _movements[i].delta >= 0
                                ? kKitGreen
                                : kKitRed,
                          ),
                        ),
                        title: _movements[i].itemName,
                        subtitle:
                            '${kitTitleCase(_movements[i].reason)}${_movements[i].reference.isEmpty ? '' : ' · ${_movements[i].reference}'}',
                        trailing: Text(
                          '${_movements[i].delta > 0 ? '+' : ''}${_movements[i].delta}',
                          style: TextStyle(
                            color: _movements[i].delta >= 0
                                ? kKitGreen
                                : kKitRed,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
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
              'Demo preview · Stock levels are sample data and movements stay in this session.',
          liveMessage:
              'Live workspace · Items and stock movements are saved through the school API; negative stock is rejected.',
        ),
      ],
    );
  }
}
