import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';

class KOTScreen extends StatefulWidget {
  const KOTScreen({super.key});

  @override
  State<KOTScreen> createState() => _KOTScreenState();
}

class _KOTScreenState extends State<KOTScreen> {
  String _viewFilter = 'active'; // 'active' | 'completed' | 'all'

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();

    bool matches(KOTTicket k) {
      if (_viewFilter == 'active') {
        return k.status != KOTStatus.served && k.status != KOTStatus.cancelled;
      }
      if (_viewFilter == 'completed') return k.status == KOTStatus.served;
      return true;
    }

    final barKots = store.kots
        .where((k) => k.destination == 'BAR' && matches(k))
        .toList();
    final kitchenKots = store.kots
        .where((k) => k.destination == 'KITCHEN' && matches(k))
        .toList();

    return Padding(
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
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bar & Kitchen Orders',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Drinks go to the Bar Counter list and Food goes to the Kitchen list automatically.',
                    style: TextStyle(color: Color(0xFF374151), fontSize: 15),
                  ),
                ],
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'active',
                    label: Text('Waiting / Cooking'),
                  ),
                  ButtonSegment(value: 'completed', label: Text('Served')),
                  ButtonSegment(value: 'all', label: Text('All Orders')),
                ],
                selected: {_viewFilter},
                onSelectionChanged: (s) =>
                    setState(() => _viewFilter = s.first),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: MediaQuery.of(context).size.width >= 760
                ? Row(
                    children: [
                      Expanded(
                        child: _KOTLane(
                          title: 'BAR COUNTER ORDERS',
                          icon: Icons.local_bar,
                          accentColor: const Color(0xFFB45309),
                          headerBg: const Color(0xFFFEF3C7),
                          tickets: barKots,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _KOTLane(
                          title: 'KITCHEN FOOD ORDERS',
                          icon: Icons.restaurant,
                          accentColor: const Color(0xFFC62828),
                          headerBg: const Color(0xFFFEE2E2),
                          tickets: kitchenKots,
                        ),
                      ),
                    ],
                  )
                : ListView(
                    children: [
                      SizedBox(
                        height: 420,
                        child: _KOTLane(
                          title: 'BAR COUNTER ORDERS',
                          icon: Icons.local_bar,
                          accentColor: const Color(0xFFB45309),
                          headerBg: const Color(0xFFFEF3C7),
                          tickets: barKots,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 420,
                        child: _KOTLane(
                          title: 'KITCHEN FOOD ORDERS',
                          icon: Icons.restaurant,
                          accentColor: const Color(0xFFC62828),
                          headerBg: const Color(0xFFFEE2E2),
                          tickets: kitchenKots,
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

class _KOTLane extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final Color headerBg;
  final List<KOTTicket> tickets;

  const _KOTLane({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.headerBg,
    required this.tickets,
  });

  Color _statusColor(KOTStatus status) {
    switch (status) {
      case KOTStatus.pending:
        return const Color(0xFFC2410C);
      case KOTStatus.preparing:
        return const Color(0xFFB45309);
      case KOTStatus.ready:
        return const Color(0xFF15803D);
      case KOTStatus.served:
        return const Color(0xFF4B5563);
      case KOTStatus.cancelled:
        return const Color(0xFFC62828);
    }
  }

  Color _statusBg(KOTStatus status) {
    switch (status) {
      case KOTStatus.pending:
        return const Color(0xFFFFEDD5);
      case KOTStatus.preparing:
        return const Color(0xFFFEF3C7);
      case KOTStatus.ready:
        return const Color(0xFFDCFCE7);
      case KOTStatus.served:
        return const Color(0xFFF3F4F6);
      case KOTStatus.cancelled:
        return const Color(0xFFFEE2E2);
    }
  }

  void _confirmCancelKOT(
      BuildContext context, POSStore store, KOTTicket kot) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel Order ${kot.id}?'),
        content: Text(
          'This marks ${kot.id} as a CANCELLED slip, restores stock, and removes these items from any unpaid bill on ${kot.tableNumber}.',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Order'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              store.cancelKOTOrder(kot.id);
            },
            child: const Text('Yes, Cancel & Restore Stock'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<POSStore>();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentColor, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(icon, color: accentColor, size: 24),
                const SizedBox(width: 10),
                Text(
                  '$title (${tickets.length})',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: tickets.isEmpty
                ? const Center(
                    child: Text(
                      'No orders waiting here right now.',
                      style: TextStyle(color: Color(0xFF4B5563), fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: tickets.length,
                    itemBuilder: (context, index) {
                      final kot = tickets[index];
                      final color = _statusColor(kot.status);
                      final bg = _statusBg(kot.status);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: color, width: 1.8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${kot.tableNumber} • ${kot.id}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: bg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: color),
                                      ),
                                      child: Text(
                                        kot.status.label,
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton(
                                      tooltip: 'Print Order Slip',
                                      icon: const Icon(Icons.print,
                                          size: 22, color: Color(0xFF111827)),
                                      onPressed: () =>
                                          PdfExportService.printKOT(
                                        kot,
                                        profile: store.storeProfile,
                                      ),
                                    ),
                                    if (store.currentUser?.role.canCancelOrders ??
                                            false)
                                      if (kot.status != KOTStatus.cancelled)
                                        IconButton(
                                          tooltip: 'Cancel Order & Restore Stock',
                                          icon: const Icon(Icons.cancel_outlined,
                                              size: 22,
                                              color: Color(0xFFC62828)),
                                          onPressed: () => _confirmCancelKOT(
                                              context, store, kot),
                                        ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              'Bill ${kot.orderId} • ${DateFormat('hh:mm a').format(kot.createdAt)}',
                              style: const TextStyle(
                                color: Color(0xFF374151),
                                fontSize: 14,
                              ),
                            ),
                            const Divider(height: 18),
                            ...kot.items.map(
                              (i) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        i.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      i.unitNote,
                                      style: TextStyle(
                                        color: accentColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (kot.status.next != null) ...[
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: color,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 48),
                                  ),
                                  icon: const Icon(Icons.check_circle_outline,
                                      size: 20),
                                  onPressed: () =>
                                      store.advanceKOTStatus(kot.id),
                                  label: Text(
                                    'Mark as ${kot.status.next!.label}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
