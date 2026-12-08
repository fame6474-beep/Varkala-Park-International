import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/pdf_export_service.dart';
import '../state/pos_store.dart';
import 'settlement_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const restRed = Color(0xFFC62828);

    return const DefaultTabController(
      length: 2,
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
              ),
            ),
            child: TabBar(
              indicatorColor: restRed,
              indicatorWeight: 3,
              labelColor: restRed,
              labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              unselectedLabelColor: Color(0xFF374151),
              unselectedLabelStyle:
                  TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              tabs: [
                Tab(
                    icon: Icon(Icons.analytics, size: 22),
                    text: 'Sales Summary'),
                Tab(
                    icon: Icon(Icons.account_balance, size: 22),
                    text: 'Daily Cash Closing'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _SalesAnalyticsTab(),
                SettlementScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SalesAnalyticsTab extends StatefulWidget {
  const _SalesAnalyticsTab();

  @override
  State<_SalesAnalyticsTab> createState() => _SalesAnalyticsTabState();
}

class _SalesAnalyticsTabState extends State<_SalesAnalyticsTab> {
  String _range = 'Today'; // 'Today' | '7 Days' | 'Month' | 'All Time'

  bool _inRange(DateTime dt) {
    final now = DateTime.now();
    if (_range == 'Today') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }
    if (_range == '7 Days') {
      return now.difference(dt).inDays <= 7;
    }
    if (_range == 'Month') {
      return dt.year == now.year && dt.month == now.month;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    const darkGreen = Color(0xFF15803D);

    final ordersInRange =
        store.orders.where((o) => _inRange(o.createdAt)).toList();
    final settled = ordersInRange.where((o) => !o.isOpen).toList();
    final openTabs = ordersInRange.where((o) => o.isOpen).toList();

    final double grossRev = settled.fold(0.0, (s, o) => s + o.total);
    final double totalGst =
        settled.fold(0.0, (s, o) => s + o.cgst + o.sgst);
    final double totalSvc =
        settled.fold(0.0, (s, o) => s + o.serviceCharge);
    final double totalDisc = settled.fold(0.0, (s, o) => s + o.discount);
    final double netTaxable =
        (grossRev - totalGst - totalSvc).clamp(0.0, double.infinity);
    final double avgOrder =
        settled.isNotEmpty ? grossRev / settled.length : 0.0;
    final double openVal = openTabs.fold(0.0, (s, o) => s + o.total);

    final double barSales = settled
        .where((o) => o.section == 'bar')
        .fold(0.0, (s, o) => s + o.total);
    final double restSales = settled
        .where((o) => o.section == 'restaurant')
        .fold(0.0, (s, o) => s + o.total);

    final Map<String, double> paymentBreakdown = {};
    final Map<String, double> staffBreakdown = {};
    final Map<String, int> topItems = {};

    for (final o in settled) {
      paymentBreakdown[o.paymentMethod] =
          (paymentBreakdown[o.paymentMethod] ?? 0) + o.total;
      staffBreakdown[o.cashierName] =
          (staffBreakdown[o.cashierName] ?? 0) + o.total;
      for (final item in o.items) {
        final name = item['name']?.toString() ?? 'Item';
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        topItems[name] = (topItems[name] ?? 0) + qty;
      }
    }

    final sortedTopItems = topItems.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
                  Text('Sales & Performance Reports',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      )),
                  Text(
                      'See total Bar & Kitchen sales, cash/UPI totals, and most popular items',
                      style:
                          TextStyle(color: Color(0xFF374151), fontSize: 15)),
                ],
              ),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Today', label: Text('Today')),
                      ButtonSegment(value: '7 Days', label: Text('7 Days')),
                      ButtonSegment(value: 'Month', label: Text('Month')),
                      ButtonSegment(value: 'All Time', label: Text('All')),
                    ],
                    selected: {_range},
                    onSelectionChanged: (s) =>
                        setState(() => _range = s.first),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: barGold,
                      foregroundColor: const Color(0xFF111827),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => PdfExportService.downloadSalesReportPdf(
                      profile: store.storeProfile,
                      rangeLabel: _range,
                      grossRevenue: grossRev,
                      netTaxable: netTaxable,
                      totalGst: totalGst,
                      totalDiscount: totalDisc,
                      settledCount: settled.length,
                      openCount: openTabs.length,
                      paymentBreakdown: paymentBreakdown,
                      topItems: sortedTopItems.take(10).toList(),
                    ),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Download Report PDF',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _statBox('Total Collected', '₹${grossRev.toStringAsFixed(2)}',
                  '${settled.length} paid bills', darkGreen),
              _statBox(
                  'Sales Before Tax',
                  '₹${netTaxable.toStringAsFixed(2)}',
                  'GST ₹${totalGst.toStringAsFixed(2)} • Svc ₹${totalSvc.toStringAsFixed(0)} • Disc ₹${totalDisc.toStringAsFixed(0)}',
                  barDarkGold),
              _statBox('Average Bill', '₹${avgOrder.toStringAsFixed(2)}',
                  'Bills: ${ordersInRange.length}', restRed),
              _statBox('Unpaid Open Tables', '₹${openVal.toStringAsFixed(2)}',
                  '${openTabs.length} open tables', const Color(0xFFC2410C)),
              _statBox(
                  'Bar vs Restaurant',
                  '₹${barSales.toStringAsFixed(0)} / ₹${restSales.toStringAsFixed(0)}',
                  'Bar Sales / Kitchen Sales',
                  barDarkGold),
            ],
          ),
          const SizedBox(height: 24),

          // Charts Row
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final barChart = Container(
                height: 270,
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
                    const Text('Bar vs Restaurant Sales',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        )),
                    const SizedBox(height: 16),
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: ((barSales > restSales ? barSales : restSales) *
                                  1.25)
                              .clamp(100, double.infinity),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 34,
                                getTitlesWidget: (v, _) => Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    v == 0 ? 'Bar Drinks' : 'Restaurant Food',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 52,
                                getTitlesWidget: (v, _) => Text(
                                  '₹${v.toInt()}',
                                  style: const TextStyle(
                                    color: Color(0xFF374151),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: [
                            BarChartGroupData(x: 0, barRods: [
                              BarChartRodData(
                                  toY: barSales,
                                  color: barGold,
                                  width: 52,
                                  borderRadius: BorderRadius.circular(6)),
                            ]),
                            BarChartGroupData(x: 1, barRods: [
                              BarChartRodData(
                                  toY: restSales,
                                  color: restRed,
                                  width: 52,
                                  borderRadius: BorderRadius.circular(6)),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final payCard = Container(
                height: 270,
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
                    const Text('How Customers Paid',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        )),
                    const Divider(height: 20),
                    if (paymentBreakdown.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text('No paid bills in this period yet.',
                              style: TextStyle(
                                color: Color(0xFF374151),
                                fontSize: 15,
                              )),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView(
                          children: paymentBreakdown.entries
                              .map((e) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 7),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(e.key,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF111827),
                                            )),
                                        Text('₹${e.value.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: barDarkGold,
                                            )),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                  ],
                ),
              );

              if (wide) {
                return Row(
                  children: [
                    Expanded(flex: 3, child: barChart),
                    const SizedBox(width: 18),
                    Expanded(flex: 2, child: payCard),
                  ],
                );
              }
              return Column(
                children: [barChart, const SizedBox(height: 16), payCard],
              );
            },
          ),
          const SizedBox(height: 20),

          // Lower Breakdown: Top Selling + Staff Performance
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final topCard = _breakdownCard(
                context,
                'Most Popular Drinks & Dishes',
                sortedTopItems
                    .take(8)
                    .map((e) => MapEntry(e.key, '${e.value} sold'))
                    .toList(),
                barDarkGold,
              );
              final staffCard = _breakdownCard(
                context,
                'Staff Sales Totals',
                staffBreakdown.entries
                    .map((e) =>
                        MapEntry(e.key, '₹${e.value.toStringAsFixed(2)}'))
                    .toList(),
                restRed,
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: topCard),
                    const SizedBox(width: 18),
                    Expanded(child: staffCard),
                  ],
                );
              }
              return Column(
                children: [topCard, const SizedBox(height: 16), staffCard],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _statBox(String title, String val, String sub, Color accent) {
    return Container(
      width: 235,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text(val,
              style: TextStyle(
                  fontSize: 21, fontWeight: FontWeight.w800, color: accent)),
          const SizedBox(height: 4),
          Text(sub,
              style: const TextStyle(color: Color(0xFF374151), fontSize: 13)),
        ],
      ),
    );
  }

  Widget _breakdownCard(
    BuildContext context,
    String title,
    List<MapEntry<String, String>> rows,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              )),
          const Divider(height: 20),
          if (rows.isEmpty)
            const Text('No data in selected period.',
                style: TextStyle(color: Color(0xFF374151), fontSize: 15))
          else
            ...rows.map(
              (r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(r.key,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111827),
                          )),
                    ),
                    Text(r.value,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        )),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
