import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';

class CrmTablesScreen extends StatelessWidget {
  const CrmTablesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const restRed = Color(0xFFC62828);

    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
              ),
            ),
            child: TabBar(
              indicatorColor: restRed,
              indicatorWeight: 3,
              labelColor: restRed,
              labelStyle:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              unselectedLabelColor: const Color(0xFF374151),
              unselectedLabelStyle:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              isScrollable: true,
              tabs: [
                const Tab(
                    icon: Icon(Icons.qr_code_2, size: 22),
                    text: 'Table QR Codes'),
                Tab(
                    icon: const Icon(Icons.people, size: 22),
                    text: 'Regular Guests (${store.customers.length})'),
                Tab(
                    icon: const Icon(Icons.event_seat, size: 22),
                    text: 'Table Bookings (${store.reservations.length})'),
                Tab(
                    icon: const Icon(Icons.local_offer, size: 22),
                    text: 'Discount Codes (${store.coupons.length})'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _TableQrTab(),
                _GuestCrmTab(),
                _ReservationsTab(),
                _CouponsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TableQrTab extends StatelessWidget {
  const _TableQrTab();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    final allTables = [...store.barTables, ...store.restaurantTables];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 10,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Table & Room QR Codes',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      )),
                  Text(
                      'Print these QR posters for each table or tap a table to start an order',
                      style:
                          TextStyle(color: Color(0xFF374151), fontSize: 15)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => PdfExportService.downloadQRPosterPdf(
                  allTables,
                  store.storeProfile,
                  'https://varkalapark-pos.web.app',
                ),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Download QR Poster PDF',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 245,
                childAspectRatio: 0.82,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
              ),
              itemCount: allTables.length,
              itemBuilder: (context, idx) {
                final t = allTables[idx];
                final isBar = store.barTables.contains(t);
                final accent = isBar ? barDarkGold : restRed;
                final qrData =
                    'https://varkalapark-pos.web.app/?table=${Uri.encodeComponent(t)}';

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t,
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                  fontSize: 16)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: isBar
                                  ? const Color(0xFFFEF3C7)
                                  : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(isBar ? 'BAR' : 'DINING',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: accent)),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: QrImageView(
                          data: qrData,
                          size: 105,
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isBar ? barGold : restRed,
                            foregroundColor: isBar
                                ? const Color(0xFF111827)
                                : Colors.white,
                            minimumSize: const Size(0, 42),
                          ),
                          onPressed: () {
                            store.setActiveSection(
                                isBar ? 'bar' : 'restaurant');
                            store.setTable(t);
                            store.setNavIndex(isBar ? 0 : 1);
                          },
                          child: const Text('Start Order',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w800)),
                        ),
                      ),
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

class _GuestCrmTab extends StatelessWidget {
  const _GuestCrmTab();

  void _openAddGuestDialog(BuildContext context, POSStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Guest Profile'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Guest Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty) {
                return;
              }
              store.addCustomer(nameCtrl.text, phoneCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save Guest'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 10,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Regular Guests & Loyalty Points',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      )),
                  Text(
                      'Keep guest phone numbers, visit counts, and loyalty points',
                      style:
                          TextStyle(color: Color(0xFF374151), fontSize: 15)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => _openAddGuestDialog(context, store),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Guest',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: store.customers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final c = store.customers[idx];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFFFEF3C7),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : 'G',
                          style: const TextStyle(
                            color: barDarkGold,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: Color(0xFF111827),
                                )),
                            Text(
                              '${c.phone} • ${c.visits} visits • Total ₹${c.totalSpend.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  color: Color(0xFF374151), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: barDarkGold),
                        ),
                        child: Text('${c.loyaltyPoints} pts',
                            style: const TextStyle(
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            )),
                      ),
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

class _ReservationsTab extends StatelessWidget {
  const _ReservationsTab();

  void _openNewResDialog(BuildContext context, POSStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final sizeCtrl = TextEditingController(text: '4');
    final timeCtrl = TextEditingController(text: '08:30 PM');
    final allTables = [...store.barTables, ...store.restaurantTables];
    String table = allTables.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('New Table Booking / Waitlist'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Guest Name')),
                const SizedBox(height: 10),
                TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: sizeCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Guests'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: timeCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Time Slot'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: table,
                  items: allTables
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => table = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                store.addReservation(
                  TableReservation(
                    id: 'res_${DateTime.now().millisecondsSinceEpoch}',
                    guestName: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    partySize: int.tryParse(sizeCtrl.text) ?? 2,
                    tableNumber: table,
                    timeSlot: timeCtrl.text.trim(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save Booking'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    final waiting =
        store.reservations.where((r) => r.status == 'Waiting').length;
    final confirmed =
        store.reservations.where((r) => r.status == 'Confirmed').length;
    final seated =
        store.reservations.where((r) => r.status == 'Seated').length;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 10,
            children: [
              Wrap(
                spacing: 10,
                children: [
                  Chip(
                    backgroundColor: const Color(0xFFFFEDD5),
                    label: Text('Waiting: $waiting',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFC2410C))),
                  ),
                  Chip(
                    backgroundColor: const Color(0xFFFEF3C7),
                    label: Text('Confirmed: $confirmed',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E))),
                  ),
                  Chip(
                    backgroundColor: const Color(0xFFDCFCE7),
                    label: Text('Seated: $seated',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF15803D))),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => _openNewResDialog(context, store),
                icon: const Icon(Icons.add),
                label: const Text('New Table Booking',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: store.reservations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final r = store.reservations[idx];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: barDarkGold),
                        ),
                        child: Text('${r.partySize} Guests',
                            style: const TextStyle(
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            )),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.guestName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: Color(0xFF111827),
                                )),
                            Text(
                              '${r.tableNumber} • ${r.timeSlot} • Ph: ${r.phone}',
                              style: const TextStyle(
                                  color: Color(0xFF374151), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      DropdownButton<String>(
                        value: r.status,
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                        items: ['Waiting', 'Confirmed', 'Seated']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            store.updateReservationStatus(r.id, v);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 22, color: Color(0xFFC62828)),
                        onPressed: () => store.deleteReservation(r.id),
                      ),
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

class _CouponsTab extends StatelessWidget {
  const _CouponsTab();

  void _openAddCouponDialog(BuildContext context, POSStore store) {
    final codeCtrl = TextEditingController();
    final valCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '300');
    String type = 'percent';
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Discount Code'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Discount Code (e.g. HAPPY20)'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'percent', label: Text('% Discount')),
                    ButtonSegment(value: 'flat', label: Text('Flat ₹ Off')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => setDlg(() {
                    type = s.first;
                    errorMsg = null;
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: valCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText:
                                type == 'percent' ? 'Percent (%)' : 'Amount (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Min Bill (₹)'),
                      ),
                    ),
                  ],
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMsg!,
                    style: const TextStyle(
                      color: Color(0xFFC62828),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final val = double.tryParse(valCtrl.text) ?? 0;
                final minO = double.tryParse(minCtrl.text) ?? 0;
                final err = store.addCoupon(codeCtrl.text, type, val, minO);
                if (err != null) {
                  setDlg(() => errorMsg = err);
                  return;
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save Code'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 10,
            children: [
              const Text('Active Discount Codes',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  )),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => _openAddCouponDialog(context, store),
                icon: const Icon(Icons.add),
                label: const Text('Add Discount Code',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: store.coupons.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final cp = store.coupons[idx];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: barDarkGold),
                        ),
                        child: Text(cp.code,
                            style: const TextStyle(
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            )),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          '${cp.type == 'percent' ? '${cp.value.toStringAsFixed(0)}% OFF' : '₹${cp.value.toStringAsFixed(0)} FLAT OFF'} • Min Bill ₹${cp.minOrder.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      Switch(
                        value: cp.isActive,
                        onChanged: (_) => store.toggleCoupon(cp.id),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 22, color: Color(0xFFC62828)),
                        onPressed: () => store.deleteCoupon(cp.id),
                      ),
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
