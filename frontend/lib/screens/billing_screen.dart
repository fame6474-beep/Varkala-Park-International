import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/download_helper.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';
import '../widgets/receipt_dialog.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  String _sectionFilter = 'All'; // 'All' | 'bar' | 'restaurant'
  String _paymentFilter =
      'All'; // 'All' | 'Open Tabs' | 'UPI' | 'Cash' | 'Card' | 'Split'
  String _dateRangeFilter = 'All History'; // 'All History' | 'Today' | '7 Days' | 'Month' | 'Custom'
  DateTime? _customDate;
  String _searchQuery = '';
  String? _selectedOrderId;
  bool _refreshing = false;

  bool _matchesDate(DateTime dt) {
    final now = DateTime.now();
    if (_dateRangeFilter == 'Today') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }
    if (_dateRangeFilter == '7 Days') {
      final start = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));
      return !dt.isBefore(start);
    }
    if (_dateRangeFilter == 'Month') {
      return dt.year == now.year && dt.month == now.month;
    }
    if (_dateRangeFilter == 'Custom' && _customDate != null) {
      return dt.year == _customDate!.year &&
          dt.month == _customDate!.month &&
          dt.day == _customDate!.day;
    }
    return true;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _customDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() {
        _customDate = picked;
        _dateRangeFilter = 'Custom';
      });
    }
  }

  void _exportHistoryCsv(List<BillOrder> orders) {
    final buf = StringBuffer();
    buf.writeln(
        'Bill No,Date & Time,Section,Table/Room,Status,Payment Mode,Guest,Phone,Staff,Items Summary,Subtotal,Discount,CGST,SGST,Service Charge,Grand Total');
    String esc(String s) => '"${s.replaceAll('"', '""')}"';

    for (final o in orders) {
      final itemSummary = o.items
          .map((i) => '${i['quantity'] ?? 1}x ${i['name'] ?? ''}')
          .join('; ');
      buf.writeln([
        esc(o.id),
        esc(DateFormat('yyyy-MM-dd HH:mm').format(o.createdAt)),
        esc(o.section == 'bar' ? 'Bar' : 'Restaurant'),
        esc(o.tableNumber),
        esc(o.isOpen ? 'Open Table' : 'Paid'),
        esc(o.paymentMethod),
        esc(o.guestName),
        esc(o.guestPhone),
        esc(o.cashierName),
        esc(itemSummary),
        o.subtotal.toStringAsFixed(2),
        o.discount.toStringAsFixed(2),
        o.cgst.toStringAsFixed(2),
        o.sgst.toStringAsFixed(2),
        o.serviceCharge.toStringAsFixed(2),
        o.total.toStringAsFixed(2),
      ].join(','));
    }

    final bytes = Uint8List.fromList(utf8.encode(buf.toString()));
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    downloadBytes(bytes, 'Varkala_Park_Bills_History_$stamp.csv',
        mimeType: 'text/csv');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Exported ${orders.length} bill(s) to CSV!'),
        backgroundColor: Colors.green[700],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();

    final filteredOrders = store.orders.where((o) {
      if (!_matchesDate(o.createdAt)) return false;
      if (_sectionFilter != 'All' && o.section != _sectionFilter) return false;
      if (_paymentFilter != 'All') {
        if (_paymentFilter == 'Open Tabs') {
          if (!o.isOpen) return false;
        } else if (_paymentFilter == 'Split') {
          if (!o.paymentMethod.contains('Split')) return false;
        } else if (o.paymentMethod != _paymentFilter) {
          return false;
        }
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesId = o.id.toLowerCase().contains(q);
        final matchesTable = o.tableNumber.toLowerCase().contains(q);
        final matchesCashier = o.cashierName.toLowerCase().contains(q);
        final matchesGuest = o.guestName.toLowerCase().contains(q);
        final matchesPhone = o.guestPhone.toLowerCase().contains(q);
        final matchesItem = o.items.any(
          (i) => (i['name']?.toString().toLowerCase() ?? '').contains(q),
        );
        if (!matchesId &&
            !matchesTable &&
            !matchesCashier &&
            !matchesGuest &&
            !matchesPhone &&
            !matchesItem) {
          return false;
        }
      }
      return true;
    }).toList();

    BillOrder? selectedOrder;
    if (filteredOrders.isNotEmpty) {
      selectedOrder = filteredOrders.firstWhere(
        (o) => o.id == _selectedOrderId,
        orElse: () => filteredOrders.first,
      );
    }

    final totalPaidSales = filteredOrders
        .where((o) => !o.isOpen)
        .fold(0.0, (sum, o) => sum + o.total);
    final upiCardTotal = filteredOrders
        .where((o) =>
            !o.isOpen &&
            (o.paymentMethod.contains('UPI') ||
                o.paymentMethod.contains('Card')))
        .fold(0.0, (sum, o) => sum + o.total);
    final openTotal = store.openOrders.fold(0.0, (sum, o) => sum + o.total);

    final isWide = MediaQuery.of(context).size.width >= 960;

    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bills & Receipt History',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Every past bill and receipt is permanently saved. Search by Bill No, Table, Guest, or Item.',
                    style: TextStyle(color: Color(0xFF374151), fontSize: 15),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 290,
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: const TextStyle(
                          fontSize: 16, color: Color(0xFF111827)),
                      decoration: const InputDecoration(
                        hintText: 'Search Bill, Table, Item, Guest...',
                        prefixIcon: Icon(Icons.search, size: 22),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _refreshing
                        ? null
                        : () async {
                            setState(() => _refreshing = true);
                            await store.refreshBillHistory();
                            if (mounted) setState(() => _refreshing = false);
                          },
                    icon: const Icon(Icons.refresh, size: 20),
                    label: Text(_refreshing ? 'Loading...' : 'Refresh'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      foregroundColor: const Color(0xFF111827),
                    ),
                    onPressed: filteredOrders.isEmpty
                        ? null
                        : () => _exportHistoryCsv(filteredOrders),
                    icon: const Icon(Icons.table_view, size: 20),
                    label: const Text('Export CSV'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _kpiCard(
                'Bills Shown',
                '${filteredOrders.length} of ${store.orders.length}',
                Icons.receipt_long,
                const Color(0xFFB45309),
                const Color(0xFFFEF3C7),
              ),
              _kpiCard(
                'Paid Sales',
                '₹${totalPaidSales.toStringAsFixed(0)}',
                Icons.payments_outlined,
                const Color(0xFF15803D),
                const Color(0xFFDCFCE7),
              ),
              _kpiCard(
                'UPI / Card',
                '₹${upiCardTotal.toStringAsFixed(0)}',
                Icons.qr_code_2,
                const Color(0xFFC62828),
                const Color(0xFFFEE2E2),
              ),
              _kpiCard(
                'Unpaid Tables (${store.openOrders.length})',
                '₹${openTotal.toStringAsFixed(0)}',
                Icons.table_restaurant,
                const Color(0xFFC2410C),
                const Color(0xFFFFEDD5),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Date Range Filter Strip
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Period:',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              ...['All History', 'Today', '7 Days', 'Month'].map((range) {
                final sel = _dateRangeFilter == range;
                return ChoiceChip(
                  label: Text(range),
                  selected: sel,
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFFC62828),
                  side: BorderSide(
                    color: sel
                        ? const Color(0xFFC62828)
                        : const Color(0xFF94A3B8),
                    width: 1.5,
                  ),
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : const Color(0xFF111827),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  onSelected: (_) => setState(() => _dateRangeFilter = range),
                );
              }),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  backgroundColor: _dateRangeFilter == 'Custom'
                      ? const Color(0xFFFEF3C7)
                      : Colors.white,
                  side: BorderSide(
                    color: _dateRangeFilter == 'Custom'
                        ? const Color(0xFFB45309)
                        : const Color(0xFF94A3B8),
                    width: 1.5,
                  ),
                ),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 17),
                label: Text(
                  _dateRangeFilter == 'Custom' && _customDate != null
                      ? DateFormat('dd MMM yyyy').format(_customDate!)
                      : 'Pick Date',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'All', label: Text('All Bills')),
                  ButtonSegment(
                    value: 'bar',
                    icon: Icon(Icons.local_bar, size: 18),
                    label: Text('Bar'),
                  ),
                  ButtonSegment(
                    value: 'restaurant',
                    icon: Icon(Icons.restaurant, size: 18),
                    label: Text('Restaurant'),
                  ),
                ],
                selected: {_sectionFilter},
                onSelectionChanged: (s) =>
                    setState(() => _sectionFilter = s.first),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['All', 'Open Tabs', 'UPI', 'Cash', 'Card', 'Split']
                    .map((mode) {
                  final selected = _paymentFilter == mode;
                  return ChoiceChip(
                    label: Text(
                      mode == 'Open Tabs' ? 'Unpaid Tables' : mode,
                    ),
                    selected: selected,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xFFFFC107),
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFFB45309)
                          : const Color(0xFF94A3B8),
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    labelStyle: TextStyle(
                      color: const Color(0xFF111827),
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 14,
                    ),
                    onSelected: (_) => setState(() => _paymentFilter = mode),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Expanded(
            child: filteredOrders.isEmpty
                ? Center(
                    child: Text(
                      store.orders.isEmpty
                          ? 'No bills yet. Create an order in Bar Drinks or Food Menu.'
                          : 'No bills match your selected date, search, or filter.',
                      style: const TextStyle(
                        color: Color(0xFF374151),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: ListView.separated(
                              itemCount: filteredOrders.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final order = filteredOrders[index];
                                return _BillCard(
                                  order: order,
                                  isSelected: selectedOrder?.id == order.id,
                                  onSelect: () => setState(
                                      () => _selectedOrderId = order.id),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 20),
                          if (selectedOrder != null)
                            Expanded(
                              flex: 4,
                              child: _ReceiptInspectorPane(
                                order: selectedOrder,
                              ),
                            ),
                        ],
                      )
                    : ListView.separated(
                        itemCount: filteredOrders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final order = filteredOrders[index];
                          return _BillCard(
                            order: order,
                            isSelected: false,
                            onSelect: () =>
                                ReceiptPreviewDialog.show(context, order),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(
      String title, String value, IconData icon, Color accent, Color bg) {
    return Container(
      width: 230,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  final BillOrder order;
  final bool isSelected;
  final VoidCallback onSelect;

  const _BillCard({
    required this.order,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isBar = order.section == 'bar';
    final accent =
        isBar ? const Color(0xFFB45309) : const Color(0xFFC62828);
    final badgeBg =
        isBar ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2);
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt);
    final itemCount = order.items.fold<int>(
        0, (sum, i) => sum + ((i['quantity'] as num?)?.toInt() ?? 1));

    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFFBEB) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? const Color(0xFFC62828) : const Color(0xFFCBD5E1),
            width: isSelected ? 2.2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isBar ? Icons.local_bar : Icons.restaurant,
                color: accent,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        order.id,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: accent),
                        ),
                        child: Text(
                          order.tableNumber,
                          style: TextStyle(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: order.isOpen
                              ? const Color(0xFFFFEDD5)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: order.isOpen
                                ? const Color(0xFFC2410C)
                                : const Color(0xFF15803D),
                          ),
                        ),
                        child: Text(
                          order.isOpen ? 'UNPAID TABLE' : order.paymentMethod,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: order.isOpen
                                ? const Color(0xFFC2410C)
                                : const Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$itemCount item(s)${order.guestName.isNotEmpty ? ' • ${order.guestName}' : ''} • Staff: ${order.cashierName} • $dateStr',
                    style: const TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${order.total.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                Text(
                  'GST ₹${(order.cgst + order.sgst).toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptInspectorPane extends StatelessWidget {
  final BillOrder order;

  const _ReceiptInspectorPane({required this.order});

  void _confirmDelete(BuildContext context, POSStore store) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Bill ${order.id}?'),
        content: Text(
          'Are you sure you want to permanently remove bill ${order.id} (₹${order.total.toStringAsFixed(2)}) from history?',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Bill'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              store.deleteBill(order.id);
            },
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
  }

  void _openSettleDialog(BuildContext context, POSStore store) {
    String mode = 'UPI';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Collect Payment • ${order.tableNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total to Pay: ₹${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFC62828),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Choose how customer paid:',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'UPI', label: Text('UPI')),
                  ButtonSegment(value: 'Cash', label: Text('Cash')),
                  ButtonSegment(value: 'Card', label: Text('Card')),
                ],
                selected: {mode},
                onSelectionChanged: (s) => setState(() => mode = s.first),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final settled = await store.settleOpenOrder(
                  order.id,
                  paymentMethod: mode,
                );
                if (context.mounted && settled != null) {
                  ReceiptPreviewDialog.show(context, settled);
                }
              },
              child: const Text('Paid & Print Receipt'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    final canDelete = store.currentUser?.role.canViewAnalytics ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bill ${order.id}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              Row(
                children: [
                  if (order.isOpen)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => _openSettleDialog(context, store),
                      icon: const Icon(Icons.check_circle_outline, size: 20),
                      label: const Text('Collect Payment'),
                    ),
                  if (canDelete)
                    IconButton(
                      tooltip: 'Delete Bill',
                      icon: const Icon(Icons.delete_outline,
                          color: Color(0xFFC62828), size: 24),
                      onPressed: () => _confirmDelete(context, store),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: SingleChildScrollView(
                child: ThermalReceiptPaper(
                  order: order,
                  profile: store.storeProfile,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => PdfExportService.sendReceiptWhatsApp(
                  order,
                  profile: store.storeProfile,
                ),
                icon: const Icon(Icons.chat, size: 18),
                label: const Text('WhatsApp'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => PdfExportService.printReceipt(
                  order,
                  profile: store.storeProfile,
                ),
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Print'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC107),
                    foregroundColor: const Color(0xFF111827),
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () async {
                    await PdfExportService.downloadReceiptPdf(
                      order,
                      profile: store.storeProfile,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Saved PDF Receipt ${order.id}'),
                          backgroundColor: Colors.green[700],
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text(
                    'Save PDF',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
