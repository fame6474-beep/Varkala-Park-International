import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/models.dart';
import '../state/pos_store.dart';
import '../widgets/receipt_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _hotelCtrl;
  late TextEditingController _tagCtrl;
  late TextEditingController _upiCtrl;
  late TextEditingController _gstCtrl;
  late TextEditingController _licCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _addrCtrl;
  bool _loadedProfile = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedProfile) {
      final p = context.read<POSStore>().storeProfile;
      _hotelCtrl = TextEditingController(text: p.hotelName);
      _tagCtrl = TextEditingController(text: p.tagline);
      _upiCtrl = TextEditingController(text: p.upiId);
      _gstCtrl = TextEditingController(text: p.gstin);
      _licCtrl = TextEditingController(text: p.licenseNo);
      _phoneCtrl = TextEditingController(text: p.phone);
      _addrCtrl = TextEditingController(text: p.address);
      _loadedProfile = true;
    }
  }

  @override
  void dispose() {
    _hotelCtrl.dispose();
    _tagCtrl.dispose();
    _upiCtrl.dispose();
    _gstCtrl.dispose();
    _licCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  void _openAddEditStaffDialog(BuildContext context, POSStore store,
      {AppUser? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final pinCtrl = TextEditingController(text: existing?.pin ?? '');
    UserRole role = existing?.role ?? UserRole.cashier;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Staff Account' : 'Edit Staff'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 10),
                TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 10),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: '4-Digit PIN'),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<UserRole>(
                  initialValue: role,
                  items: UserRole.values
                      .map((r) =>
                          DropdownMenuItem(value: r, child: Text(r.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => role = v);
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
                if (nameCtrl.text.trim().isEmpty ||
                    pinCtrl.text.trim().length != 4) {
                  return;
                }
                final user = AppUser(
                  id: existing?.id ??
                      'u_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  role: role,
                  pin: pinCtrl.text.trim(),
                );
                if (existing != null) {
                  store.updateStaff(user);
                } else {
                  store.addStaff(user);
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save Staff'),
            ),
          ],
        ),
      ),
    );
  }

  void _openTablesCategoriesDialog(BuildContext context, POSStore store) {
    final tableCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    String sec = 'bar';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final currentTables =
              sec == 'bar' ? store.barTables : store.restaurantTables;
          return AlertDialog(
            title: const Text('Edit Tables & Menu Categories'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'bar', label: Text('Bar')),
                        ButtonSegment(
                            value: 'restaurant', label: Text('Restaurant')),
                      ],
                      selected: {sec},
                      onSelectionChanged: (s) => setDlg(() => sec = s.first),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: tableCtrl,
                            decoration: const InputDecoration(
                                labelText: 'New Table / Room Name',
                                isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC107),
                            foregroundColor: const Color(0xFF111827),
                          ),
                          onPressed: () async {
                            await store.addTable(sec, tableCtrl.text);
                            tableCtrl.clear();
                            setDlg(() {});
                          },
                          child: const Text('Add Table'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: currentTables
                          .map((t) => InputChip(
                                label: Text(t),
                                onDeleted: () async {
                                  await store.removeTable(sec, t);
                                  setDlg(() {});
                                },
                              ))
                          .toList(),
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: catCtrl,
                            decoration: const InputDecoration(
                                labelText: 'New Menu Category', isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC107),
                            foregroundColor: const Color(0xFF111827),
                          ),
                          onPressed: () async {
                            await store.addCategory(sec, catCtrl.text);
                            catCtrl.clear();
                            setDlg(() {});
                          },
                          child: const Text('Add Category'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    const darkGreen = Color(0xFF15803D);
    final canManage = store.currentUser?.role.canManageSettings ?? false;
    final upiPayload =
        'upi://pay?pa=${_upiCtrl.text.trim()}&pn=${Uri.encodeComponent(_hotelCtrl.text.trim())}&cu=INR';

    return SingleChildScrollView(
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
                  Text(
                    'Hotel Settings, Staff & Cloud Sync',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Update hotel details, UPI QR code, staff PINs, and live sync status',
                    style: TextStyle(color: Color(0xFF374151), fontSize: 15),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: barGold,
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: (store.isSyncing || !store.isOnline)
                    ? null
                    : () => store.refreshCloudSync(),
                icon: const Icon(Icons.sync),
                label: Text(
                  !store.isOnline
                      ? 'Needs Internet'
                      : (store.isSyncing ? 'Syncing...' : 'Check Cloud Sync'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Store Profile & Merchant UPI QR
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Hotel Details & Payment QR Code',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      if (canManage)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: restRed,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 46),
                          ),
                          onPressed: () {
                            store.updateStoreProfile(
                              StoreProfile(
                                hotelName: _hotelCtrl.text.trim(),
                                tagline: _tagCtrl.text.trim(),
                                upiId: _upiCtrl.text.trim(),
                                gstin: _gstCtrl.text.trim(),
                                licenseNo: _licCtrl.text.trim(),
                                phone: _phoneCtrl.text.trim(),
                                address: _addrCtrl.text.trim(),
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Hotel settings saved!')),
                            );
                          },
                          icon: const Icon(Icons.save, size: 18),
                          label: const Text('Save Changes',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= 700;
                      final fields = Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _hotelCtrl,
                                  decoration: const InputDecoration(
                                      labelText: 'Hotel / Restaurant Name'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _upiCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                      labelText: 'Merchant UPI ID'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _gstCtrl,
                                  decoration:
                                      const InputDecoration(labelText: 'GSTIN'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _licCtrl,
                                  decoration: const InputDecoration(
                                      labelText: 'FL3 Bar License No'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _phoneCtrl,
                                  decoration: const InputDecoration(
                                      labelText: 'Phone Number'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _addrCtrl,
                                  decoration: const InputDecoration(
                                      labelText: 'Address'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                      final qrBox = Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFF94A3B8), width: 1.5),
                        ),
                        child: Column(
                          children: [
                            QrImageView(data: upiPayload, size: 118),
                            const SizedBox(height: 4),
                            const Text('Counter UPI QR',
                                style: TextStyle(
                                    color: Color(0xFF111827),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      );
                      if (wide) {
                        return Row(
                          children: [
                            Expanded(child: fields),
                            const SizedBox(width: 20),
                            qrBox,
                          ],
                        );
                      }
                      return Column(
                        children: [fields, const SizedBox(height: 14), qrBox],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Staff Accounts & Tables/Categories
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Staff Accounts & 4-Digit PINs',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      if (canManage)
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openTablesCategoriesDialog(context, store),
                              icon:
                                  const Icon(Icons.table_restaurant, size: 18),
                              label: const Text('Tables & Categories'),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: barGold,
                                foregroundColor: const Color(0xFF111827),
                              ),
                              onPressed: () =>
                                  _openAddEditStaffDialog(context, store),
                              icon: const Icon(Icons.person_add, size: 18),
                              label: const Text('Add Staff',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  ...store.staffAccounts.map(
                    (u) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFEF3C7),
                        child: Icon(Icons.person, color: barDarkGold),
                      ),
                      title: Text('${u.name} (${u.role.label})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Color(0xFF111827),
                          )),
                      subtitle: Text('${u.email} • PIN: ${u.pin}',
                          style: const TextStyle(
                              color: Color(0xFF374151), fontSize: 14)),
                      trailing: canManage
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      size: 22, color: Color(0xFF111827)),
                                  onPressed: () => _openAddEditStaffDialog(
                                      context, store,
                                      existing: u),
                                ),
                                if (store.staffAccounts.length > 1)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 22, color: restRed),
                                    onPressed: () => store.deleteStaff(u.id),
                                  ),
                              ],
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Cloud Sync Box
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        store.firebase.isConnected
                            ? Icons.cloud_done
                            : Icons.wifi,
                        color:
                            store.firebase.isConnected ? darkGreen : barDarkGold,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cloud Backup & Live Sync Status',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            Text(
                              store.firebase.statusMessage,
                              style: const TextStyle(
                                  color: Color(0xFF374151), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text(
                    '• Every bill, kitchen order, and stock update saves automatically while online.\n'
                    '• Connect your own Firebase keys in lib/firebase_options.dart for multi-counter cloud backup.',
                    style: TextStyle(
                        color: Color(0xFF374151), fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          const Text(
            'Recent Bills & Sync Log',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
            ),
            child: store.orders.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: Text('No bills placed yet.',
                          style: TextStyle(
                              color: Color(0xFF374151), fontSize: 16)),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: store.orders.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final o = store.orders[index];
                      return ListTile(
                        onTap: () => ReceiptPreviewDialog.show(context, o),
                        leading: Icon(
                          o.syncedToFirebase
                              ? Icons.cloud_done
                              : Icons.cloud_queue,
                          size: 24,
                          color: o.syncedToFirebase ? darkGreen : barDarkGold,
                        ),
                        title: Text(
                          '${o.id} • ${o.tableNumber} • ₹${o.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Color(0xFF111827),
                          ),
                        ),
                        subtitle: Text(
                          '${o.paymentMethod} (${o.splitSummary}) • Staff: ${o.cashierName} • ${DateFormat('dd MMM, hh:mm a').format(o.createdAt)}',
                          style: const TextStyle(
                              fontSize: 14, color: Color(0xFF374151)),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  ReceiptPreviewDialog.show(context, o),
                              icon: const Icon(Icons.receipt_long, size: 18),
                              label: const Text('Receipt'),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: o.syncedToFirebase
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                o.syncedToFirebase ? 'Cloud Synced' : 'Saved',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: o.syncedToFirebase
                                      ? darkGreen
                                      : const Color(0xFF92400E),
                                ),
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
