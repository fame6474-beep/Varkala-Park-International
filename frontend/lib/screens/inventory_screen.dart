import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/pos_store.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _stockFilter = 'all'; // 'all' | 'bar' | 'restaurant'

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    const darkGreen = Color(0xFF15803D);
    final suggestions = store.aiReorderSuggestions;

    double totalSpirits = 0;
    double totalBeers = 0;
    int lowStockCount = 0;

    for (final p in store.allProducts) {
      if (p.category == 'Spirits') totalSpirits += (p.stockLeft / 1000);
      if (p.category == 'Beers') totalBeers += p.stockLeft;
      if (p.isLowStock) lowStockCount++;
    }

    final displayedProducts = store.allProducts.where((p) {
      if (_stockFilter == 'bar') return p.section == 'bar';
      if (_stockFilter == 'restaurant') return p.section == 'restaurant';
      return true;
    }).toList();

    return DefaultTabController(
      length: 3,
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
              tabs: [
                const Tab(
                    icon: Icon(Icons.inventory_2, size: 22),
                    text: 'Drinks & Dishes Stock'),
                Tab(
                    icon: const Icon(Icons.kitchen, size: 22),
                    text: 'Kitchen Raw Items (${store.rawMaterials.length})'),
                Tab(
                    icon: const Icon(Icons.local_shipping, size: 22),
                    text: 'Suppliers & Orders (${store.vendors.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bar & Kitchen Stock Register',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${store.storeProfile.hotelName} • Automatic bottle/plate counting & low-stock alerts',
                        style: const TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // KPI Row
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _KPICard(
                            title: "Today's Revenue",
                            value: '₹${store.todayRevenue.toStringAsFixed(0)}',
                            icon: Icons.currency_rupee,
                            color: barDarkGold,
                          ),
                          _KPICard(
                            title: 'Orders Processed',
                            value: '${store.orders.length}',
                            icon: Icons.receipt_long,
                            color: restRed,
                          ),
                          _KPICard(
                            title: 'Low Stock Alerts',
                            value: '$lowStockCount',
                            icon: Icons.warning_amber_rounded,
                            color: lowStockCount > 0
                                ? const Color(0xFFC2410C)
                                : darkGreen,
                          ),
                          _KPICard(
                            title: 'Need Reorder',
                            value: '${suggestions.length}',
                            icon: Icons.auto_awesome,
                            color: barDarkGold,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Chart + AI Auto-Reorder Row
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 900;
                          final chartWidget = Container(
                            height: 280,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: const Color(0xFFCBD5E1), width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Bar Drink Stock Overview',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Expanded(
                                  child: BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: ((totalSpirits > totalBeers
                                                  ? totalSpirits
                                                  : totalBeers) *
                                              1.2)
                                          .clamp(10, double.infinity),
                                      barTouchData: BarTouchData(enabled: true),
                                      titlesData: FlTitlesData(
                                        show: true,
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 38,
                                            getTitlesWidget: (value, meta) {
                                              if (value == 0) {
                                                return const Padding(
                                                  padding:
                                                      EdgeInsets.only(top: 10),
                                                  child: Text(
                                                    'Spirits (Liters)',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFF111827),
                                                    ),
                                                  ),
                                                );
                                              }
                                              if (value == 1) {
                                                return const Padding(
                                                  padding:
                                                      EdgeInsets.only(top: 10),
                                                  child: Text(
                                                    'Beers (Bottles)',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFF111827),
                                                    ),
                                                  ),
                                                );
                                              }
                                              return const Text('');
                                            },
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 44,
                                            getTitlesWidget: (v, meta) => Text(
                                              v.toInt().toString(),
                                              style: const TextStyle(
                                                color: Color(0xFF374151),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                        topTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false)),
                                        rightTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false)),
                                      ),
                                      borderData: FlBorderData(show: false),
                                      barGroups: [
                                        BarChartGroupData(
                                          x: 0,
                                          barRods: [
                                            BarChartRodData(
                                              toY: totalSpirits,
                                              color: barGold,
                                              width: 48,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ],
                                        ),
                                        BarChartGroupData(
                                          x: 1,
                                          barRods: [
                                            BarChartRodData(
                                              toY: totalBeers,
                                              color: restRed,
                                              width: 48,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );

                          final aiWidget = Container(
                            height: 280,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: const Color(0xFFCBD5E1), width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Row(
                                      children: [
                                        Icon(Icons.auto_awesome,
                                            color: Color(0xFF7E22CE), size: 22),
                                        SizedBox(width: 8),
                                        Text(
                                          'Low Stock Reorder Helper',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (suggestions.isNotEmpty)
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: darkGreen,
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(0, 40),
                                        ),
                                        onPressed: () =>
                                            store.applyAllAISuggestedReorders(),
                                        icon: const Icon(Icons.bolt, size: 18),
                                        label: const Text('Refill All'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: suggestions.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'All stock levels are full and healthy!',
                                            style: TextStyle(
                                              color: darkGreen,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : ListView.separated(
                                          itemCount: suggestions.length,
                                          separatorBuilder: (_, _) =>
                                              const Divider(),
                                          itemBuilder: (context, index) {
                                            final s = suggestions[index];
                                            final badgeColor =
                                                s.urgency == 'CRITICAL'
                                                    ? restRed
                                                    : (s.urgency == 'LOW'
                                                        ? const Color(
                                                            0xFFC2410C)
                                                        : barDarkGold);
                                            return ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: badgeColor
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                      color: badgeColor),
                                                ),
                                                child: Text(
                                                  s.urgency,
                                                  style: TextStyle(
                                                    color: badgeColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              title: Text(
                                                s.product.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  color: Color(0xFF111827),
                                                ),
                                              ),
                                              subtitle: Text(
                                                s.reason,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Color(0xFF374151),
                                                ),
                                              ),
                                              trailing: ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: darkGreen,
                                                  foregroundColor: Colors.white,
                                                  minimumSize: const Size(0, 40),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 12,
                                                      vertical: 6),
                                                ),
                                                onPressed: () =>
                                                    store.restockProduct(
                                                  s.product.id,
                                                  s.suggestedReorderAmount,
                                                ),
                                                child: Text(
                                                  '+${s.suggestedReorderAmount} ${s.product.unit}',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                          );

                          if (isWide) {
                            return Row(
                              children: [
                                Expanded(child: chartWidget),
                                const SizedBox(width: 20),
                                Expanded(child: aiWidget),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              chartWidget,
                              const SizedBox(height: 16),
                              aiWidget,
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 28),

                      // Master Stock Filter Tabs
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          const Text(
                            'All Items & Current Stock',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                  value: 'all', label: Text('All Items')),
                              ButtonSegment(
                                  value: 'bar',
                                  icon: Icon(Icons.local_bar, size: 16),
                                  label: Text('Bar & Spirits')),
                              ButtonSegment(
                                  value: 'restaurant',
                                  icon: Icon(Icons.restaurant, size: 16),
                                  label: Text('Kitchen Food')),
                            ],
                            selected: {_stockFilter},
                            onSelectionChanged: (val) {
                              setState(() {
                                _stockFilter = val.first;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFCBD5E1), width: 1.5),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayedProducts.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final p = displayedProducts[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: const Color(0xFFCBD5E1)),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(7),
                                      child: Image.asset(
                                        'assets/images/${p.id}.jpg',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Icon(
                                          p.section == 'bar'
                                              ? Icons.liquor
                                              : Icons.restaurant,
                                          size: 24,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                p.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 16,
                                                  color: Color(0xFF111827),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: p.section == 'bar'
                                                    ? const Color(0xFFFEF3C7)
                                                    : const Color(0xFFFEE2E2),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: p.section == 'bar'
                                                      ? barDarkGold
                                                      : restRed,
                                                ),
                                              ),
                                              child: Text(
                                                p.section.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: p.section == 'bar'
                                                      ? const Color(0xFF92400E)
                                                      : restRed,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          '${p.category} • Uses ${p.deductionPerUnit} ${p.unit} per sale',
                                          style: const TextStyle(
                                            color: Color(0xFF374151),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: LinearProgressIndicator(
                                              value: p.stockRatio,
                                              minHeight: 12,
                                              backgroundColor:
                                                  const Color(0xFFE2E8F0),
                                              color: p.isLowStock
                                                  ? const Color(0xFFC2410C)
                                                  : (p.section == 'bar'
                                                      ? barDarkGold
                                                      : restRed),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        SizedBox(
                                          width: 145,
                                          child: Text(
                                            '${p.stockLeft} / ${p.maxStock} ${p.unit}',
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: p.isLowStock
                                                  ? restRed
                                                  : const Color(0xFF111827),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: darkGreen,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size(0, 42),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                          ),
                                          icon: const Icon(Icons.add, size: 18),
                                          label: const Text('Add Stock'),
                                          onPressed: () {
                                final ctrl = TextEditingController();
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('Restock ${p.name}'),
                                    content: TextField(
                                      controller: ctrl,
                                      keyboardType: TextInputType.number,
                                      autofocus: true,
                                      decoration: InputDecoration(
                                        labelText: 'Amount to add (${p.unit})',
                                        hintText: p.unit == 'ml' ? '750' : '24',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          final val = int.tryParse(ctrl.text);
                                          if (val != null && val > 0) {
                                            store.restockProduct(p.id, val);
                                          }
                                          Navigator.pop(ctx);
                                        },
                                        child: const Text('Confirm'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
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
                ),
                const _RawMaterialsTab(),
                const _VendorsPurchaseTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RawMaterialsTab extends StatelessWidget {
  const _RawMaterialsTab();

  void _openAddEditDialog(BuildContext context, POSStore store,
      {RawMaterial? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final stockCtrl = TextEditingController(
        text: existing != null ? existing.currentStock.toString() : '10');
    final thresholdCtrl = TextEditingController(
        text: existing != null ? existing.reorderThreshold.toString() : '5');
    final costCtrl = TextEditingController(
        text: existing != null ? existing.avgUnitCost.toString() : '100');
    String unit = existing?.unit ?? 'kg';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title:
              Text(existing == null ? 'Add Raw Material' : 'Edit Raw Material'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ingredient Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock Qty',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                        ),
                        items: ['kg', 'L', 'pcs']
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDlg(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: thresholdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min Threshold',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Avg Unit Cost (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                store.addOrUpdateRawMaterial(
                  RawMaterial(
                    id: existing?.id ??
                        'rm_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    unit: unit,
                    currentStock: double.tryParse(stockCtrl.text) ?? 0,
                    reorderThreshold:
                        double.tryParse(thresholdCtrl.text) ?? 5,
                    avgUnitCost: double.tryParse(costCtrl.text) ?? 0,
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kitchen Raw Materials & Ingredients',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      )),
                  Text(
                      'Track bulk kg/liters stock, low-level alerts, and unit cost',
                      style:
                          TextStyle(color: Color(0xFF374151), fontSize: 15)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  foregroundColor: const Color(0xFF111827),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => _openAddEditDialog(context, store),
                icon: const Icon(Icons.add),
                label: const Text('Add Material',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: store.rawMaterials.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final m = store.rawMaterials[idx];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: m.isLow
                          ? const Color(0xFFC2410C)
                          : const Color(0xFFCBD5E1),
                      width: m.isLow ? 2.0 : 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: Color(0xFF111827),
                                )),
                            Text(
                              'Reorder below: ${m.reorderThreshold} ${m.unit} • Avg Cost: ₹${m.avgUnitCost.toStringAsFixed(0)}/${m.unit}',
                              style: const TextStyle(
                                  color: Color(0xFF374151), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${m.currentStock} ${m.unit}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: m.isLow
                              ? const Color(0xFFC2410C)
                              : const Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.edit,
                            size: 22, color: Color(0xFF111827)),
                        onPressed: () =>
                            _openAddEditDialog(context, store, existing: m),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 22, color: Color(0xFFC62828)),
                        onPressed: () => store.deleteRawMaterial(m.id),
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

class _VendorsPurchaseTab extends StatelessWidget {
  const _VendorsPurchaseTab();

  void _openAddVendorDialog(BuildContext context, POSStore store) {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Kitchen Provisions');
    final phoneCtrl = TextEditingController();
    final gstCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Supplier / Vendor'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Vendor Name')),
              TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category')),
              TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone')),
              TextField(
                  controller: gstCtrl,
                  decoration:
                      const InputDecoration(labelText: 'GSTIN (Optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              store.addVendor(
                Vendor(
                  id: 'v_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  category: catCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  gstin: gstCtrl.text.trim(),
                ),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Save Vendor'),
          ),
        ],
      ),
    );
  }

  void _openNewPODialog(BuildContext context, POSStore store) {
    if (store.vendors.isEmpty) return;
    Vendor selected = store.vendors.first;
    final itemsCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('New Purchase Order'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Vendor>(
                  initialValue: selected,
                  items: store.vendors
                      .map((v) =>
                          DropdownMenuItem(value: v, child: Text(v.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => selected = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: itemsCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Items Summary (e.g. 20kg Basmati, Spices)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Total Amount (₹)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (itemsCtrl.text.trim().isEmpty || amt <= 0) return;
                store.createPurchaseOrder(
                  PurchaseOrder(
                    id: 'PO-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
                    vendorId: selected.id,
                    vendorName: selected.name,
                    itemSummary: itemsCtrl.text.trim(),
                    totalAmount: amt,
                    createdAt: DateTime.now(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Create PO'),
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
    const restRed = Color(0xFFC62828);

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
              const Text(
                'Suppliers & Purchase Orders',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openAddVendorDialog(context, store),
                    icon: const Icon(Icons.store),
                    label: const Text('Add Supplier'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: barGold,
                      foregroundColor: const Color(0xFF111827),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => _openNewPODialog(context, store),
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('New Purchase Order',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...store.vendors.map(
            (v) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFFEF3C7),
                    child: Icon(Icons.business, color: barDarkGold),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: Color(0xFF111827),
                            )),
                        Text(
                          '${v.category} • Ph: ${v.phone}${v.gstin.isNotEmpty ? ' • GSTIN: ${v.gstin}' : ''}',
                          style: const TextStyle(
                              color: Color(0xFF374151), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: restRed, size: 22),
                    onPressed: () => store.deleteVendor(v.id),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Purchase Orders History',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              )),
          const SizedBox(height: 10),
          if (store.purchaseOrders.isEmpty)
            const Text('No purchase orders logged yet.',
                style: TextStyle(color: Color(0xFF374151), fontSize: 15))
          else
            ...store.purchaseOrders.map(
              (po) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${po.id} • ${po.vendorName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: Color(0xFF111827),
                            )),
                        Text(
                          '${po.itemSummary} • ${DateFormat('dd MMM yyyy').format(po.createdAt)}',
                          style: const TextStyle(
                              color: Color(0xFF374151), fontSize: 14),
                        ),
                      ],
                    ),
                    Text('₹${po.totalAmount.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: restRed,
                            fontSize: 18)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KPICard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _KPICard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 245,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    )),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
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
