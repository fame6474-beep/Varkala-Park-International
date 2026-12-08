import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';

class ReceiptPreviewDialog extends StatefulWidget {
  final BillOrder order;

  const ReceiptPreviewDialog({super.key, required this.order});

  static Future<void> show(BuildContext context, BillOrder order) {
    return showDialog(
      context: context,
      builder: (_) => ReceiptPreviewDialog(order: order),
    );
  }

  @override
  State<ReceiptPreviewDialog> createState() => _ReceiptPreviewDialogState();
}

class _ReceiptPreviewDialogState extends State<ReceiptPreviewDialog> {
  bool _editItemsMode = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    final profile = store.storeProfile;
    final matching = store.orders.where((o) => o.id == widget.order.id);
    final liveOrder = matching.isNotEmpty ? matching.first : widget.order;
    final canEditOpen =
        liveOrder.isOpen && (store.currentUser?.role.canCancelOrders ?? false);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      children: [
                        const Icon(Icons.receipt_long,
                            color: Color(0xFFC62828), size: 24),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Receipt • ${liveOrder.id}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canEditOpen)
                        TextButton.icon(
                          onPressed: () =>
                              setState(() => _editItemsMode = !_editItemsMode),
                          icon: Icon(
                            _editItemsMode ? Icons.receipt : Icons.edit_note,
                            size: 18,
                            color: const Color(0xFFC62828),
                          ),
                          label: Text(
                            _editItemsMode ? 'View Slip' : 'Edit Items',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFC62828),
                            ),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Color(0xFF111827), size: 24),
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: SingleChildScrollView(
                    child: _editItemsMode && canEditOpen
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Padding(
                                padding: EdgeInsets.all(6),
                                child: Text(
                                  'Remove item from running table bill (restores stock):',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              ...List.generate(liveOrder.items.length, (idx) {
                                final item = liveOrder.items[idx];
                                final name = item['name']?.toString() ?? 'Item';
                                final qty =
                                    (item['quantity'] as num?)?.toInt() ?? 1;
                                final price =
                                    (item['price'] as num?)?.toDouble() ?? 0.0;
                                return Card(
                                  color: Colors.white,
                                  child: ListTile(
                                    dense: true,
                                    title: Text(
                                      '${qty}x $name',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '₹${(price * qty).toStringAsFixed(2)}',
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Remove item & restore stock',
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                        color: Color(0xFFC62828),
                                      ),
                                      onPressed: () async {
                                        final wasLast =
                                            liveOrder.items.length == 1;
                                        await store.removeOpenBillItem(
                                            liveOrder.id, idx);
                                        if (wasLast && context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      },
                                    ),
                                  ),
                                );
                              }),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  'Updated Total: ₹${liveOrder.total.toStringAsFixed(2)}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFC62828),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ThermalReceiptPaper(order: liveOrder, profile: profile),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Action Buttons: WhatsApp + Print + Save PDF
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 14),
                    ),
                    onPressed: () => PdfExportService.sendReceiptWhatsApp(
                      liveOrder,
                      profile: profile,
                    ),
                    icon: const Icon(Icons.chat, size: 19),
                    label: const Text('WhatsApp',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC62828),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 14),
                    ),
                    onPressed: () => PdfExportService.printReceipt(
                      liveOrder,
                      profile: profile,
                    ),
                    icon: const Icon(Icons.print, size: 19),
                    label: const Text('Print',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC107),
                        foregroundColor: const Color(0xFF111827),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        await PdfExportService.downloadReceiptPdf(
                          liveOrder,
                          profile: profile,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Saved PDF Receipt for ${liveOrder.id}!'),
                              backgroundColor: Colors.green[700],
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.download, size: 19),
                      label: const Text('Save PDF',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ThermalReceiptPaper extends StatelessWidget {
  final BillOrder order;
  final StoreProfile profile;

  const ThermalReceiptPaper({
    super.key,
    required this.order,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd-MM-yyyy hh:mm a').format(order.createdAt);
    final sectionLabel =
        order.section == 'bar' ? 'BAR & LOUNGE' : 'RESTAURANT & KITCHEN';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Colors.black87,
          fontFamily: 'monospace',
          fontSize: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              profile.hotelName.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${profile.address}\nFL3 Lic: ${profile.licenseNo}\nGSTIN: ${profile.gstin} • ${profile.phone}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
            const _DashedDivider(),
            Text(
              order.isOpen
                  ? 'PROVISIONAL RUNNING TABLE BILL'
                  : 'TAX INVOICE / CUSTOMER RECEIPT',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const _DashedDivider(),
            _metaRow('Bill No:', order.id, boldValue: true),
            _metaRow('Section:', sectionLabel),
            _metaRow('Table/Room:', order.tableNumber, boldValue: true),
            _metaRow('Date:', dateStr),
            _metaRow('Cashier:', order.cashierName),
            if (order.guestName.isNotEmpty)
              _metaRow(
                'Guest:',
                '${order.guestName}${order.guestPhone.isNotEmpty ? ' (${order.guestPhone})' : ''}',
              ),
            const _DashedDivider(),
            const Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text('Item',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 32,
                  child: Text('Qty',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 48,
                  child: Text('Rate',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 62,
                  child: Text('Amt',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(color: Colors.black38, height: 8),
            ...order.items.map((item) {
              final name = item['name']?.toString() ?? 'Item';
              final note = item['note']?.toString() ?? '';
              final qty = (item['quantity'] as num?)?.toInt() ?? 1;
              final price = (item['price'] as num?)?.toDouble() ?? 0.0;
              final amt = price * qty;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: Text(name)),
                        SizedBox(
                          width: 32,
                          child: Text('$qty', textAlign: TextAlign.center),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(price.toStringAsFixed(0),
                              textAlign: TextAlign.right),
                        ),
                        SizedBox(
                          width: 62,
                          child: Text(amt.toStringAsFixed(2),
                              textAlign: TextAlign.right),
                        ),
                      ],
                    ),
                    if (note.isNotEmpty)
                      Text('  Note: $note',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.black54)),
                  ],
                ),
              );
            }),
            const _DashedDivider(),
            _amountRow('Subtotal', order.subtotal),
            if (order.alcoholSubtotal > 0)
              _amountRow('Liquor (GST Exempt / Bar)', order.alcoholSubtotal),
            if (order.discount > 0)
              _amountRow(
                'Discount${order.couponCode.isNotEmpty ? ' (${order.couponCode})' : ''}',
                -order.discount,
              ),
            _amountRow('Food & Mixers CGST (2.5%)', order.cgst),
            _amountRow('Food & Mixers SGST (2.5%)', order.sgst),
            if (order.serviceCharge > 0)
              _amountRow('Service Charge (5%)', order.serviceCharge),
            const Divider(color: Colors.black54, height: 10),
            _amountRow('GRAND TOTAL', order.total, isGrand: true),
            const _DashedDivider(),
            _metaRow('Payment:', order.paymentMethod, boldValue: true),
            if (order.splitSummary.isNotEmpty &&
                order.splitSummary != 'Full Bill')
              _metaRow('Split:', order.splitSummary),
            const SizedBox(height: 12),
            Text(
              'Thank you! Visit Again.\n${profile.tagline}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(String label, String value, {bool boldValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: boldValue ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, double amount, {bool isGrand = false}) {
    final sign = amount < 0 ? '-' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isGrand ? 15 : 12,
              fontWeight: isGrand ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '$sign₹${amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isGrand ? 15 : 12,
              fontWeight: isGrand ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dashCount = (constraints.maxWidth / 7).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              dashCount,
              (_) => const SizedBox(
                width: 4,
                height: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.black38),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
