import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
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
  String _searchQuery = '';
  String? _selectedOrderId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();

    final filteredOrders = store.orders.where((o) {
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
        if (!matchesId && !matchesTable && !matchesCashier && !matchesGuest) {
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

    final totalBilled = store.orders.fold(0.0, (sum, o) => sum + o.total);
    final upiCardTotal = store.orders
        .where((o) =>
            o.paymentMethod.contains('UPI') || o.paymentMethod.contains('Card'))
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
            spacing: 16,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bills & Receipts',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap any bill on the left to check it, collect payment, WhatsApp, or print.',
                    style: TextStyle(color: Color(0xFF374151), fontSize: 15),
                  ),
                ],
              ),
              SizedBox(
                width: 310,
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style:
                      const TextStyle(fontSize: 16, color: Color(0xFF111827)),
                  decoration: const InputDecoration(
                    hintText: 'Search Bill No, Table, or Guest...',
                    prefixIcon: Icon(Icons.search, size: 22),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _kpiCard(
                'Total Bills',
                '${store.orders.length}',
                Icons.receipt_long,
                const Color(0xFFB45309),
                const Color(0xFFFEF3C7),
              ),
              _kpiCard(
                'Total Sales',
                '₹${totalBilled.toStringAsFixed(0)}',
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
          const SizedBox(height: 16),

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
          const SizedBox(height: 16),

          Expanded(
            child: filteredOrders.isEmpty
                ? Center(
                    child: Text(
                      store.orders.isEmpty
                          ? 'No bills yet. Create an order in Bar Drinks or Food Menu.'
                          : 'No bills match your search or filter.',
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
      width: 225,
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
    final dateStr = DateFormat('dd MMM, hh:mm a').format(order.createdAt);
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
                      onPressed: () => store.deleteBill(order.id),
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
