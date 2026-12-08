import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/ai_inventory_service.dart';
import '../services/firebase_service.dart';
import '../services/history_api_service.dart';
import '../services/offline_sync_service.dart';

class POSStore extends ChangeNotifier {
  final FirebaseService firebase = FirebaseService();
  final OfflineSyncService offlineSync = OfflineSyncService();
  final HistoryApiService historyApi = HistoryApiService();
  final _uuid = const Uuid();

  bool isInitialized = false;
  bool isSyncing = false;
  String? lastSyncError;
  int navIndex = 0;

  // Active section: 'bar' | 'restaurant'
  String activeSection = 'bar';

  // Auth / RBAC
  AppUser? currentUser;
  List<AppUser> staffAccounts = [
    const AppUser(
      id: 'u1',
      name: 'Owner / Admin',
      email: 'admin@varkalapark.in',
      role: UserRole.admin,
      pin: '1111',
    ),
    const AppUser(
      id: 'u2',
      name: 'Floor Manager',
      email: 'manager@varkalapark.in',
      role: UserRole.manager,
      pin: '2222',
    ),
    const AppUser(
      id: 'u3',
      name: 'Head Bartender',
      email: 'bar@varkalapark.in',
      role: UserRole.bartender,
      pin: '3333',
    ),
    const AppUser(
      id: 'u4',
      name: 'Restaurant / POS Cashier',
      email: 'cashier@varkalapark.in',
      role: UserRole.cashier,
      pin: '4444',
    ),
    const AppUser(
      id: 'u5',
      name: 'Floor Waiter',
      email: 'waiter@varkalapark.in',
      role: UserRole.waiter,
      pin: '5555',
    ),
    const AppUser(
      id: 'u6',
      name: 'Kitchen / Bar Display',
      email: 'kitchen@varkalapark.in',
      role: UserRole.kitchen,
      pin: '6666',
    ),
  ];

  StoreProfile storeProfile = StoreProfile();

  // Catalog & Filters
  List<Product> _products = [];

  List<String> barCategories = [
    'All',
    'Spirits',
    'Beers',
    'Cocktails',
    'Mixers & Snacks',
  ];

  List<String> restaurantCategories = [
    'All',
    'Kerala Specials',
    'Biryani & Rice',
    'Tandoor & Starters',
    'Curries',
    'Breads & Porotta',
    'Desserts & Shakes',
  ];

  String _selectedBarCategory = 'All';
  String _selectedRestaurantCategory = 'All';
  String _searchQuery = '';
  String restaurantDietaryFilter = 'All'; // 'All' | 'Veg' | 'Non-Veg'

  // Tables
  List<String> barTables = [
    'BAR-1', 'BAR-2', 'BAR-3', 'Lounge L1', 'Lounge L2', 'Lounge L3', 'Poolside P1', 'Poolside P2'
  ];

  List<String> restaurantTables = [
    'Table D1', 'Table D2', 'Table D3', 'Table D4', 'Family AC 1', 'Family AC 2',
    'Rooftop R1', 'Rooftop R2', 'Room 101', 'Room 102', 'Room 105', 'Room 201', 'Takeaway 1'
  ];

  String _activeTable = 'BAR-1';
  String roomNumber = '';
  bool happyHourActive = false;

  // Cart, CRM & Promo
  final List<CartItem> _cart = [];
  bool includeServiceCharge = false;
  CustomerProfile? selectedGuest;
  PromoCoupon? appliedCoupon;

  // KOTs, Orders, Notifications, CRM, Stock/Vendors, Expenses
  List<KOTTicket> _kots = [];
  List<BillOrder> _orders = [];
  List<AppNotification> _notifications = [];
  List<CustomerProfile> _customers = [];
  List<PromoCoupon> _coupons = [];
  List<TableReservation> _reservations = [];
  List<RawMaterial> _rawMaterials = [];
  List<Vendor> _vendors = [];
  List<PurchaseOrder> _purchaseOrders = [];
  List<DailyExpenseItem> _expenses = [];

  StreamSubscription<List<Product>>? _prodSub;
  StreamSubscription<List<KOTTicket>>? _kotSub;
  StreamSubscription<List<BillOrder>>? _ordersSub;

  List<Product> get allProducts => _products;
  List<CartItem> get cart => _cart;
  List<KOTTicket> get kots => _kots;
  int get activeKotsCount => _kots
      .where((k) =>
          k.status != KOTStatus.served && k.status != KOTStatus.cancelled)
      .length;
  List<BillOrder> get orders => _orders;
  List<BillOrder> get openOrders => _orders.where((o) => o.isOpen).toList();
  List<BillOrder> get settledOrders => _orders.where((o) => !o.isOpen).toList();
  List<AppNotification> get notifications => _notifications;
  List<CustomerProfile> get customers => _customers;
  List<PromoCoupon> get coupons => _coupons;
  List<TableReservation> get reservations => _reservations;
  List<RawMaterial> get rawMaterials => _rawMaterials;
  List<Vendor> get vendors => _vendors;
  List<PurchaseOrder> get purchaseOrders => _purchaseOrders;
  List<DailyExpenseItem> get expenses => _expenses;
  int get unreadNotifications => _notifications.where((n) => !n.isRead).length;

  List<String> get currentTables =>
      activeSection == 'bar' ? barTables : restaurantTables;

  List<String> get allTables => [...barTables, ...restaurantTables];

  BillOrder? openOrderForTable(String table) {
    final matches = _orders.where((o) => o.isOpen && o.tableNumber == table);
    return matches.isEmpty ? null : matches.first;
  }

  String get activeTable => _activeTable;

  List<String> get currentCategories =>
      activeSection == 'bar' ? barCategories : restaurantCategories;

  String get selectedCategory =>
      activeSection == 'bar' ? _selectedBarCategory : _selectedRestaurantCategory;

  // Products filtered by Section (Bar vs Restaurant), Category, Search, & Dietary
  List<Product> get products {
    var list = _products.where((p) => p.section == activeSection).toList();

    final cat = selectedCategory;
    if (cat != 'All') {
      list = list.where((p) => p.category == cat).toList();
    }

    if (activeSection == 'restaurant' && restaurantDietaryFilter != 'All') {
      if (restaurantDietaryFilter == 'Veg') {
        list = list.where((p) => p.isVeg).toList();
      } else if (restaurantDietaryFilter == 'Non-Veg') {
        list = list.where((p) => !p.isVeg).toList();
      }
    }

    if (_searchQuery.isNotEmpty) {
      list = list
          .where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
    return list;
  }

  List<ReorderSuggestion> get aiReorderSuggestions =>
      AIInventoryService.generateReorderSuggestions(_products, _orders);

  double _r2(double v) => (v * 100).roundToDouble() / 100.0;

  bool _isAlcoholItemMap(Map<String, dynamic> m) {
    if (m['isAlcohol'] == true) return true;
    return m['section'] == 'bar' &&
        m['type'] == 'bar' &&
        (m['category'] == 'Spirits' ||
            m['category'] == 'Beers' ||
            m['category'] == 'Cocktails');
  }

  bool _isBarRevenueItem(Map<String, dynamic> m, String fallbackSection) {
    final sec = m['section']?.toString();
    if (sec == 'bar' || sec == 'restaurant') return sec == 'bar';
    final typ = m['type']?.toString();
    if (typ == 'bar') return true;
    if (typ == 'kitchen') return false;
    final name = (m['name']?.toString() ?? '').toLowerCase();
    for (final p in _products) {
      final pName = p.name.toLowerCase();
      if (name == pName || name.startsWith('$pName (')) {
        return p.section == 'bar';
      }
    }
    return fallbackSection == 'bar';
  }

  ({double barTotal, double kitchenTotal}) computeSectionRevenue(
      BillOrder order) {
    double barRaw = 0.0;
    double restRaw = 0.0;
    for (final item in order.items) {
      final line = (((item['price'] as num?)?.toDouble() ?? 0.0) *
          ((item['quantity'] as num?)?.toInt() ?? 1));
      if (_isBarRevenueItem(item, order.section)) {
        barRaw += line;
      } else {
        restRaw += line;
      }
    }
    final rawSum = barRaw + restRaw;
    if (rawSum <= 0) {
      return order.section == 'bar'
          ? (barTotal: order.total, kitchenTotal: 0.0)
          : (barTotal: 0.0, kitchenTotal: order.total);
    }
    final barShare = _r2(order.total * (barRaw / rawSum));
    final restShare = _r2(order.total - barShare);
    return (barTotal: barShare, kitchenTotal: restShare);
  }

  ({double cgst, double sgst, double total}) _computeOrderTotals({
    required double subtotal,
    required double alcoholSubtotal,
    required double discount,
    required double serviceCharge,
  }) {
    final netTotal = _r2((subtotal - discount).clamp(0.0, double.infinity));
    final foodShare = subtotal <= 0
        ? 0.0
        : ((subtotal - alcoholSubtotal).clamp(0.0, subtotal) / subtotal);
    final gstBase = _r2(netTotal * foodShare);
    final cgst = _r2(gstBase * 0.025);
    final sgst = _r2(gstBase * 0.025);
    final total = _r2(netTotal + cgst + sgst + serviceCharge);
    return (cgst: cgst, sgst: sgst, total: total);
  }

  double get cartSubtotal => _r2(_cart.fold(
      0.0, (sum, item) => sum + (item.priceOverride * item.quantity)));
  double get cartAlcoholSubtotal => _r2(_cart
      .where((i) => i.isAlcoholTaxExempt)
      .fold(0.0, (sum, item) => sum + (item.priceOverride * item.quantity)));
  double get cartDiscount =>
      _r2(appliedCoupon?.calculateDiscount(cartSubtotal) ?? 0.0);
  double get cartTaxable =>
      _r2((cartSubtotal - cartDiscount).clamp(0.0, double.infinity));
  double get cartCGST => _computeOrderTotals(
        subtotal: cartSubtotal,
        alcoholSubtotal: cartAlcoholSubtotal,
        discount: cartDiscount,
        serviceCharge: cartServiceCharge,
      ).cgst;
  double get cartSGST => _computeOrderTotals(
        subtotal: cartSubtotal,
        alcoholSubtotal: cartAlcoholSubtotal,
        discount: cartDiscount,
        serviceCharge: cartServiceCharge,
      ).sgst;
  double get cartServiceCharge =>
      includeServiceCharge ? _r2(cartTaxable * 0.05) : 0.0;
  double get cartGrandTotal => _computeOrderTotals(
        subtotal: cartSubtotal,
        alcoholSubtotal: cartAlcoholSubtotal,
        discount: cartDiscount,
        serviceCharge: cartServiceCharge,
      ).total;

  double get todayRevenue {
    final now = DateTime.now();
    return _orders
        .where((o) =>
            o.createdAt.year == now.year &&
            o.createdAt.month == now.month &&
            o.createdAt.day == now.day)
        .fold(0.0, (sum, o) => sum + o.total);
  }

  // Daily Ledger metrics matching the Hotel Varkala Park accounts sheet
  DailySettlementSheet get dailySettlement {
    double imfl = 0.0;
    double food = 0.0;
    double soda = 0.0;
    double nuts = 0.0;
    double card = 0.0;
    double gpay = 0.0;

    for (final o in _orders) {
      for (final item in o.items) {
        final double itemTotal =
            ((item['price'] as num?)?.toDouble() ?? 0.0) *
            ((item['quantity'] as num?)?.toInt() ?? 1);
        final String name = (item['name'] ?? '').toString().toLowerCase();
        final String type = (item['type'] ?? '').toString();

        if (name.contains('soda') || name.contains('cola') || name.contains('water')) {
          soda += itemTotal;
        } else if (name.contains('cashew') || name.contains('peanut') || name.contains('nuts')) {
          nuts += itemTotal;
        } else if (type == 'kitchen' || name.contains('tikka') || name.contains('biryani') || name.contains('porotta') || name.contains('curry') || name.contains('fry')) {
          food += itemTotal;
        } else {
          imfl += itemTotal;
        }
      }

      if (o.paymentMethod.contains('Card')) {
        card += o.total;
      } else if (o.paymentMethod.contains('UPI')) {
        gpay += o.total;
      }
    }

    // Default seed baseline if freshly opened
    final defaultExpenses = [
      DailyExpenseItem(title: 'Food Sale Cash to JMD', voucherNo: 'V No 1326', amount: 15002.00),
      DailyExpenseItem(title: 'Plastic Waste Disposing charge', voucherNo: 'V No 1327', amount: 250.00),
      DailyExpenseItem(title: 'Provision Bill (Kitchen spices & veggies)', voucherNo: 'V No 1328', amount: 310.00),
      DailyExpenseItem(title: 'First Aid Medicine', voucherNo: 'V No 1329', amount: 106.00),
      DailyExpenseItem(title: 'Soda Signature Bill No 3173', voucherNo: 'V No 1330', amount: 6720.00),
      DailyExpenseItem(title: 'Petrol for Scooty', voucherNo: 'V No 1331', amount: 300.00),
      DailyExpenseItem(title: 'Over time To Mr Kishore', voucherNo: 'V No 1332', amount: 566.00),
      DailyExpenseItem(title: 'Salary Advance To Mr Habibur rehman', voucherNo: 'V No 1333', amount: 6000.00),
      DailyExpenseItem(title: 'Salary Advance To Mr Imran hussian', voucherNo: 'V No 1334', amount: 4000.00),
      DailyExpenseItem(title: 'Salary Advance To Mr Anil', voucherNo: 'V No 1335', amount: 3000.00),
    ];

    return DailySettlementSheet(
      date: DateTime.now(),
      openingBalance: 149072.50,
      imflSales: imfl > 0 ? imfl : 311040.00,
      foodSales: food > 0 ? food : 15002.00,
      sodaSoftDrinksSales: soda > 0 ? soda : 5980.00,
      nutsSales: nuts > 0 ? nuts : 3900.00,
      advanceRoomRent: 3885.00,
      cardReceived: card > 0 ? card : 75775.00,
      gpayReceived: gpay > 0 ? gpay : 73990.00,
      pinLabReceived: 610.00,
      bijliPayReceived: 0.00,
      complimentaryNC: 145.00,
      expenses: _expenses.isNotEmpty ? _expenses : defaultExpenses,
    );
  }

  Future<void> initialize() async {
    if (isInitialized) return;

    await offlineSync.init();

    await firebase.init(
      onForegroundMessage: (title, body) {
        addNotification(title, body, 'kot');
      },
    );

    // Load cached data
    storeProfile = offlineSync.loadStoreProfile();
    final defaultsStaff = staffAccounts;
    final savedStaff = offlineSync.loadStaff();
    if (savedStaff.isNotEmpty) {
      final mergedStaff = List<AppUser>.from(savedStaff);
      for (final d in defaultsStaff) {
        if (!mergedStaff.any((u) => u.id == d.id)) {
          mergedStaff.add(d);
        }
      }
      staffAccounts = mergedStaff;
      if (mergedStaff.length != savedStaff.length) {
        await offlineSync.saveStaff(staffAccounts);
      }
    } else {
      await offlineSync.saveStaff(staffAccounts);
    }

    barTables = offlineSync.loadStringList('bar_tables') ?? barTables;
    restaurantTables =
        offlineSync.loadStringList('restaurant_tables') ?? restaurantTables;
    barCategories =
        offlineSync.loadStringList('bar_categories') ?? barCategories;
    restaurantCategories =
        offlineSync.loadStringList('restaurant_categories') ??
            restaurantCategories;

    _products = offlineSync.loadProducts();
    final defaultsProducts = _defaultProducts();
    if (_products.length < 45 || !_products.any((p) => p.id == '50')) {
      _products = defaultsProducts;
      await offlineSync.saveProducts(_products);
    } else {
      bool addedCombos = false;
      for (final dp in defaultsProducts) {
        if (!_products.any((p) => p.id == dp.id)) {
          _products.add(dp);
          addedCombos = true;
        }
      }
      if (addedCombos) {
        await offlineSync.saveProducts(_products);
      }
    }
    _orders = offlineSync.loadOrders();
    _kots = offlineSync.loadKOTs();
    _notifications = offlineSync.loadNotifications();
    currentUser = offlineSync.loadCurrentUser();

    // Sync full permanent bill & KOT history with host SQLite DB
    await _syncWithHostHistory();

    _customers = offlineSync.loadCustomers();
    if (_customers.isEmpty) {
      _customers = _defaultCustomers();
      await offlineSync.saveCustomers(_customers);
    }
    _coupons = offlineSync.loadCoupons();
    if (_coupons.isEmpty) {
      _coupons = _defaultCoupons();
      await offlineSync.saveCoupons(_coupons);
    }
    _reservations = offlineSync.loadReservations();
    if (_reservations.isEmpty) {
      _reservations = _defaultReservations();
      await offlineSync.saveReservations(_reservations);
    }
    _rawMaterials = offlineSync.loadRawMaterials();
    if (_rawMaterials.isEmpty) {
      _rawMaterials = _defaultRawMaterials();
      await offlineSync.saveRawMaterials(_rawMaterials);
    }
    _vendors = offlineSync.loadVendors();
    if (_vendors.isEmpty) {
      _vendors = _defaultVendors();
      await offlineSync.saveVendors(_vendors);
    }
    _purchaseOrders = offlineSync.loadPurchaseOrders();
    _expenses = offlineSync.loadExpenses();
    if (_expenses.isEmpty) {
      _expenses = _defaultExpenses();
      await offlineSync.saveExpenses(_expenses);
    }

    if (firebase.isConnected) {
      await firebase.seedProductsIfEmpty(_products);
      _prodSub = firebase.productsStream()?.listen((remoteProducts) {
        if (remoteProducts.isNotEmpty) {
          _products = remoteProducts;
          offlineSync.saveProducts(_products);
          notifyListeners();
        }
      });
      _kotSub = firebase.kotsStream()?.listen((remoteKots) {
        _kots = remoteKots;
        for (final k in _kots) {
          offlineSync.saveKOT(k);
        }
        notifyListeners();
      });
      _ordersSub = firebase.ordersStream()?.listen((remoteOrders) {
        final merged = <String, BillOrder>{
          for (final o in _orders) o.id: o,
        };
        for (final r in remoteOrders) {
          merged[r.id] = r;
          offlineSync.saveOrder(r);
        }
        _orders = merged.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      });
    }

    isInitialized = true;
    notifyListeners();
  }

  Future<void> _syncWithHostHistory() async {
    final serverOrders = await historyApi.fetchOrders();
    if (serverOrders != null) {
      final serverIds = serverOrders.map((e) => e.id).toSet();
      final merged = <String, BillOrder>{
        for (final o in serverOrders) o.id: o,
      };
      final toUpload = <BillOrder>[];
      for (final local in _orders) {
        final remote = merged[local.id];
        if (remote == null) {
          merged[local.id] = local;
          toUpload.add(local);
        } else if ((!local.isOpen && remote.isOpen) ||
            local.items.length > remote.items.length) {
          merged[local.id] = local;
          toUpload.add(local);
        }
      }
      _orders = merged.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      for (final o in _orders) {
        await offlineSync.saveOrder(o);
      }
      if (toUpload.isNotEmpty) {
        await historyApi.upsertOrdersBulk(toUpload);
      } else if (serverIds.length != _orders.length) {
        await historyApi.upsertOrdersBulk(_orders);
      }
    } else if (_orders.isNotEmpty) {
      await historyApi.upsertOrdersBulk(_orders);
    }

    final serverKots = await historyApi.fetchKOTs();
    if (serverKots != null) {
      final mergedKots = <String, KOTTicket>{
        for (final k in serverKots) k.id: k,
      };
      final kotsToUpload = <KOTTicket>[];
      for (final local in _kots) {
        if (!mergedKots.containsKey(local.id)) {
          mergedKots[local.id] = local;
          kotsToUpload.add(local);
        }
      }
      _kots = mergedKots.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      for (final k in _kots) {
        await offlineSync.saveKOT(k);
      }
      if (kotsToUpload.isNotEmpty) {
        await historyApi.upsertKOTsBulk(kotsToUpload);
      }
    } else if (_kots.isNotEmpty) {
      await historyApi.upsertKOTsBulk(_kots);
    }
  }

  Future<void> refreshBillHistory() async {
    await _syncWithHostHistory();
    notifyListeners();
  }

  @override
  void dispose() {
    _prodSub?.cancel();
    _kotSub?.cancel();
    _ordersSub?.cancel();
    super.dispose();
  }

  // Section & Nav Switchers
  void setActiveSection(String section) {
    activeSection = section;
    _searchQuery = '';
    notifyListeners();
  }

  void setNavIndex(int idx) {
    navIndex = idx;
    notifyListeners();
  }

  void setCategory(String category) {
    if (activeSection == 'bar') {
      _selectedBarCategory = category;
    } else {
      _selectedRestaurantCategory = category;
    }
    notifyListeners();
  }

  void setRestaurantDietaryFilter(String filter) {
    restaurantDietaryFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setTable(String table) {
    _activeTable = table;
    if (table.startsWith('Room')) {
      roomNumber = table;
    }
    notifyListeners();
  }

  void toggleHappyHour(bool val) {
    happyHourActive = val;
    notifyListeners();
  }

  double effectivePriceForProduct(Product product) {
    if (happyHourActive &&
        product.section == 'bar' &&
        product.type == 'bar' &&
        (product.category == 'Spirits' ||
            product.category == 'Beers' ||
            product.category == 'Cocktails')) {
      return (product.price * 0.8).roundToDouble();
    }
    return product.price;
  }

  void toggleServiceCharge(bool val) {
    includeServiceCharge = val;
    notifyListeners();
  }

  // Auth Methods
  Future<bool> loginWithPin(String pin) async {
    final match = staffAccounts.where((u) => u.pin == pin).toList();
    if (match.isEmpty) return false;
    currentUser = match.first;
    _cart.clear();
    appliedCoupon = null;
    selectedGuest = null;
    includeServiceCharge = false;
    navIndex = currentUser!.role == UserRole.kitchen ? 3 : 0;
    await offlineSync.saveCurrentUser(currentUser);
    notifyListeners();
    return true;
  }

  Future<String?> loginWithEmail(String email, String password) async {
    if (firebase.isConnected) {
      try {
        final fbUser = await firebase.signInWithEmail(email, password);
        if (fbUser != null) {
          currentUser = AppUser(
            id: fbUser.uid,
            name: fbUser.displayName ?? email.split('@').first,
            email: fbUser.email ?? email,
            role: email.contains('admin')
                ? UserRole.admin
                : email.contains('manager')
                    ? UserRole.manager
                    : UserRole.bartender,
            pin: '0000',
          );
          navIndex = 0;
          await offlineSync.saveCurrentUser(currentUser);
          notifyListeners();
          return null;
        }
      } catch (e) {
        return e.toString();
      }
    }
    final match = staffAccounts
        .where((u) => u.email.toLowerCase() == email.toLowerCase())
        .toList();
    if (match.isNotEmpty && password.isNotEmpty) {
      currentUser = match.first;
      navIndex = 0;
      await offlineSync.saveCurrentUser(currentUser);
      notifyListeners();
      return null;
    }
    return 'Invalid credentials. Try PIN login or configure Firebase Auth.';
  }

  Future<void> logout() async {
    await firebase.signOut();
    currentUser = null;
    _cart.clear();
    appliedCoupon = null;
    selectedGuest = null;
    includeServiceCharge = false;
    await offlineSync.saveCurrentUser(null);
    notifyListeners();
  }

  // Cart & Promo operations
  void addToCart(
    Product product, {
    String note = '',
    String selectedOption = '',
    double? priceOverride,
  }) {
    final effectiveBase = priceOverride ?? effectivePriceForProduct(product);
    final happyNote = (happyHourActive &&
            priceOverride == null &&
            effectiveBase < product.price)
        ? (note.isEmpty ? 'Happy Hour 20% Off' : '$note • Happy Hour')
        : note;
    final target = CartItem(
      product: product,
      note: happyNote,
      selectedOption: selectedOption,
      priceOverride: effectiveBase,
    );
    final index = _cart.indexWhere((item) => item.cartKey == target.cartKey);
    if (index >= 0) {
      _cart[index].quantity++;
    } else {
      _cart.add(target);
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int delta) {
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index >= 0) {
      _cart[index].quantity += delta;
      if (_cart[index].quantity <= 0) {
        _cart.removeAt(index);
      }
      if (_cart.isEmpty) {
        appliedCoupon = null;
      }
      notifyListeners();
    }
  }

  void updateQuantityByKey(String cartKey, int delta) {
    final index = _cart.indexWhere((item) => item.cartKey == cartKey);
    if (index >= 0) {
      _cart[index].quantity += delta;
      if (_cart[index].quantity <= 0) {
        _cart.removeAt(index);
      }
      if (_cart.isEmpty) {
        appliedCoupon = null;
      }
      notifyListeners();
    }
  }

  void updateCartItemNote(String cartKey, String note) {
    final index = _cart.indexWhere((item) => item.cartKey == cartKey);
    if (index >= 0) {
      _cart[index].note = note;
      notifyListeners();
    }
  }

  void removeFromCart(String productId) {
    _cart.removeWhere((item) => item.product.id == productId);
    if (_cart.isEmpty) {
      appliedCoupon = null;
    }
    notifyListeners();
  }

  void removeFromCartByKey(String cartKey) {
    _cart.removeWhere((item) => item.cartKey == cartKey);
    if (_cart.isEmpty) {
      appliedCoupon = null;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    appliedCoupon = null;
    selectedGuest = null;
    notifyListeners();
  }

  void setSelectedGuest(CustomerProfile? guest) {
    selectedGuest = guest;
    notifyListeners();
  }

  String? applyCouponCode(String code) {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) {
      appliedCoupon = null;
      notifyListeners();
      return null;
    }
    if (_cart.isEmpty) {
      return 'Add at least 1 item to apply a discount code.';
    }
    final matches =
        _coupons.where((c) => c.code.toUpperCase() == clean && c.isActive);
    if (matches.isEmpty) {
      return 'Invalid or inactive coupon code.';
    }
    final coupon = matches.first;
    if (coupon.type == 'percent' && (coupon.value <= 0 || coupon.value > 100)) {
      return 'Invalid percentage discount (> 100%).';
    }
    if (cartSubtotal < coupon.minOrder) {
      return 'Minimum order ₹${coupon.minOrder.toStringAsFixed(0)} required for $clean.';
    }
    appliedCoupon = coupon;
    notifyListeners();
    return null;
  }

  void clearCoupon() {
    appliedCoupon = null;
    notifyListeners();
  }

  Future<BillOrder?> processCheckout({
    required String paymentMethod,
    String splitSummary = 'Full Bill',
    bool keepOpen = false,
  }) async {
    if (_cart.isEmpty) return null;

    lastSyncError = null;
    final tableUsed = activeTable;
    final existingOpen = keepOpen ? openOrderForTable(tableUsed) : null;
    final prefix = activeSection == 'bar' ? 'BAR' : 'RES';
    final orderId =
        existingOpen?.id ?? '$prefix-${_uuid.v4().substring(0, 5).toUpperCase()}';
    final now = DateTime.now();

    final List<KOTItem> barItems = [];
    final List<KOTItem> kitchenItems = [];
    final List<Product> updatedProductsList = List<Product>.from(_products);
    final List<Product> modifiedProducts = [];
    final List<AppNotification> pendingAlerts = [];

    for (final item in _cart) {
      final idx =
          updatedProductsList.indexWhere((p) => p.id == item.product.id);
      if (idx >= 0) {
        final prod = updatedProductsList[idx];
        final pourUnit = item.effectiveDeductionPerUnit;
        final deduction = item.quantity * pourUnit;
        final nextStock = (prod.stockLeft - deduction).clamp(0, 999999);
        final updated = prod.copyWith(
          stockLeft: nextStock,
          totalSoldUnits: prod.totalSoldUnits + item.quantity,
        );
        updatedProductsList[idx] = updated;
        modifiedProducts.add(updated);

        if (updated.isLowStock) {
          pendingAlerts.add(
            AppNotification(
              id: _uuid.v4(),
              title: 'Low Stock Alert: ${updated.name}',
              body:
                  'Remaining: ${updated.stockLeft} ${updated.unit} (${(updated.stockRatio * 100).toStringAsFixed(0)}%). Reorder recommended.',
              type: 'low_stock',
              createdAt: now,
            ),
          );
        }
      }

      final pourUnit = item.effectiveDeductionPerUnit;
      final noteSuffix = item.note.isNotEmpty ? ' • Note: ${item.note}' : '';
      final kotItem = KOTItem(
        name: item.displayName,
        quantity: item.quantity,
        unitNote: (item.product.unit == 'ml'
                ? '${item.quantity * pourUnit}ml'
                : '${item.quantity}x') +
            noteSuffix,
      );
      if (item.product.type == 'bar') {
        barItems.add(kotItem);
      } else {
        kitchenItems.add(kotItem);
      }
    }

    final List<KOTTicket> generatedKots = [];
    if (barItems.isNotEmpty) {
      generatedKots.add(
        KOTTicket(
          id: 'KOT-B-${_uuid.v4().substring(0, 4).toUpperCase()}',
          orderId: orderId,
          tableNumber: tableUsed,
          destination: 'BAR',
          items: barItems,
          createdAt: now,
        ),
      );
    }
    if (kitchenItems.isNotEmpty) {
      generatedKots.add(
        KOTTicket(
          id: 'KOT-K-${_uuid.v4().substring(0, 4).toUpperCase()}',
          orderId: orderId,
          tableNumber: tableUsed,
          destination: 'KITCHEN',
          items: kitchenItems,
          createdAt: now,
        ),
      );
    }

    final mergedItems = [
      if (existingOpen != null) ...existingOpen.items,
      ..._cart.map((e) => e.toMap()),
    ];
    final double combinedSub = _r2(mergedItems.fold(
      0.0,
      (sum, i) =>
          sum +
          (((i['price'] as num?)?.toDouble() ?? 0.0) *
              ((i['quantity'] as num?)?.toInt() ?? 1)),
    ));
    final double combinedAlcoholSub = _r2(mergedItems
        .where(_isAlcoholItemMap)
        .fold(
          0.0,
          (sum, i) =>
              sum +
              (((i['price'] as num?)?.toDouble() ?? 0.0) *
                  ((i['quantity'] as num?)?.toInt() ?? 1)),
        ));
    final double discountAmt =
        _r2((existingOpen?.discount ?? 0.0) + cartDiscount);
    final String couponStr =
        appliedCoupon?.code ?? existingOpen?.couponCode ?? '';
    final double newBatchSvc = includeServiceCharge
        ? _r2((cartSubtotal - cartDiscount).clamp(0.0, double.infinity) * 0.05)
        : 0.0;
    final double svc =
        _r2((existingOpen?.serviceCharge ?? 0.0) + newBatchSvc);
    final taxResult = _computeOrderTotals(
      subtotal: combinedSub,
      alcoholSubtotal: combinedAlcoholSub,
      discount: discountAmt,
      serviceCharge: svc,
    );

    final order = BillOrder(
      id: orderId,
      section: existingOpen?.section ??
          (barItems.isNotEmpty && kitchenItems.isEmpty
              ? 'bar'
              : (kitchenItems.isNotEmpty && barItems.isEmpty
                  ? 'restaurant'
                  : activeSection)),
      tableNumber: tableUsed,
      roomNumber: roomNumber,
      items: mergedItems,
      subtotal: combinedSub,
      discount: discountAmt,
      couponCode: couponStr,
      cgst: taxResult.cgst,
      sgst: taxResult.sgst,
      serviceCharge: svc,
      total: taxResult.total,
      paymentMethod: keepOpen ? 'Open Tab' : paymentMethod,
      splitSummary: keepOpen ? 'Running Table' : splitSummary,
      cashierName: currentUser?.name ?? 'Staff',
      guestName: selectedGuest?.name ?? existingOpen?.guestName ?? '',
      guestPhone: selectedGuest?.phone ?? existingOpen?.guestPhone ?? '',
      status: keepOpen ? 'open' : 'paid',
      createdAt: existingOpen?.createdAt ?? now,
      syncedToFirebase: firebase.isConnected,
    );

    if (firebase.isConnected) {
      try {
        await firebase.syncCheckout(
          order: order,
          kots: generatedKots,
          updatedProducts: modifiedProducts,
        );
        order.syncedToFirebase = true;
      } catch (e) {
        lastSyncError = 'Immediate cloud sync failed: $e';
        notifyListeners();
        return null;
      }
    }

    _products = updatedProductsList;
    await offlineSync.saveProducts(_products);
    await offlineSync.saveOrder(order);
    await historyApi.upsertOrder(order);

    final existingIdx = _orders.indexWhere((o) => o.id == order.id);
    if (existingIdx >= 0) {
      _orders[existingIdx] = order;
    } else {
      _orders.insert(0, order);
    }

    for (final k in generatedKots) {
      await offlineSync.saveKOT(k);
      await historyApi.upsertKOT(k);
      _kots.insert(0, k);
    }

    for (final alert in pendingAlerts) {
      _notifications.insert(0, alert);
      await offlineSync.saveNotification(alert);
    }

    // Award guest CRM loyalty points when settling a paid bill
    if (!keepOpen && selectedGuest != null) {
      await _recordGuestVisit(selectedGuest!, order.total);
    }

    _cart.clear();
    appliedCoupon = null;
    selectedGuest = null;
    includeServiceCharge = false;
    notifyListeners();
    return order;
  }

  Future<BillOrder?> settleOpenOrder(
    String orderId, {
    required String paymentMethod,
    String splitSummary = 'Full Bill',
    PromoCoupon? extraCoupon,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return null;

    final existing = _orders[idx];
    final extraDisc =
        _r2(extraCoupon?.calculateDiscount(existing.subtotal) ?? 0.0);
    final totalDisc = _r2(
        (existing.discount + extraDisc).clamp(0.0, existing.subtotal));
    final taxResult = _computeOrderTotals(
      subtotal: existing.subtotal,
      alcoholSubtotal: existing.alcoholSubtotal,
      discount: totalDisc,
      serviceCharge: existing.serviceCharge,
    );

    final settled = BillOrder(
      id: existing.id,
      section: existing.section,
      tableNumber: existing.tableNumber,
      roomNumber: existing.roomNumber,
      items: existing.items,
      subtotal: existing.subtotal,
      discount: totalDisc,
      couponCode: extraCoupon?.code ?? existing.couponCode,
      cgst: taxResult.cgst,
      sgst: taxResult.sgst,
      serviceCharge: existing.serviceCharge,
      total: taxResult.total,
      paymentMethod: paymentMethod,
      splitSummary: splitSummary,
      cashierName: currentUser?.name ?? existing.cashierName,
      guestName: existing.guestName,
      guestPhone: existing.guestPhone,
      status: 'paid',
      createdAt: existing.createdAt,
      syncedToFirebase: firebase.isConnected,
    );

    if (firebase.isConnected) {
      try {
        await firebase.syncCheckout(
          order: settled,
          kots: const [],
          updatedProducts: const [],
        );
      } catch (e) {
        lastSyncError = 'Cloud settle sync failed: $e';
        notifyListeners();
        return null;
      }
    }

    _orders[idx] = settled;
    await offlineSync.saveOrder(settled);
    await historyApi.upsertOrder(settled);
    if (settled.guestPhone.isNotEmpty) {
      final gIdx = _customers.indexWhere((c) => c.phone == settled.guestPhone);
      if (gIdx >= 0) {
        await _recordGuestVisit(_customers[gIdx], settled.total);
      }
    }
    notifyListeners();
    return settled;
  }

  Future<void> transferTable(String fromTable, String toTable) async {
    if (fromTable == toTable) return;
    final fromIdx =
        _orders.indexWhere((o) => o.isOpen && o.tableNumber == fromTable);
    if (fromIdx < 0) return;

    final fromOrder = _orders[fromIdx];
    final toIdx =
        _orders.indexWhere((o) => o.isOpen && o.tableNumber == toTable);
    late final BillOrder? updatedTarget;
    final List<KOTTicket> updatedKots = [];

    if (toIdx >= 0) {
      // Merge into target open table
      final toOrder = _orders[toIdx];
      final mergedItems = [...toOrder.items, ...fromOrder.items];
      final sub = _r2(toOrder.subtotal + fromOrder.subtotal);
      final alcSub =
          _r2(toOrder.alcoholSubtotal + fromOrder.alcoholSubtotal);
      final disc = _r2(toOrder.discount + fromOrder.discount);
      final svc = _r2(toOrder.serviceCharge + fromOrder.serviceCharge);
      final taxResult = _computeOrderTotals(
        subtotal: sub,
        alcoholSubtotal: alcSub,
        discount: disc,
        serviceCharge: svc,
      );
      final merged = BillOrder(
        id: toOrder.id,
        section: toOrder.section,
        tableNumber: toTable,
        items: mergedItems,
        subtotal: sub,
        discount: disc,
        couponCode: toOrder.couponCode.isNotEmpty
            ? toOrder.couponCode
            : fromOrder.couponCode,
        cgst: taxResult.cgst,
        sgst: taxResult.sgst,
        serviceCharge: svc,
        total: taxResult.total,
        paymentMethod: 'Open Tab',
        splitSummary: 'Merged ($fromTable -> $toTable)',
        cashierName: currentUser?.name ?? toOrder.cashierName,
        guestName: toOrder.guestName.isNotEmpty
            ? toOrder.guestName
            : fromOrder.guestName,
        guestPhone: toOrder.guestPhone.isNotEmpty
            ? toOrder.guestPhone
            : fromOrder.guestPhone,
        status: 'open',
        createdAt: toOrder.createdAt,
      );
      _orders[toIdx] = merged;
      updatedTarget = merged;
      _orders.removeAt(fromIdx);
    } else {
      final moved = BillOrder(
        id: fromOrder.id,
        section: fromOrder.section,
        tableNumber: toTable,
        items: fromOrder.items,
        subtotal: fromOrder.subtotal,
        discount: fromOrder.discount,
        couponCode: fromOrder.couponCode,
        cgst: fromOrder.cgst,
        sgst: fromOrder.sgst,
        serviceCharge: fromOrder.serviceCharge,
        total: fromOrder.total,
        paymentMethod: fromOrder.paymentMethod,
        splitSummary: fromOrder.splitSummary,
        cashierName: fromOrder.cashierName,
        guestName: fromOrder.guestName,
        guestPhone: fromOrder.guestPhone,
        status: 'open',
        createdAt: fromOrder.createdAt,
      );
      _orders[fromIdx] = moved;
      updatedTarget = moved;
    }

    for (var i = 0; i < _kots.length; i++) {
      if (_kots[i].orderId == fromOrder.id) {
        final k = _kots[i];
        _kots[i] = KOTTicket(
          id: k.id,
          orderId: updatedTarget.id,
          tableNumber: toTable,
          destination: k.destination,
          items: k.items,
          status: k.status,
          createdAt: k.createdAt,
        );
        updatedKots.add(_kots[i]);
      }
    }

    // Update active table & notify synchronously so CartSection refreshes at once
    setTable(toTable);

    await offlineSync.saveOrder(updatedTarget);
    await historyApi.upsertOrder(updatedTarget);
    if (toIdx >= 0) {
      await offlineSync.deleteOrder(fromOrder.id);
      await historyApi.deleteOrder(fromOrder.id);
    }
    for (final k in updatedKots) {
      await offlineSync.saveKOT(k);
      await historyApi.upsertKOT(k);
    }
  }

  Future<void> deleteBill(String orderId) async {
    _orders.removeWhere((o) => o.id == orderId);
    final orphanedKots = _kots.where((k) => k.orderId == orderId).toList();
    _kots.removeWhere((k) => k.orderId == orderId);
    notifyListeners();

    await offlineSync.deleteOrder(orderId);
    await historyApi.deleteOrder(orderId);
    for (final k in orphanedKots) {
      await offlineSync.deleteKOT(k.id);
      await historyApi.deleteKOT(k.id);
    }
    if (firebase.isConnected) {
      await firebase.deleteOrder(orderId);
    }
  }

  Future<bool> removeOpenBillItem(String orderId, int itemIndex) async {
    if (!(currentUser?.role.canCancelOrders ?? false)) return false;
    final billIdx = _orders.indexWhere((o) => o.id == orderId);
    if (billIdx < 0) return false;
    final bill = _orders[billIdx];
    if (!bill.isOpen || itemIndex < 0 || itemIndex >= bill.items.length) {
      return false;
    }

    final remainingItems = List<Map<String, dynamic>>.from(bill.items);
    final removed = remainingItems.removeAt(itemIndex);
    final removedName = removed['name']?.toString() ?? 'Item';
    final removedQty = (removed['quantity'] as num?)?.toInt() ?? 1;
    int deductionPerUnit =
        (removed['deductionPerUnit'] as num?)?.toInt() ?? 1;

    final pIdx = _products.indexWhere(
      (p) =>
          removedName == p.name || removedName.startsWith('${p.name} ('),
    );
    if (pIdx >= 0) {
      final p = _products[pIdx];
      if (deductionPerUnit == 1 && p.unit == 'ml') {
        final lower = removedName.toLowerCase();
        if (lower.contains('750ml') || lower.contains('full bottle')) {
          deductionPerUnit = 750;
        } else if (lower.contains('90ml')) {
          deductionPerUnit = 90;
        } else if (lower.contains('60ml')) {
          deductionPerUnit = 60;
        } else {
          deductionPerUnit = p.deductionPerUnit;
        }
      }
      _products[pIdx] = p.copyWith(
        stockLeft: p.stockLeft + (removedQty * deductionPerUnit),
        totalSoldUnits:
            (p.totalSoldUnits - removedQty).clamp(0, 999999),
      );
      await offlineSync.saveProducts(_products);
    }

    // Update or void matching item in active KOTs for this open bill
    for (var i = 0; i < _kots.length; i++) {
      final k = _kots[i];
      if (k.orderId == orderId && k.status != KOTStatus.cancelled) {
        final kItems = List<KOTItem>.from(k.items);
        final matchIdx =
            kItems.indexWhere((ki) => ki.name == removedName);
        if (matchIdx >= 0) {
          kItems.removeAt(matchIdx);
          final updatedKot = KOTTicket(
            id: k.id,
            orderId: k.orderId,
            tableNumber: k.tableNumber,
            destination: k.destination,
            items: kItems.isEmpty ? k.items : kItems,
            status: kItems.isEmpty ? KOTStatus.cancelled : k.status,
            createdAt: k.createdAt,
          );
          _kots[i] = updatedKot;
          await offlineSync.saveKOT(updatedKot);
          await historyApi.upsertKOT(updatedKot);
          break;
        }
      }
    }

    if (remainingItems.isEmpty) {
      _orders.removeAt(billIdx);
      await offlineSync.deleteOrder(bill.id);
      await historyApi.deleteOrder(bill.id);
    } else {
      final double newSub = _r2(remainingItems.fold(
        0.0,
        (sum, i) =>
            sum +
            (((i['price'] as num?)?.toDouble() ?? 0.0) *
                ((i['quantity'] as num?)?.toInt() ?? 1)),
      ));
      final double newAlcSub = _r2(remainingItems
          .where(_isAlcoholItemMap)
          .fold(
            0.0,
            (sum, i) =>
                sum +
                (((i['price'] as num?)?.toDouble() ?? 0.0) *
                    ((i['quantity'] as num?)?.toInt() ?? 1)),
          ));
      final double newDisc = bill.discount.clamp(0.0, newSub);
      final double newSvc = bill.serviceCharge > 0
          ? _r2((newSub - newDisc).clamp(0.0, double.infinity) * 0.05)
          : 0.0;
      final taxResult = _computeOrderTotals(
        subtotal: newSub,
        alcoholSubtotal: newAlcSub,
        discount: newDisc,
        serviceCharge: newSvc,
      );
      final updatedBill = BillOrder(
        id: bill.id,
        section: bill.section,
        tableNumber: bill.tableNumber,
        roomNumber: bill.roomNumber,
        items: remainingItems,
        subtotal: newSub,
        discount: newDisc,
        couponCode: bill.couponCode,
        cgst: taxResult.cgst,
        sgst: taxResult.sgst,
        serviceCharge: newSvc,
        total: taxResult.total,
        paymentMethod: bill.paymentMethod,
        splitSummary: bill.splitSummary,
        cashierName: bill.cashierName,
        guestName: bill.guestName,
        guestPhone: bill.guestPhone,
        status: bill.status,
        createdAt: bill.createdAt,
        syncedToFirebase: firebase.isConnected,
      );
      _orders[billIdx] = updatedBill;
      await offlineSync.saveOrder(updatedBill);
      await historyApi.upsertOrder(updatedBill);
    }

    addNotification(
      'Item Removed: $removedName',
      'Removed ${removedQty}x $removedName from ${bill.tableNumber} ($orderId) by ${currentUser?.name ?? 'Staff'}. Stock restored.',
      'kot',
    );
    notifyListeners();
    return true;
  }

  Future<bool> cancelKOTOrder(String kotId) async {
    if (!(currentUser?.role.canCancelOrders ?? false)) return false;
    final kotIdx = _kots.indexWhere((k) => k.id == kotId);
    if (kotIdx < 0) return false;
    final kot = _kots[kotIdx];
    if (kot.status == KOTStatus.cancelled) return false;

    // 1. Restore product stock & adjust matching open bill
    final billIdx = _orders.indexWhere((o) => o.id == kot.orderId);
    BillOrder? bill = billIdx >= 0 ? _orders[billIdx] : null;
    final remainingBillItems = bill != null
        ? List<Map<String, dynamic>>.from(bill.items)
        : <Map<String, dynamic>>[];

    bool productsChanged = false;
    for (final kotItem in kot.items) {
      int qtyToRestore = kotItem.quantity;
      int deductionPerUnit = 1;

      if (bill != null && bill.isOpen) {
        for (var i = remainingBillItems.length - 1; i >= 0; i--) {
          final m = remainingBillItems[i];
          if ((m['name']?.toString() ?? '') == kotItem.name) {
            deductionPerUnit =
                (m['deductionPerUnit'] as num?)?.toInt() ?? deductionPerUnit;
            final lineQty = (m['quantity'] as num?)?.toInt() ?? 1;
            if (lineQty <= qtyToRestore) {
              remainingBillItems.removeAt(i);
            } else {
              remainingBillItems[i] = {
                ...m,
                'quantity': lineQty - qtyToRestore,
              };
            }
            break;
          }
        }
      }

      final pIdx = _products.indexWhere(
        (p) =>
            kotItem.name == p.name || kotItem.name.startsWith('${p.name} ('),
      );
      if (pIdx >= 0) {
        final p = _products[pIdx];
        if (deductionPerUnit == 1 && p.unit == 'ml') {
          final lower = kotItem.name.toLowerCase();
          if (lower.contains('750ml') || lower.contains('full bottle')) {
            deductionPerUnit = 750;
          } else if (lower.contains('90ml')) {
            deductionPerUnit = 90;
          } else if (lower.contains('60ml')) {
            deductionPerUnit = 60;
          } else {
            deductionPerUnit = p.deductionPerUnit;
          }
        }
        final restoredAmount = qtyToRestore * deductionPerUnit;
        _products[pIdx] = p.copyWith(
          stockLeft: p.stockLeft + restoredAmount,
          totalSoldUnits:
              (p.totalSoldUnits - qtyToRestore).clamp(0, 999999),
        );
        productsChanged = true;
      }
    }

    if (productsChanged) {
      await offlineSync.saveProducts(_products);
    }

    if (bill != null && bill.isOpen) {
      if (remainingBillItems.isEmpty) {
        _orders.removeAt(billIdx);
        await offlineSync.deleteOrder(bill.id);
        await historyApi.deleteOrder(bill.id);
        if (firebase.isConnected) {
          await firebase.deleteOrder(bill.id);
        }
      } else {
        final double newSub = _r2(remainingBillItems.fold(
          0.0,
          (sum, i) =>
              sum +
              (((i['price'] as num?)?.toDouble() ?? 0.0) *
                  ((i['quantity'] as num?)?.toInt() ?? 1)),
        ));
        final double newAlcSub = _r2(remainingBillItems
            .where(_isAlcoholItemMap)
            .fold(
              0.0,
              (sum, i) =>
                  sum +
                  (((i['price'] as num?)?.toDouble() ?? 0.0) *
                      ((i['quantity'] as num?)?.toInt() ?? 1)),
            ));
        final double newDisc =
            bill.discount.clamp(0.0, newSub);
        final double newSvc = bill.serviceCharge > 0
            ? _r2((newSub - newDisc).clamp(0.0, double.infinity) * 0.05)
            : 0.0;
        final taxResult = _computeOrderTotals(
          subtotal: newSub,
          alcoholSubtotal: newAlcSub,
          discount: newDisc,
          serviceCharge: newSvc,
        );
        final updatedBill = BillOrder(
          id: bill.id,
          section: bill.section,
          tableNumber: bill.tableNumber,
          roomNumber: bill.roomNumber,
          items: remainingBillItems,
          subtotal: newSub,
          discount: newDisc,
          couponCode: bill.couponCode,
          cgst: taxResult.cgst,
          sgst: taxResult.sgst,
          serviceCharge: newSvc,
          total: taxResult.total,
          paymentMethod: bill.paymentMethod,
          splitSummary: bill.splitSummary,
          cashierName: bill.cashierName,
          guestName: bill.guestName,
          guestPhone: bill.guestPhone,
          status: bill.status,
          createdAt: bill.createdAt,
          syncedToFirebase: firebase.isConnected,
        );
        _orders[billIdx] = updatedBill;
        await offlineSync.saveOrder(updatedBill);
        await historyApi.upsertOrder(updatedBill);
      }
    }

    // 2. Keep a CANCELLED audit slip rather than deleting silently
    kot.status = KOTStatus.cancelled;
    await offlineSync.saveKOT(kot);
    await historyApi.upsertKOT(kot);
    if (firebase.isConnected) {
      try {
        await firebase.syncKOTStatus(kot.id, KOTStatus.cancelled);
      } catch (_) {}
    }

    addNotification(
      'Cancelled Slip: ${kot.id}',
      '${kot.tableNumber} (${kot.orderId}) cancelled by ${currentUser?.name ?? 'Staff'}. Stock restored & bill updated.',
      'kot',
    );
    notifyListeners();
    return true;
  }

  Future<void> deleteKOT(String kotId) async {
    await cancelKOTOrder(kotId);
  }

  Future<bool> advanceKOTStatus(String kotId) async {
    final idx = _kots.indexWhere((k) => k.id == kotId);
    if (idx < 0) return false;
    final next = _kots[idx].status.next;
    if (next == null) return false;

    if (firebase.isConnected) {
      try {
        await firebase.syncKOTStatus(kotId, next);
      } catch (e) {
        lastSyncError = 'Failed to sync KOT status: $e';
        notifyListeners();
        return false;
      }
    }

    _kots[idx].status = next;
    await offlineSync.saveKOT(_kots[idx]);
    await historyApi.upsertKOT(_kots[idx]);

    if (next == KOTStatus.ready) {
      addNotification(
        'KOT Ready (${_kots[idx].destination})',
        'Table ${_kots[idx].tableNumber} ticket ${_kots[idx].id} is ready.',
        'kot',
      );
    }

    notifyListeners();
    return true;
  }

  Future<bool> restockProduct(String productId, int amount) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx < 0 || amount <= 0) return false;

    final current = _products[idx];
    final nextStock = current.stockLeft + amount;
    final updated = current.copyWith(
      stockLeft: nextStock,
      maxStock: nextStock > current.maxStock ? nextStock : current.maxStock,
    );

    if (firebase.isConnected) {
      try {
        await firebase.syncRestock(updated);
      } catch (e) {
        lastSyncError = 'Failed to sync restock immediately: $e';
        notifyListeners();
        return false;
      }
    }

    _products[idx] = updated;
    await offlineSync.saveProducts(_products);
    notifyListeners();
    return true;
  }

  Future<void> applyAllAISuggestedReorders() async {
    final suggestions = aiReorderSuggestions;
    for (final s in suggestions) {
      await restockProduct(s.product.id, s.suggestedReorderAmount);
    }
    addNotification(
      'AI Auto-Reorder Applied',
      'Restocked ${suggestions.length} items based on burn-rate predictions.',
      'ai_reorder',
    );
  }

  Future<void> refreshCloudSync() async {
    if (isSyncing) return;
    isSyncing = true;
    lastSyncError = null;
    notifyListeners();

    if (firebase.isConnected) {
      await firebase.seedProductsIfEmpty(_products);
    }

    isSyncing = false;
    notifyListeners();
  }

  void addNotification(String title, String body, String type) {
    final notif = AppNotification(
      id: _uuid.v4(),
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
    );
    _notifications.insert(0, notif);
    offlineSync.saveNotification(notif);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final n in _notifications) {
      n.isRead = true;
      offlineSync.saveNotification(n);
    }
    notifyListeners();
  }

  // ==================== MENU / TABLE / CATEGORY CRUD ====================
  Future<void> addProduct(Product product) async {
    _products.insert(0, product);
    await offlineSync.saveProducts(_products);
    notifyListeners();
  }

  Future<void> updateProduct(Product product) async {
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _products[idx] = product;
      await offlineSync.saveProducts(_products);
      notifyListeners();
    }
  }

  Future<void> deleteProduct(String productId) async {
    _products.removeWhere((p) => p.id == productId);
    await offlineSync.saveProducts(_products);
    notifyListeners();
  }

  Future<void> addTable(String section, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (section == 'bar') {
      if (!barTables.contains(clean)) {
        barTables.add(clean);
        await offlineSync.saveStringList('bar_tables', barTables);
      }
    } else {
      if (!restaurantTables.contains(clean)) {
        restaurantTables.add(clean);
        await offlineSync.saveStringList('restaurant_tables', restaurantTables);
      }
    }
    notifyListeners();
  }

  Future<void> removeTable(String section, String name) async {
    if (section == 'bar' && barTables.length > 1) {
      barTables.remove(name);
      if (_activeTable == name) _activeTable = barTables.first;
      await offlineSync.saveStringList('bar_tables', barTables);
    } else if (section == 'restaurant' && restaurantTables.length > 1) {
      restaurantTables.remove(name);
      if (_activeTable == name) _activeTable = restaurantTables.first;
      await offlineSync.saveStringList('restaurant_tables', restaurantTables);
    }
    notifyListeners();
  }

  Future<void> addCategory(String section, String category) async {
    final clean = category.trim();
    if (clean.isEmpty) return;
    if (section == 'bar') {
      if (!barCategories.contains(clean)) {
        barCategories.add(clean);
        await offlineSync.saveStringList('bar_categories', barCategories);
      }
    } else {
      if (!restaurantCategories.contains(clean)) {
        restaurantCategories.add(clean);
        await offlineSync.saveStringList(
            'restaurant_categories', restaurantCategories);
      }
    }
    notifyListeners();
  }

  // ==================== CRM, COUPONS & RESERVATIONS ====================
  Future<void> _recordGuestVisit(CustomerProfile guest, double spend) async {
    final idx = _customers.indexWhere((c) => c.id == guest.id);
    if (idx >= 0) {
      _customers[idx].visits += 1;
      _customers[idx].totalSpend += spend;
      _customers[idx].loyaltyPoints += (spend / 100).floor();
      await offlineSync.saveCustomers(_customers);
    }
  }

  Future<CustomerProfile> addCustomer(String name, String phone) async {
    final existing = _customers.where((c) => c.phone == phone.trim());
    if (existing.isNotEmpty) return existing.first;
    final customer = CustomerProfile(
      id: _uuid.v4().substring(0, 6),
      name: name.trim(),
      phone: phone.trim(),
    );
    _customers.insert(0, customer);
    await offlineSync.saveCustomers(_customers);
    notifyListeners();
    return customer;
  }

  String? addCoupon(
      String code, String type, double value, double minOrder) {
    if (code.trim().isEmpty) return 'Enter a coupon code.';
    if (value <= 0) return 'Discount value must be greater than 0.';
    if (type == 'percent' && value > 100) {
      return 'Percentage discount cannot exceed 100%.';
    }
    _coupons.insert(
      0,
      PromoCoupon(
        id: _uuid.v4().substring(0, 6),
        code: code.trim().toUpperCase(),
        type: type,
        value: value,
        minOrder: minOrder,
      ),
    );
    offlineSync.saveCoupons(_coupons);
    notifyListeners();
    return null;
  }

  Future<void> toggleCoupon(String id) async {
    final idx = _coupons.indexWhere((c) => c.id == id);
    if (idx >= 0) {
      _coupons[idx].isActive = !_coupons[idx].isActive;
      await offlineSync.saveCoupons(_coupons);
      notifyListeners();
    }
  }

  Future<void> deleteCoupon(String id) async {
    _coupons.removeWhere((c) => c.id == id);
    await offlineSync.saveCoupons(_coupons);
    notifyListeners();
  }

  Future<void> addReservation(TableReservation res) async {
    _reservations.insert(0, res);
    await offlineSync.saveReservations(_reservations);
    notifyListeners();
  }

  Future<void> updateReservationStatus(String id, String status) async {
    final idx = _reservations.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      _reservations[idx].status = status;
      await offlineSync.saveReservations(_reservations);
      notifyListeners();
    }
  }

  Future<void> deleteReservation(String id) async {
    _reservations.removeWhere((r) => r.id == id);
    await offlineSync.saveReservations(_reservations);
    notifyListeners();
  }

  // ==================== RAW MATERIALS, VENDORS & POs ====================
  Future<void> addOrUpdateRawMaterial(RawMaterial mat) async {
    final idx = _rawMaterials.indexWhere((m) => m.id == mat.id);
    if (idx >= 0) {
      _rawMaterials[idx] = mat;
    } else {
      _rawMaterials.insert(0, mat);
    }
    await offlineSync.saveRawMaterials(_rawMaterials);
    notifyListeners();
  }

  Future<void> deleteRawMaterial(String id) async {
    _rawMaterials.removeWhere((m) => m.id == id);
    await offlineSync.saveRawMaterials(_rawMaterials);
    notifyListeners();
  }

  Future<void> addVendor(Vendor vendor) async {
    _vendors.insert(0, vendor);
    await offlineSync.saveVendors(_vendors);
    notifyListeners();
  }

  Future<void> deleteVendor(String id) async {
    _vendors.removeWhere((v) => v.id == id);
    await offlineSync.saveVendors(_vendors);
    notifyListeners();
  }

  Future<void> createPurchaseOrder(PurchaseOrder po) async {
    _purchaseOrders.insert(0, po);
    await offlineSync.savePurchaseOrders(_purchaseOrders);
    notifyListeners();
  }

  // ==================== EXPENSES, STORE PROFILE & STAFF CRUD ====================
  Future<void> addExpense(DailyExpenseItem item) async {
    _expenses.insert(0, item);
    await offlineSync.saveExpenses(_expenses);
    notifyListeners();
  }

  Future<void> updateExpense(int index, DailyExpenseItem item) async {
    if (index >= 0 && index < _expenses.length) {
      _expenses[index] = item;
      await offlineSync.saveExpenses(_expenses);
      notifyListeners();
    }
  }

  Future<void> deleteExpense(int index) async {
    if (index >= 0 && index < _expenses.length) {
      _expenses.removeAt(index);
      await offlineSync.saveExpenses(_expenses);
      notifyListeners();
    }
  }

  Future<void> updateStoreProfile(StoreProfile profile) async {
    storeProfile = profile;
    await offlineSync.saveStoreProfile(profile);
    notifyListeners();
  }

  Future<void> addStaff(AppUser user) async {
    staffAccounts.add(user);
    await offlineSync.saveStaff(staffAccounts);
    notifyListeners();
  }

  Future<void> updateStaff(AppUser user) async {
    final idx = staffAccounts.indexWhere((u) => u.id == user.id);
    if (idx >= 0) {
      staffAccounts[idx] = user;
      await offlineSync.saveStaff(staffAccounts);
      notifyListeners();
    }
  }

  Future<void> deleteStaff(String id) async {
    if (staffAccounts.length <= 1) return;
    staffAccounts.removeWhere((u) => u.id == id);
    await offlineSync.saveStaff(staffAccounts);
    notifyListeners();
  }

  List<CustomerProfile> _defaultCustomers() => [
        CustomerProfile(
          id: 'c1',
          name: 'Arun Nair',
          phone: '9876543210',
          visits: 3,
          totalSpend: 2450,
          loyaltyPoints: 24,
        ),
        CustomerProfile(
          id: 'c2',
          name: 'Meera Menon',
          phone: '9847011223',
          visits: 2,
          totalSpend: 1680,
          loyaltyPoints: 16,
        ),
      ];

  List<PromoCoupon> _defaultCoupons() => [
        PromoCoupon(
          id: 'cp1',
          code: 'PARK10',
          type: 'percent',
          value: 10,
          minOrder: 500,
        ),
        PromoCoupon(
          id: 'cp2',
          code: 'WELCOME50',
          type: 'flat',
          value: 50,
          minOrder: 250,
        ),
      ];

  List<TableReservation> _defaultReservations() => [
        TableReservation(
          id: 'res1',
          guestName: 'Suresh Pillai',
          phone: '9447123456',
          partySize: 4,
          tableNumber: 'Family AC 1',
          timeSlot: '08:00 PM',
          status: 'Waiting',
        ),
      ];

  List<RawMaterial> _defaultRawMaterials() => [
        RawMaterial(id: 'rm1', name: 'Basmati Rice (Aged)', unit: 'kg', currentStock: 42.0, reorderThreshold: 15.0, avgUnitCost: 115),
        RawMaterial(id: 'rm2', name: 'Fresh Karimeen (Pearl Spot)', unit: 'kg', currentStock: 9.5, reorderThreshold: 5.0, avgUnitCost: 620),
        RawMaterial(id: 'rm3', name: 'Boneless Beef Cut', unit: 'kg', currentStock: 18.0, reorderThreshold: 8.0, avgUnitCost: 420),
        RawMaterial(id: 'rm4', name: 'Chicken Whole / Curry Cut', unit: 'kg', currentStock: 26.0, reorderThreshold: 10.0, avgUnitCost: 230),
        RawMaterial(id: 'rm5', name: 'Coconut Oil (Cold Pressed)', unit: 'L', currentStock: 14.0, reorderThreshold: 5.0, avgUnitCost: 240),
        RawMaterial(id: 'rm6', name: 'Maida / Kerala Porotta Flour', unit: 'kg', currentStock: 30.0, reorderThreshold: 10.0, avgUnitCost: 48),
        RawMaterial(id: 'rm7', name: 'Fresh Limes & Mint Garnish', unit: 'kg', currentStock: 3.5, reorderThreshold: 4.0, avgUnitCost: 90),
        RawMaterial(id: 'rm8', name: 'KSBC Bar Ice & Soda Cases', unit: 'pcs', currentStock: 24.0, reorderThreshold: 8.0, avgUnitCost: 260),
      ];

  List<Vendor> _defaultVendors() => [
        Vendor(id: 'v1', name: 'KSBC Warehouse Menamkulam', category: 'IMFL & Beer', phone: '0471-2412000', gstin: '32AABCK1234F1Z5'),
        Vendor(id: 'v2', name: 'Varkala Fresh Catch & Meats', category: 'Seafood & Poultry', phone: '9847055443'),
        Vendor(id: 'v3', name: 'Malabar Spice & Grain Mart', category: 'Kitchen Provisions', phone: '9447221100'),
      ];

  List<DailyExpenseItem> _defaultExpenses() => [
        DailyExpenseItem(title: 'Food Sale Cash to JMD', voucherNo: 'V No 1326', amount: 15002.00),
        DailyExpenseItem(title: 'Plastic Waste Disposing charge', voucherNo: 'V No 1327', amount: 250.00),
        DailyExpenseItem(title: 'Provision Bill (Kitchen spices & veggies)', voucherNo: 'V No 1328', amount: 310.00),
        DailyExpenseItem(title: 'First Aid Medicine', voucherNo: 'V No 1329', amount: 106.00),
        DailyExpenseItem(title: 'Soda Signature Bill No 3173', voucherNo: 'V No 1330', amount: 6720.00),
        DailyExpenseItem(title: 'Petrol for Scooty', voucherNo: 'V No 1331', amount: 300.00),
        DailyExpenseItem(title: 'Over time To Mr Kishore', voucherNo: 'V No 1332', amount: 566.00),
        DailyExpenseItem(title: 'Salary Advance To Mr Habibur rehman', voucherNo: 'V No 1333', amount: 6000.00),
        DailyExpenseItem(title: 'Salary Advance To Mr Imran hussian', voucherNo: 'V No 1334', amount: 4000.00),
        DailyExpenseItem(title: 'Salary Advance To Mr Anil', voucherNo: 'V No 1335', amount: 3000.00),
      ];

  List<Product> _defaultProducts() => [
        // ================= BAR SECTION (Hotel Varkala Park International) =================
        Product(id: '1', name: 'Lemount Black Rum 30ml', price: 150, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 7500, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '2', name: 'Old Port Deluxe Rum 30ml', price: 120, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 3000, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '3', name: 'Jawan Deluxe XXX Rum 30ml', price: 100, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 4500, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '4', name: 'Bacardi Guava 30ml', price: 180, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 2250, maxStock: 5000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '5', name: "McDowell's No.1 Rum 30ml", price: 130, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 7500, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '6', name: 'DSP Black Deluxe 30ml', price: 200, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 6000, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '7', name: 'Royal Stag Deluxe 30ml', price: 180, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 3750, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '8', name: 'Green Label Whisky 30ml', price: 160, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 1500, maxStock: 5000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '9', name: 'Mansion House Brandy 30ml', price: 170, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 5000, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '10', name: "McDowell's VSOP Brandy 30ml", price: 150, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 7500, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '11', name: 'MGM Orange Vodka 30ml', price: 140, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 3000, maxStock: 5000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '12', name: "Grayson's Kingswell 30ml", price: 150, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 4000, maxStock: 5000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '13', name: 'Mood Maker Orange 30ml', price: 130, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 1200, maxStock: 5000, unit: 'ml', deductionPerUnit: 30),
        Product(id: '14', name: 'Blue Riband Gin 30ml', price: 120, category: 'Spirits', section: 'bar', type: 'bar', stockLeft: 7500, maxStock: 10000, unit: 'ml', deductionPerUnit: 30),
        
        // Beers
        Product(id: '15', name: 'Budweiser Magnum Pint', price: 250, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 48, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '16', name: 'Kingfisher Ultra Max Pint', price: 220, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 24, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '17', name: 'Kingfisher Premium Pint', price: 200, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 120, maxStock: 200, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '18', name: "Foster's Strong Pint", price: 180, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 12, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '19', name: 'Sterren 7 Strong Pint', price: 190, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 60, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '20', name: 'Bullet Super Strong Pint', price: 210, category: 'Beers', section: 'bar', type: 'bar', stockLeft: 36, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        
        // Cocktails
        Product(id: '21', name: 'Classic Margarita', price: 600, category: 'Cocktails', section: 'bar', type: 'bar', stockLeft: 20, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '22', name: 'Old Fashioned', price: 650, category: 'Cocktails', section: 'bar', type: 'bar', stockLeft: 15, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),
        
        // Bar Snacks & Mixers
        Product(id: '23', name: 'Roasted Salted Cashews', price: 160, category: 'Mixers & Snacks', section: 'bar', type: 'kitchen', isVeg: true, stockLeft: 50, maxStock: 200, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '24', name: 'Spicy Masala Peanuts', price: 120, category: 'Mixers & Snacks', section: 'bar', type: 'kitchen', isVeg: true, stockLeft: 100, maxStock: 200, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '26', name: 'Chilled Coca Cola Bottle', price: 60, category: 'Mixers & Snacks', section: 'bar', type: 'bar', isVeg: true, stockLeft: 200, maxStock: 500, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '27', name: 'Club Soda (Kinley/Schweppes)', price: 40, category: 'Mixers & Snacks', section: 'bar', type: 'bar', isVeg: true, stockLeft: 300, maxStock: 500, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '28', name: 'Packaged Mineral Water', price: 40, category: 'Mixers & Snacks', section: 'bar', type: 'bar', isVeg: true, stockLeft: 500, maxStock: 1000, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '51', name: 'Whisky Peg + Roasted Cashews Combo', price: 340, category: 'Mixers & Snacks', section: 'bar', type: 'bar', isVeg: true, stockLeft: 40, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '52', name: '4x Beer Bucket + Masala Peanuts', price: 820, category: 'Beers', section: 'bar', type: 'bar', isVeg: true, stockLeft: 25, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),

        // ================= RESTAURANT SECTION (Hotel Dining & Kitchen) =================
        // Kerala Specials
        Product(id: '29', name: 'Karimeen Pollichathu (Banana Leaf)', price: 420, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 25, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '30', name: 'Kerala Neymeen Fish Fry', price: 360, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '31', name: 'Kerala Beef Dry Fry (BDFC)', price: 280, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 40, maxStock: 80, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '32', name: 'Kerala Beef Roast Naadan Style', price: 260, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 35, maxStock: 70, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '33', name: 'Naadan Kozhi Curry (Country Chicken)', price: 320, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '34', name: 'Malabar Mutton Pepper Roast', price: 450, category: 'Kerala Specials', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 20, maxStock: 40, unit: 'pcs', deductionPerUnit: 1),

        // Biryani & Rice
        Product(id: '35', name: 'Malabar Chicken Dum Biryani', price: 260, category: 'Biryani & Rice', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 45, maxStock: 90, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '36', name: 'Thalassery Mutton Dum Biryani', price: 360, category: 'Biryani & Rice', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '37', name: 'Malabar Fish Biryani', price: 340, category: 'Biryani & Rice', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 25, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '38', name: 'Veg Hyderabadi Dum Biryani', price: 190, category: 'Biryani & Rice', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),

        // Breads & Porotta
        Product(id: '39', name: 'Malabar Kerala Porotta (Layered)', price: 25, category: 'Breads & Porotta', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 150, maxStock: 300, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '40', name: 'Coin Porotta (Set of 3)', price: 60, category: 'Breads & Porotta', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 60, maxStock: 120, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '41', name: 'Soft Appam (Set of 2)', price: 40, category: 'Breads & Porotta', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 80, maxStock: 150, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '42', name: 'Tandoori Butter Naan', price: 60, category: 'Breads & Porotta', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 100, maxStock: 200, unit: 'pcs', deductionPerUnit: 1),

        // Curries
        Product(id: '43', name: 'Butter Chicken Masala', price: 320, category: 'Curries', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 35, maxStock: 70, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '44', name: 'Paneer Butter Masala', price: 230, category: 'Curries', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '45', name: 'Yellow Dal Tadka', price: 160, category: 'Curries', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 40, maxStock: 80, unit: 'pcs', deductionPerUnit: 1),

        // Tandoor & Starters
        Product(id: '25', name: 'Chicken Tikka (6 pcs)', price: 340, category: 'Tandoor & Starters', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '46', name: 'Crispy Chicken 65', price: 260, category: 'Tandoor & Starters', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 35, maxStock: 70, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '47', name: 'Tandoori Chicken (Half)', price: 320, category: 'Tandoor & Starters', section: 'restaurant', type: 'kitchen', isVeg: false, stockLeft: 25, maxStock: 50, unit: 'pcs', deductionPerUnit: 1),

        // Desserts & Shakes
        Product(id: '48', name: 'Tender Coconut Shake (Elaneer)', price: 120, category: 'Desserts & Shakes', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 50, maxStock: 100, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '49', name: 'Hot Gulab Jamun with Ice Cream', price: 120, category: 'Desserts & Shakes', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 40, maxStock: 80, unit: 'pcs', deductionPerUnit: 1),
        Product(id: '50', name: 'Kerala Palada Payasam', price: 100, category: 'Desserts & Shakes', section: 'restaurant', type: 'kitchen', isVeg: true, stockLeft: 30, maxStock: 60, unit: 'pcs', deductionPerUnit: 1),
      ];
}
