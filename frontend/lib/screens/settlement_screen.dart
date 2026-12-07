import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';

class SettlementScreen extends StatelessWidget {
  const SettlementScreen({super.key});

  void _openAddExpenseDialog(BuildContext context, POSStore store) {
    final voucherCtrl = TextEditingController(
        text: 'V No ${1336 + store.expenses.length}');
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Cash Expense Voucher'),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: voucherCtrl,
                decoration: const InputDecoration(labelText: 'Voucher No'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amtCtrl.text) ?? 0;
              if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
              store.addExpense(
                DailyExpenseItem(
                  title: titleCtrl.text.trim(),
                  voucherNo: voucherCtrl.text.trim(),
                  amount: amt,
                ),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Add Voucher'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    final s = store.dailySettlement;
    const barDarkGold = Color(0xFFB45309);
    const barGold = Color(0xFFFFC107);
    const restRed = Color(0xFFC62828);
    const darkGreen = Color(0xFF15803D);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Cash & Day-End Accounts',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  Text(
                    '${store.storeProfile.hotelName} • ${DateFormat('dd MMMM yyyy').format(s.date)}',
                    style: const TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 50),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Download / Print PDF Sheet',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                onPressed: () async {
                  try {
                    await PdfExportService.printOrDownloadPdf(s);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Day-End Settlement PDF downloaded successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error generating PDF: $e')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Overview Cards
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatTile(
                title: 'Opening Cash Balance',
                value: '₹${s.openingBalance.toStringAsFixed(2)}',
                color: const Color(0xFF334155),
                icon: Icons.account_balance_wallet,
              ),
              _StatTile(
                title: 'Bar Liquor Sales',
                value: '₹${s.imflSales.toStringAsFixed(2)}',
                color: barDarkGold,
                icon: Icons.local_bar,
              ),
              _StatTile(
                title: 'Restaurant Food Sales',
                value: '₹${s.foodSales.toStringAsFixed(2)}',
                color: restRed,
                icon: Icons.restaurant,
              ),
              _StatTile(
                title: 'Soda & Soft Drinks',
                value: '₹${s.sodaSoftDrinksSales.toStringAsFixed(2)}',
                color: const Color(0xFFB45309),
                icon: Icons.local_drink,
              ),
              _StatTile(
                title: 'Nuts & Bar Snacks',
                value: '₹${s.nutsSales.toStringAsFixed(2)}',
                color: const Color(0xFFC2410C),
                icon: Icons.fastfood,
              ),
              _StatTile(
                title: 'Advance Room Rent',
                value: '₹${s.advanceRoomRent.toStringAsFixed(2)}',
                color: restRed,
                icon: Icons.hotel,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Main Comparison Grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Panel: Collections & Deductions
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.payments, color: darkGreen, size: 24),
                          SizedBox(width: 8),
                          Text(
                            'Daily Sales & Digital Payments',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _ledgerRow('Bar Liquor Sales (IMFL)', s.imflSales,
                          isCredit: true),
                      _ledgerRow('Food Sales (Kitchen)', s.foodSales,
                          isCredit: true),
                      _ledgerRow('Soda & Soft Drinks', s.sodaSoftDrinksSales,
                          isCredit: true),
                      _ledgerRow('Nuts & Bar Snacks', s.nutsSales,
                          isCredit: true),
                      _ledgerRow('Advance Room Rent', s.advanceRoomRent,
                          isCredit: true),
                      const Divider(height: 20),
                      _ledgerRow('Total Sales Revenue', s.totalRevenue,
                          isBold: true),
                      const SizedBox(height: 16),
                      const Text(
                        'Subtract Digital / Non-Cash Payments:',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: barDarkGold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ledgerRow('GPay / UPI Received', -s.gpayReceived),
                      _ledgerRow('Card Payment Received', -s.cardReceived),
                      _ledgerRow('PinLab POS Machine', -s.pinLabReceived),
                      _ledgerRow(
                          'Complimentary / Staff (NC)', -s.complimentaryNC),
                      const Divider(height: 20),
                      _ledgerRow(
                        'Cash Received in Drawer',
                        s.netCashCollected,
                        isBold: true,
                        highlightColor: darkGreen,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 20),

              // Right Panel: Operational Expenses Ledger
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt, color: restRed, size: 24),
                              SizedBox(width: 8),
                              Text(
                                'Daily Cash Expenses',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFEE2E2),
                                  foregroundColor: restRed,
                                  minimumSize: const Size(0, 42),
                                ),
                                onPressed: () =>
                                    _openAddExpenseDialog(context, store),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add Expense'),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Total: ₹${s.totalExpenses.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: restRed,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: s.expenses.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final e = s.expenses[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFCBD5E1)),
                                  ),
                                  child: Text(
                                    e.voucherNo,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF374151),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    e.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                Text(
                                  '₹${e.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 20, color: restRed),
                                  onPressed: () => store.deleteExpense(index),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(height: 28),
                      // Final Reconciliation
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: barDarkGold, width: 1.8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Final Cash in Register',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                Text(
                                  'Opening Cash + Cash Received - Expenses',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF374151),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '₹${s.closingBalance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ledgerRow(String label, double amount,
      {bool isCredit = false, bool isBold = false, Color? highlightColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 16 : 15,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: const Color(0xFF111827),
            ),
          ),
          Text(
            '${amount >= 0 ? '₹' : '-₹'}${amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isBold ? 18 : 15,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: highlightColor ??
                  (isCredit
                      ? const Color(0xFF15803D)
                      : (amount < 0
                          ? const Color(0xFFC62828)
                          : const Color(0xFF111827))),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const _StatTile({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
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
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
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
