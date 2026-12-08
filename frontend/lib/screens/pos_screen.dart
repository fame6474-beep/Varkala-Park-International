import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/pos_store.dart';
import '../widgets/receipt_dialog.dart';

class POSScreen extends StatelessWidget {
  const POSScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;
    if (isWide) {
      final cartFlex = width < 1380 ? 3 : 2;
      return Row(
        children: [
          const Expanded(flex: 5, child: ProductGrid()),
          const VerticalDivider(
              width: 1.5, thickness: 1.5, color: Color(0xFFCBD5E1)),
          Expanded(flex: cartFlex, child: const CartSection()),
        ],
      );
    }
    return const DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(icon: Icon(Icons.grid_view), text: 'Catalog'),
              Tab(icon: Icon(Icons.receipt_long), text: 'Current Order'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ProductGrid(),
                CartSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProductGrid extends StatefulWidget {
  const ProductGrid({super.key});

  @override
  State<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<ProductGrid> {
  bool _showTableFloor = false;
  String _tableFilter = 'All'; // 'All' | 'Occupied' | 'Available'

  void _openAddEditDishDialog(BuildContext context, POSStore store,
      {Product? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.price.toStringAsFixed(0) : '');
    final stockCtrl = TextEditingController(
        text: existing != null ? '${existing.stockLeft}' : '50');
    String section = existing?.section ?? store.activeSection;
    String category = existing?.category ??
        (section == 'bar' ? 'Spirits' : 'Kerala Specials');
    bool isVeg = existing?.isVeg ?? false;
    String unit = existing?.unit ?? (section == 'bar' && category == 'Spirits' ? 'ml' : 'pcs');
    int deduction = existing?.deductionPerUnit ?? (unit == 'ml' ? 30 : 1);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final cats = (section == 'bar'
                  ? store.barCategories
                  : store.restaurantCategories)
              .where((c) => c != 'All')
              .toList();
          if (!cats.contains(category) && cats.isNotEmpty) {
            category = cats.first;
          }
          return AlertDialog(
            title: Text(existing == null ? 'Add Menu Dish / Drink' : 'Edit Item'),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'bar', label: Text('Bar')),
                        ButtonSegment(
                            value: 'restaurant', label: Text('Restaurant')),
                      ],
                      selected: {section},
                      onSelectionChanged: (s) => setDlgState(() {
                        section = s.first;
                        unit = section == 'bar' ? 'ml' : 'pcs';
                        deduction = unit == 'ml' ? 30 : 1;
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Item Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Price (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: stockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Stock ($unit)',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: cats
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDlgState(() => category = v);
                      },
                    ),
                    if (section == 'restaurant')
                      SwitchListTile(
                        title: const Text('Vegetarian Dish'),
                        value: isVeg,
                        onChanged: (v) => setDlgState(() => isVeg = v),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              if (existing != null)
                TextButton(
                  onPressed: () {
                    store.deleteProduct(existing.id);
                    Navigator.pop(ctx);
                  },
                  child: const Text('Delete',
                      style: TextStyle(
                        color: Color(0xFFC62828),
                        fontWeight: FontWeight.bold,
                      )),
                ),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
                  final stock = int.tryParse(stockCtrl.text.trim()) ?? 50;
                  if (name.isEmpty || price <= 0) return;
                  if (existing != null) {
                    store.updateProduct(
                      existing.copyWith(
                        name: name,
                        price: price,
                        category: category,
                        section: section,
                        type: section == 'bar' ? 'bar' : 'kitchen',
                        isVeg: isVeg,
                        stockLeft: stock,
                        maxStock: stock > existing.maxStock
                            ? stock
                            : existing.maxStock,
                      ),
                    );
                  } else {
                    store.addProduct(
                      Product(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: name,
                        price: price,
                        category: category,
                        section: section,
                        type: section == 'bar' ? 'bar' : 'kitchen',
                        isVeg: isVeg,
                        stockLeft: stock,
                        maxStock: stock < 100 ? 100 : stock,
                        unit: unit,
                        deductionPerUnit: deduction,
                      ),
                    );
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openOptionsNoteDialog(
      BuildContext context, POSStore store, Product product) {
    final noteCtrl = TextEditingController();
    final isSpirits = product.category == 'Spirits';
    final basePrice = store.effectivePriceForProduct(product);
    final List<Map<String, dynamic>> opts = isSpirits
        ? [
            {'label': 'Regular 30ml', 'price': basePrice},
            {
              'label': 'Large 60ml',
              'price': (basePrice * 1.9).roundToDouble(),
            },
            {
              'label': '90ml Triple',
              'price': (basePrice * 2.75).roundToDouble(),
            },
            {
              'label': 'Full Bottle 750ml',
              'price': (basePrice * 22).roundToDouble(),
            },
          ]
        : [
            {'label': 'Regular', 'price': basePrice},
            {
              'label': 'Half Portion',
              'price': (basePrice * 0.6).roundToDouble(),
            },
            {'label': 'Extra Add-On (+₹60)', 'price': basePrice + 60},
          ];

    String selectedOpt = opts.first['label'] as String;
    double selectedPrice = opts.first['price'] as double;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(product.name),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Size / Portion',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF374151))),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: opts.map((o) {
                    final label = o['label'] as String;
                    final p = o['price'] as double;
                    final sel = selectedOpt == label;
                    return ChoiceChip(
                      label: Text('$label • ₹${p.toStringAsFixed(0)}'),
                      selected: sel,
                      showCheckmark: false,
                      selectedColor: const Color(0xFFFFC107),
                      labelStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                        color: const Color(0xFF111827),
                      ),
                      onSelected: (_) => setDlgState(() {
                        selectedOpt = label;
                        selectedPrice = p;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Note for Bar / Kitchen (e.g. Less Ice, Less Spicy)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                store.addToCart(
                  product,
                  selectedOption:
                      selectedOpt == 'Regular' || selectedOpt == 'Regular 30ml'
                          ? ''
                          : selectedOpt,
                  priceOverride: selectedPrice,
                  note: noteCtrl.text.trim(),
                );
                Navigator.pop(ctx);
              },
              child: Text('Add • ₹${selectedPrice.toStringAsFixed(0)}'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    final width = MediaQuery.of(context).size.width;
    final isSmallMobile = width < 560;
    final hPad = isSmallMobile ? 12.0 : 20.0;
    final crossAxisCount = width > 1340
        ? 4
        : (width > 980 ? 3 : (isSmallMobile ? 1 : 2));
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    final isBar = store.activeSection == 'bar';
    final canEditMenu = store.currentUser?.role.canManageInventory ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'bar',
                    icon: const Icon(Icons.local_bar, size: 18),
                    label: Text(
                      isSmallMobile ? 'BAR' : '1. BAR & DRINKS',
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                  ButtonSegment(
                    value: 'restaurant',
                    icon: const Icon(Icons.restaurant, size: 18),
                    label: Text(
                      isSmallMobile ? 'FOOD' : '2. FOOD & KITCHEN',
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ],
                selected: {store.activeSection},
                onSelectionChanged: (val) {
                  store.setActiveSection(val.first);
                  store.setNavIndex(val.first == 'bar' ? 0 : 1);
                },
                style: ButtonStyle(
                  padding: isSmallMobile
                      ? WidgetStateProperty.all(
                          const EdgeInsets.symmetric(horizontal: 10))
                      : null,
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return isBar ? barGold : restRed;
                    }
                    return Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return isBar ? const Color(0xFF111827) : Colors.white;
                    }
                    return const Color(0xFF111827);
                  }),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  foregroundColor: const Color(0xFF111827),
                  backgroundColor:
                      _showTableFloor ? barGold : const Color(0xFFFEF3C7),
                  side: const BorderSide(color: barDarkGold, width: 1.5),
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () =>
                    setState(() => _showTableFloor = !_showTableFloor),
                icon: const Icon(Icons.table_restaurant, size: 20),
                label: Text(
                  _showTableFloor
                      ? 'Back to Menu'
                      : 'Tables (${store.openOrders.length} open)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (isBar && !_showTableFloor)
                FilterChip(
                  avatar: Icon(
                    Icons.local_offer,
                    size: 18,
                    color: store.happyHourActive
                        ? const Color(0xFF111827)
                        : barDarkGold,
                  ),
                  label: Text(
                    store.happyHourActive
                        ? 'Happy Hour ON (-20%)'
                        : 'Happy Hour (-20%)',
                  ),
                  selected: store.happyHourActive,
                  showCheckmark: false,
                  selectedColor: barGold,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: store.happyHourActive
                        ? barDarkGold
                        : const Color(0xFF94A3B8),
                    width: 1.5,
                  ),
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                  onSelected: (v) => store.toggleHappyHour(v),
                ),
              if (canEditMenu && !_showTableFloor)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: restRed,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: restRed, width: 1.5),
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () => _openAddEditDishDialog(context, store),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Add Item'),
                ),
              if (!isBar && !_showTableFloor)
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'All', label: Text('All')),
                    ButtonSegment(
                      value: 'Veg',
                      icon: Icon(Icons.circle,
                          size: 13, color: Color(0xFF15803D)),
                      label: Text('Veg'),
                    ),
                    ButtonSegment(
                      value: 'Non-Veg',
                      icon: Icon(Icons.circle, size: 13, color: restRed),
                      label: Text('Non-Veg'),
                    ),
                  ],
                  selected: {store.restaurantDietaryFilter},
                  onSelectionChanged: (val) =>
                      store.setRestaurantDietaryFilter(val.first),
                ),
              if (!_showTableFloor)
                SizedBox(
                  width: isSmallMobile ? double.infinity : 220,
                  child: TextField(
                    onChanged: (val) =>
                        context.read<POSStore>().setSearchQuery(val),
                    style:
                        const TextStyle(fontSize: 15, color: Color(0xFF111827)),
                    decoration: const InputDecoration(
                      hintText: 'Search menu items...',
                      prefixIcon: Icon(Icons.search,
                          color: Color(0xFF374151), size: 22),
                      isDense: true,
                    ),
                  ),
                ),
            ],
          ),
        ),

        if (_showTableFloor) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Show Tables:',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Color(0xFF111827),
                  ),
                ),
                ...['All', 'Occupied', 'Available'].map((f) {
                  final sel = _tableFilter == f;
                  return ChoiceChip(
                    label: Text(
                      f == 'Occupied'
                          ? 'In Use'
                          : (f == 'Available' ? 'Free' : 'All'),
                    ),
                    selected: sel,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: isBar ? barGold : restRed,
                    side: BorderSide(
                      color: sel ? const Color(0xFF111827) : const Color(0xFF94A3B8),
                      width: 1.5,
                    ),
                    labelStyle: TextStyle(
                      color: sel
                          ? (isBar ? const Color(0xFF111827) : Colors.white)
                          : const Color(0xFF111827),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    onSelected: (_) => setState(() => _tableFilter = f),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                final tables = store.allTables.where((t) {
                  final open = store.openOrderForTable(t);
                  if (_tableFilter == 'Occupied') return open != null;
                  if (_tableFilter == 'Available') return open == null;
                  return true;
                }).toList();

                return GridView.builder(
                  padding: EdgeInsets.all(hPad),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isSmallMobile ? 2 : crossAxisCount,
                    childAspectRatio: isSmallMobile ? 1.05 : 1.35,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: tables.length,
                  itemBuilder: (context, idx) {
                    final table = tables[idx];
                    final isBarTable = store.barTables.contains(table);
                    final openOrder = store.openOrderForTable(table);
                    final isSelected = store.activeTable == table;
                    final isOccupied = openOrder != null;
                    final itemCount = openOrder?.items.fold<int>(
                          0,
                          (s, i) => s + ((i['quantity'] as num?)?.toInt() ?? 1),
                        ) ??
                        0;

                    return InkWell(
                      onTap: () {
                        store.setTable(table);
                        setState(() => _showTableFloor = false);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: EdgeInsets.all(isSmallMobile ? 10 : 16),
                        decoration: BoxDecoration(
                          color: isOccupied
                              ? const Color(0xFFFEF2F2)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? barDarkGold
                                : (isOccupied
                                    ? restRed
                                    : const Color(0xFFCBD5E1)),
                            width: isSelected ? 2.5 : 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    table,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isSmallMobile ? 16 : 19,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isOccupied
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isOccupied
                                          ? restRed
                                          : const Color(0xFF15803D),
                                    ),
                                  ),
                                  child: Text(
                                    isOccupied ? 'IN USE' : 'FREE',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isOccupied
                                          ? restRed
                                          : const Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              isBarTable ? 'BAR / LOUNGE' : 'DINING / ROOM',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isBarTable
                                    ? barDarkGold
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            if (isOccupied) ...[
                              Text(
                                '${openOrder.id} • $itemCount item(s)',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF374151),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Running Bill: ₹${openOrder.total.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: restRed,
                                ),
                              ),
                            ] else
                              const Text(
                                'Tap to select this table',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF374151),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ] else ...[
          // Categories Strip
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: store.currentCategories.length,
              itemBuilder: (context, index) {
                final cat = store.currentCategories[index];
                final isSelected = store.selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: isBar ? barGold : restRed,
                    side: BorderSide(
                      color: isSelected
                          ? (isBar ? barDarkGold : restRed)
                          : const Color(0xFF94A3B8),
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    labelStyle: TextStyle(
                      fontSize: 15,
                      color: isSelected
                          ? (isBar ? const Color(0xFF111827) : Colors.white)
                          : const Color(0xFF111827),
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                    onSelected: (_) => context.read<POSStore>().setCategory(cat),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),

          Expanded(
            child: store.products.isEmpty
                ? const Center(
                    child: Text(
                      'No matching items found.',
                      style: TextStyle(
                        color: Color(0xFF374151),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : isSmallMobile
                    ? ListView.separated(
                        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 84),
                        itemCount: store.products.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final product = store.products[index];
                          final isRest = product.section == 'restaurant';
                          final effPrice =
                              store.effectivePriceForProduct(product);
                          final hasHappyHour = effPrice < product.price;

                          return InkWell(
                            onTap: () =>
                                context.read<POSStore>().addToCart(product),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: product.isLowStock
                                      ? const Color(0xFFC2410C)
                                      : const Color(0xFFCBD5E1),
                                  width: product.isLowStock ? 2.0 : 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      color: isRest
                                          ? const Color(0xFFF3F4F6)
                                          : Colors.white,
                                      child: Image.asset(
                                        'assets/images/${product.id}.jpg',
                                        fit: isRest
                                            ? BoxFit.cover
                                            : BoxFit.contain,
                                        errorBuilder: (_, _, _) => Icon(
                                          product.type == 'bar'
                                              ? Icons.local_bar
                                              : Icons.restaurant,
                                          size: 32,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: isRest
                                                      ? (product.isVeg
                                                          ? const Color(
                                                              0xFF15803D)
                                                          : restRed)
                                                      : barDarkGold,
                                                ),
                                              ),
                                              child: Text(
                                                isRest
                                                    ? (product.isVeg
                                                        ? 'VEG'
                                                        : 'NON-VEG')
                                                    : (product.unit == 'ml'
                                                        ? '${product.deductionPerUnit}ml'
                                                        : 'BAR'),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: isRest
                                                      ? (product.isVeg
                                                          ? const Color(
                                                              0xFF15803D)
                                                          : restRed)
                                                      : const Color(0xFF92400E),
                                                ),
                                              ),
                                            ),
                                            const Spacer(),
                                            if (hasHappyHour)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 6),
                                                child: Text(
                                                  '₹${product.price.toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    decoration: TextDecoration
                                                        .lineThrough,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ),
                                            Text(
                                              '₹${effPrice.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: product.section == 'bar'
                                                    ? barDarkGold
                                                    : restRed,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Stock: ${product.stockLeft} ${product.unit}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: product.isLowStock
                                                      ? const Color(0xFFC2410C)
                                                      : const Color(0xFF374151),
                                                ),
                                              ),
                                            ),
                                            if (canEditMenu)
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () =>
                                                    _openAddEditDishDialog(
                                                        context, store,
                                                        existing: product),
                                                icon: const Icon(Icons.edit,
                                                    size: 18),
                                              ),
                                            InkWell(
                                              onTap: () =>
                                                  _openOptionsNoteDialog(
                                                      context, store, product),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFF1F5F9),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: const Color(
                                                          0xFF94A3B8)),
                                                ),
                                                child: const Text(
                                                  '+ Size / Note',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF111827),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : GridView.builder(
                        padding: EdgeInsets.all(hPad),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: store.products.length,
                        itemBuilder: (context, index) {
                          final product = store.products[index];
                          final isRest = product.section == 'restaurant';
                          final effPrice =
                              store.effectivePriceForProduct(product);
                          final hasHappyHour = effPrice < product.price;

                          return InkWell(
                            onTap: () =>
                                context.read<POSStore>().addToCart(product),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: product.isLowStock
                                      ? const Color(0xFFC2410C)
                                      : const Color(0xFFCBD5E1),
                                  width: product.isLowStock ? 2.0 : 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(14),
                                      ),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Container(
                                            color: isRest
                                                ? const Color(0xFFF3F4F6)
                                                : Colors.white,
                                            padding: isRest
                                                ? EdgeInsets.zero
                                                : const EdgeInsets.all(8),
                                            child: Image.asset(
                                              'assets/images/${product.id}.jpg',
                                              fit: isRest
                                                  ? BoxFit.cover
                                                  : BoxFit.contain,
                                              errorBuilder: (_, _, _) =>
                                                  Container(
                                                color: const Color(0xFFF1F5F9),
                                                child: Icon(
                                                  product.type == 'bar'
                                                      ? Icons.local_bar
                                                      : Icons.restaurant,
                                                  size: 42,
                                                  color:
                                                      const Color(0xFF64748B),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Row(
                                              children: [
                                                if (canEditMenu)
                                                  InkWell(
                                                    onTap: () =>
                                                        _openAddEditDishDialog(
                                                            context, store,
                                                            existing: product),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              6),
                                                      margin:
                                                          const EdgeInsets.only(
                                                              right: 6),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                        border: Border.all(
                                                            color: const Color(
                                                                0xFF94A3B8)),
                                                      ),
                                                      child: const Icon(
                                                          Icons.edit,
                                                          size: 16,
                                                          color: Color(
                                                              0xFF111827)),
                                                    ),
                                                  ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    border: Border.all(
                                                      color: isRest
                                                          ? (product.isVeg
                                                              ? const Color(
                                                                  0xFF15803D)
                                                              : restRed)
                                                          : barDarkGold,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (isRest) ...[
                                                        Icon(
                                                          Icons.circle,
                                                          size: 9,
                                                          color: product.isVeg
                                                              ? const Color(
                                                                  0xFF15803D)
                                                              : restRed,
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                      ],
                                                      Text(
                                                        isRest
                                                            ? (product.isVeg
                                                                ? 'VEG'
                                                                : 'NON-VEG')
                                                            : (product.unit ==
                                                                    'ml'
                                                                ? '${product.deductionPerUnit}ml'
                                                                : 'BAR'),
                                                        style: TextStyle(
                                                          color: isRest
                                                              ? (product.isVeg
                                                                  ? const Color(
                                                                      0xFF15803D)
                                                                  : restRed)
                                                              : const Color(
                                                                  0xFF92400E),
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 10, 12, 10),
                                    child: Column(
                                      children: [
                                        Text(
                                          product.name,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (hasHappyHour)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              right: 4),
                                                      child: Text(
                                                        '₹${product.price.toStringAsFixed(0)}',
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          decoration:
                                                              TextDecoration
                                                                  .lineThrough,
                                                          color:
                                                              Color(0xFF64748B),
                                                        ),
                                                      ),
                                                    ),
                                                  Text(
                                                    '₹${effPrice.toStringAsFixed(0)}',
                                                    style: TextStyle(
                                                      fontSize: 19,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: product.section ==
                                                              'bar'
                                                          ? barDarkGold
                                                          : restRed,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () =>
                                                  _openOptionsNoteDialog(
                                                      context, store, product),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 9,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFF1F5F9),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: const Color(
                                                          0xFF94A3B8)),
                                                ),
                                                child: const Text(
                                                  '+ Size / Note',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF111827),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: product.stockRatio,
                                            minHeight: 6,
                                            backgroundColor:
                                                const Color(0xFFE2E8F0),
                                            color: product.isLowStock
                                                ? const Color(0xFFC2410C)
                                                : (product.section == 'bar'
                                                    ? barDarkGold
                                                    : restRed),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Stock: ${product.stockLeft} / ${product.maxStock} ${product.unit}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: product.isLowStock
                                                ? const Color(0xFFC2410C)
                                                : const Color(0xFF374151),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ],
    );
  }
}

class CartSection extends StatefulWidget {
  const CartSection({super.key});

  @override
  State<CartSection> createState() => _CartSectionState();
}

class _CartSectionState extends State<CartSection> {
  String _paymentMethod = 'UPI';

  void _openGuestCouponDialog(BuildContext context, POSStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final couponCtrl =
        TextEditingController(text: store.appliedCoupon?.code ?? '');
    String? couponErr;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Guest CRM & Promo Coupon'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Returning Guest',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF374151))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Walk-In (None)'),
                        selected: store.selectedGuest == null,
                        onSelected: (_) {
                          store.setSelectedGuest(null);
                          setDlgState(() {});
                        },
                      ),
                      ...store.customers.map((c) {
                        final sel = store.selectedGuest?.id == c.id;
                        return ChoiceChip(
                          label: Text('${c.name} (${c.loyaltyPoints} pts)'),
                          selected: sel,
                          onSelected: (_) {
                            store.setSelectedGuest(c);
                            setDlgState(() {});
                          },
                        );
                      }),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text('Or Add New Guest',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF374151))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                              hintText: 'Guest Name', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                              hintText: 'Phone', isDense: true),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.person_add,
                            size: 26, color: Color(0xFFB45309)),
                        onPressed: () async {
                          if (nameCtrl.text.trim().isNotEmpty &&
                              phoneCtrl.text.trim().isNotEmpty) {
                            final g = await store.addCustomer(
                                nameCtrl.text, phoneCtrl.text);
                            store.setSelectedGuest(g);
                            nameCtrl.clear();
                            phoneCtrl.clear();
                            setDlgState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text('Discount Code (e.g. PARK10, WELCOME50)',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF374151))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: couponCtrl,
                          decoration: InputDecoration(
                            hintText: 'Enter code...',
                            isDense: true,
                            errorText: couponErr,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC107),
                          foregroundColor: const Color(0xFF111827),
                        ),
                        onPressed: () {
                          final err = store.applyCouponCode(couponCtrl.text);
                          setDlgState(() => couponErr = err);
                        },
                        child: const Text('Apply'),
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
        ),
      ),
    );
  }

  void _openTransferTableDialog(BuildContext context, POSStore store) {
    final openOrder = store.openOrderForTable(store.activeTable);
    if (openOrder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No unpaid bill on this table to move or merge.')),
      );
      return;
    }
    final others = store.allTables
        .where((t) => t != store.activeTable)
        .toList();
    String target = others.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final isMerge = store.openOrderForTable(target) != null;
          return AlertDialog(
            title: Text('Move / Merge ${store.activeTable}'),
            content: SizedBox(
              width: 360,
              child: DropdownButtonFormField<String>(
                initialValue: target,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Destination Table (Bar or Dining)',
                  border: OutlineInputBorder(),
                ),
                items: others
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            store.openOrderForTable(t) != null
                                ? '$t (Merge with existing bill)'
                                : '$t (Empty)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlgState(() => target = v);
                },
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
                onPressed: () async {
                  Navigator.pop(ctx);
                  await store.transferTable(store.activeTable, target);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isMerge
                            ? 'Merged bill into $target'
                            : 'Moved order to $target'),
                      ),
                    );
                  }
                },
                child: Text(isMerge ? 'Merge Tables' : 'Move Table'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openSplitBillDialog(BuildContext context, POSStore store) {
    String splitMode = 'Equal';
    int guests = 2;
    final Set<String> selectedItemKeys = {};
    final cashCtrl = TextEditingController();
    final upiCtrl = TextEditingController();
    final cardCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final total = store.cartGrandTotal;
          final perGuest = total / guests;
          final itemsSubtotal = store.cartSubtotal > 0 ? store.cartSubtotal : 1.0;
          final selectedRaw = store.cart
              .where((i) => selectedItemKeys.contains(i.cartKey))
              .fold<double>(
                  0, (s, i) => s + (i.priceOverride * i.quantity));
          final selectedProportion = (selectedRaw / itemsSubtotal).clamp(0.0, 1.0);
          final selectedBillShare =
              ((total * selectedProportion) * 100).roundToDouble() / 100;
          final remainingItemShare =
              ((total - selectedBillShare) * 100).roundToDouble() / 100;

          final cashAmt = double.tryParse(cashCtrl.text.trim()) ?? 0;
          final upiAmt = double.tryParse(upiCtrl.text.trim()) ?? 0;
          final cardAmt = double.tryParse(cardCtrl.text.trim()) ?? 0;
          final customEntered = cashAmt + upiAmt + cardAmt;
          final customRem =
              ((total - customEntered) * 100).roundToDouble() / 100;

          return AlertDialog(
            title: const Text('Split Bill Between Guests'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'Equal',
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Equal Split', maxLines: 1),
                          ),
                        ),
                        ButtonSegment(
                          value: 'By Item',
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('By Item', maxLines: 1),
                          ),
                        ),
                        ButtonSegment(
                          value: 'Custom',
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Custom', maxLines: 1),
                          ),
                        ),
                      ],
                      selected: {splitMode},
                      onSelectionChanged: (v) =>
                          setState(() => splitMode = v.first),
                    ),
                    const SizedBox(height: 16),
                    if (splitMode == 'Equal') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Number of Guests:',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: guests > 2
                                    ? () => setState(() => guests--)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 28),
                              ),
                              Text('$guests',
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold)),
                              IconButton(
                                onPressed: () => setState(() => guests++),
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 28),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(),
                      Text(
                        '₹${perGuest.toStringAsFixed(2)} per guest',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC62828),
                        ),
                      ),
                    ] else if (splitMode == 'By Item') ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Tap items to assign to Seat / Group 1:',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView(
                          shrinkWrap: true,
                          children: store.cart.map((item) {
                            final checked =
                                selectedItemKeys.contains(item.cartKey);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: checked,
                              title: Text(
                                '${item.quantity}x ${item.displayName}',
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              secondary: Text(
                                '₹${(item.priceOverride * item.quantity).toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    selectedItemKeys.add(item.cartKey);
                                  } else {
                                    selectedItemKeys.remove(item.cartKey);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const Divider(),
                      Text(
                        'Selected: ₹${selectedBillShare.toStringAsFixed(2)} | Remaining: ₹${remainingItemShare.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC62828),
                        ),
                      ),
                    ] else ...[
                      Text(
                        'Total Due: ₹${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: cashCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Cash ₹',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: upiCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'UPI ₹',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: cardCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Card ₹',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Entered: ₹${customEntered.toStringAsFixed(2)} | Remaining: ₹${customRem.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: customRem.abs() <= 0.05
                              ? const Color(0xFF15803D)
                              : const Color(0xFFC62828),
                        ),
                      ),
                      if (customRem.abs() > 0.05) ...[
                        const SizedBox(height: 6),
                        Text(
                          customRem > 0
                              ? 'Short by ₹${customRem.toStringAsFixed(2)} — enter full ₹${total.toStringAsFixed(2)} to settle.'
                              : 'Overpaid by ₹${(-customRem).toStringAsFixed(2)} — adjust to ₹${total.toStringAsFixed(2)}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  foregroundColor: Colors.white,
                ),
                onPressed: (splitMode == 'Custom' && customRem.abs() > 0.05) ||
                        (splitMode == 'By Item' && selectedItemKeys.isEmpty)
                    ? null
                    : () async {
                        String summary = 'Full Bill';
                        String payLabel = 'Split ($_paymentMethod)';
                        if (splitMode == 'Equal') {
                          summary =
                              'Equal Split ($guests x ₹${perGuest.toStringAsFixed(2)})';
                        } else if (splitMode == 'By Item') {
                          summary =
                              'By Item (${selectedItemKeys.length} items: ₹${selectedBillShare.toStringAsFixed(2)} | Rem: ₹${remainingItemShare.toStringAsFixed(2)})';
                        } else {
                          summary =
                              'Custom Split (Cash ₹${cashAmt.toStringAsFixed(0)}, UPI ₹${upiAmt.toStringAsFixed(0)}, Card ₹${cardAmt.toStringAsFixed(0)})';
                          payLabel = 'Split (Custom)';
                        }
                        Navigator.pop(ctx);
                        final order = await store.processCheckout(
                          paymentMethod: payLabel,
                          splitSummary: summary,
                        );
                        if (context.mounted && order != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Bill ${order.id} placed ($summary) • Order sent!'),
                            ),
                          );
                          await ReceiptPreviewDialog.show(context, order);
                        }
                      },
                child: const Text('Finish Split Bill'),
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
    final isBar = store.activeSection == 'bar';
    const barGold = Color(0xFFFFC107);
    const barDarkGold = Color(0xFFB45309);
    const restRed = Color(0xFFC62828);
    final accentColor = isBar ? barDarkGold : restRed;
    final tables = store.allTables;
    final openOrder = store.openOrderForTable(store.activeTable);

    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${isBar ? 'Bar' : 'Food'} Order',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const Text(
                        'Bar & Dining unified tab',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (openOrder != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Move / Merge Table',
                        icon: const Icon(Icons.swap_horiz,
                            color: barDarkGold, size: 22),
                        onPressed: () =>
                            _openTransferTableDialog(context, store),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: barDarkGold, width: 1.5),
                      ),
                      child: DropdownButton<String>(
                        isDense: true,
                        value: tables.contains(store.activeTable)
                            ? store.activeTable
                            : tables.first,
                        underline: const SizedBox(),
                        dropdownColor: Colors.white,
                        items: tables
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t,
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: accentColor,
                                          fontWeight: FontWeight.w800)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) store.setTable(val);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1.5),

          // Running Open Table Banner if active table has an open tab
          if (openOrder != null)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: barDarkGold, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.table_restaurant,
                          size: 20, color: barDarkGold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Open Bill ${openOrder.id} • ₹${openOrder.total.toStringAsFixed(2)} sent',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () =>
                            ReceiptPreviewDialog.show(context, openOrder),
                        child: const Text('View Bill',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                        ),
                        onPressed: () async {
                          final settled = await store.settleOpenOrder(
                            openOrder.id,
                            paymentMethod: _paymentMethod,
                          );
                          if (context.mounted && settled != null) {
                            ReceiptPreviewDialog.show(context, settled);
                          }
                        },
                        child: const Text('Pay Now',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          Expanded(
            child: store.cart.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isBar
                                ? Icons.local_bar_outlined
                                : Icons.restaurant_outlined,
                            size: 56,
                            color: const Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isBar
                                ? 'Tap any drink on the left to add it to this bill'
                                : 'Tap any dish on the left to add it to this bill',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF374151),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: store.cart.length,
                    itemBuilder: (context, index) {
                      final item = store.cart[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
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
                                  Expanded(
                                    child: Text(
                                      item.displayName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '₹${(item.priceOverride * item.quantity).toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ],
                              ),
                              if (item.note.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    'Note: ${item.note}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: barDarkGold,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      InkWell(
                                        onTap: () => store.updateQuantityByKey(
                                            item.cartKey, -1),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFEE2E2),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: const Color(0xFFC62828),
                                                width: 1.5),
                                          ),
                                          child: const Icon(
                                            Icons.remove,
                                            size: 22,
                                            color: Color(0xFFC62828),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 2),
                                        child: Text(
                                          '${item.quantity}',
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => store.updateQuantityByKey(
                                            item.cartKey, 1),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: const Color(0xFF15803D),
                                                width: 1.5),
                                          ),
                                          child: const Icon(
                                            Icons.add,
                                            size: 22,
                                            color: Color(0xFF15803D),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    tooltip: 'Remove item',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 24,
                                      color: Color(0xFFC62828),
                                    ),
                                    onPressed: () => store
                                        .removeFromCartByKey(item.cartKey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
              ),
            ),
            child: Column(
              children: [
                // Guest CRM & Coupon selector
                InkWell(
                  onTap: () => _openGuestCouponDialog(context, store),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF94A3B8)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            store.selectedGuest != null
                                ? 'Guest: ${store.selectedGuest!.name}${store.appliedCoupon != null ? ' • ${store.appliedCoupon!.code}' : ''}'
                                : (store.appliedCoupon != null
                                    ? 'Discount Applied: ${store.appliedCoupon!.code}'
                                    : 'Add Guest Name or Discount Code >'),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: (store.selectedGuest != null ||
                                      store.appliedCoupon != null)
                                  ? barDarkGold
                                  : const Color(0xFF111827),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            size: 20, color: Color(0xFF111827)),
                      ],
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Items Total',
                        style: TextStyle(
                            color: Color(0xFF374151),
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    Text('₹${store.cartSubtotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ],
                ),
                if (store.cartDiscount > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Discount (${store.appliedCoupon?.code ?? ''})',
                        style: const TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 14,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '-₹${store.cartDiscount.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Color(0xFF15803D),
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
                if (store.cartAlcoholSubtotal > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bar Liquor (GST Exempt)',
                          style:
                              TextStyle(color: Color(0xFF374151), fontSize: 13)),
                      Text(
                          '₹${store.cartAlcoholSubtotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        store.cartAlcoholSubtotal > 0
                            ? 'Food & Mixers GST (5%)'
                            : 'GST Tax (5%)',
                        style: const TextStyle(
                            color: Color(0xFF374151), fontSize: 14)),
                    Text(
                        '₹${(store.cartCGST + store.cartSGST).toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: store.includeServiceCharge,
                          onChanged: (v) =>
                              store.toggleServiceCharge(v ?? false),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Text('Service Charge (5%)',
                            style: TextStyle(
                                color: Color(0xFF374151), fontSize: 14)),
                      ],
                    ),
                    Text('₹${store.cartServiceCharge.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total to Pay',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827))),
                    Text(
                      '₹${store.cartGrandTotal.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'UPI',
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('UPI', maxLines: 1, softWrap: false),
                        ),
                      ),
                      ButtonSegment(
                        value: 'Cash',
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Cash', maxLines: 1, softWrap: false),
                        ),
                      ),
                      ButtonSegment(
                        value: 'Card',
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Card', maxLines: 1, softWrap: false),
                        ),
                      ),
                    ],
                    selected: {_paymentMethod},
                    onSelectionChanged: (v) =>
                        setState(() => _paymentMethod = v.first),
                    style: ButtonStyle(
                      padding: WidgetStateProperty.all(
                        const EdgeInsets.symmetric(horizontal: 6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Row 1: Save to Table (Pay Later) + Split
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF92400E),
                          backgroundColor: const Color(0xFFFEF3C7),
                          side: const BorderSide(color: barDarkGold, width: 1.5),
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: store.cart.isEmpty
                            ? null
                            : () async {
                                final order = await store.processCheckout(
                                  paymentMethod: 'Open Tab',
                                  keepOpen: true,
                                );
                                if (!context.mounted) return;
                                if (order != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Saved to ${order.tableNumber} (${order.id}) & sent to counter!',
                                      ),
                                    ),
                                  );
                                }
                              },
                        child: Text(
                          'Save to ${store.activeTable}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                      ),
                      onPressed: store.cart.isEmpty
                          ? null
                          : () => _openSplitBillDialog(context, store),
                      child: const Text('Split'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Row 2: Pay & Print Bill
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isBar ? barGold : restRed,
                      foregroundColor:
                          isBar ? const Color(0xFF111827) : Colors.white,
                      minimumSize: const Size(0, 56),
                    ),
                    icon: const Icon(Icons.print, size: 22),
                    onPressed: store.cart.isEmpty
                        ? null
                        : () async {
                            final order = await store.processCheckout(
                              paymentMethod: _paymentMethod,
                            );
                            if (!context.mounted) return;
                            if (order != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Bill ${order.id} for ${order.tableNumber} paid & sent!',
                                  ),
                                ),
                              );
                              await ReceiptPreviewDialog.show(context, order);
                            } else if (store.lastSyncError != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(store.lastSyncError!),
                                  backgroundColor: const Color(0xFFC62828),
                                ),
                              );
                            }
                          },
                    label: const Text(
                      'Pay & Print Bill',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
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
