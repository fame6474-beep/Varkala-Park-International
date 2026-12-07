import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/models.dart';

/// Local persistence cache & real-time network monitor.
/// Network is mandatory: orders, KOTs, and stock edits sync immediately when online
/// instead of deferring to an offline queue.
class OfflineSyncService {
  static const String _productsBoxName = 'products_box';
  static const String _ordersBoxName = 'orders_box';
  static const String _kotsBoxName = 'kots_box';
  static const String _notificationsBoxName = 'notifications_box';
  static const String _syncQueueBoxName = 'sync_queue_box';
  static const String _sessionBoxName = 'session_box';
  static const String _crmBoxName = 'crm_box';
  static const String _couponsBoxName = 'coupons_box';
  static const String _reservationsBoxName = 'reservations_box';
  static const String _rawMaterialsBoxName = 'raw_materials_box';
  static const String _vendorsBoxName = 'vendors_box';
  static const String _poBoxName = 'po_box';
  static const String _expensesBoxName = 'expenses_box';
  static const String _configBoxName = 'config_box';

  late Box _productsBox;
  late Box _ordersBox;
  late Box _kotsBox;
  late Box _notificationsBox;
  late Box _sessionBox;
  late Box _crmBox;
  late Box _couponsBox;
  late Box _reservationsBox;
  late Box _rawMaterialsBox;
  late Box _vendorsBox;
  late Box _poBox;
  late Box _expensesBox;
  late Box _configBox;

  bool isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  Future<void> init({
    required void Function(bool online) onConnectivityChanged,
  }) async {
    await Hive.initFlutter();
    _productsBox = await Hive.openBox(_productsBoxName);
    _ordersBox = await Hive.openBox(_ordersBoxName);
    _kotsBox = await Hive.openBox(_kotsBoxName);
    _notificationsBox = await Hive.openBox(_notificationsBoxName);
    _sessionBox = await Hive.openBox(_sessionBoxName);
    _crmBox = await Hive.openBox(_crmBoxName);
    _couponsBox = await Hive.openBox(_couponsBoxName);
    _reservationsBox = await Hive.openBox(_reservationsBoxName);
    _rawMaterialsBox = await Hive.openBox(_rawMaterialsBoxName);
    _vendorsBox = await Hive.openBox(_vendorsBoxName);
    _poBox = await Hive.openBox(_poBoxName);
    _expensesBox = await Hive.openBox(_expensesBoxName);
    _configBox = await Hive.openBox(_configBoxName);

    if (await Hive.boxExists(_syncQueueBoxName)) {
      final legacyQueue = await Hive.openBox(_syncQueueBoxName);
      await legacyQueue.clear();
      await legacyQueue.close();
    }

    final initial = await Connectivity().checkConnectivity();
    isOnline = !initial.contains(ConnectivityResult.none);

    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final nowOnline = !results.contains(ConnectivityResult.none);
      if (isOnline != nowOnline) {
        isOnline = nowOnline;
        onConnectivityChanged(nowOnline);
      }
    });
  }

  void dispose() {
    _connSub?.cancel();
  }

  // Products
  List<Product> loadProducts() => _productsBox.values
      .map((e) => Product.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveProducts(List<Product> products) async {
    await _productsBox.clear();
    for (final p in products) {
      await _productsBox.put(p.id, p.toMap());
    }
  }

  // Orders
  List<BillOrder> loadOrders() {
    final list = _ordersBox.values
        .map((e) => BillOrder.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveOrder(BillOrder order) async =>
      _ordersBox.put(order.id, order.toMap());

  Future<void> deleteOrder(String orderId) async => _ordersBox.delete(orderId);

  // KOTs
  List<KOTTicket> loadKOTs() {
    final list = _kotsBox.values
        .map((e) => KOTTicket.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveKOT(KOTTicket kot) async => _kotsBox.put(kot.id, kot.toMap());

  Future<void> deleteKOT(String kotId) async => _kotsBox.delete(kotId);

  // Notifications
  List<AppNotification> loadNotifications() {
    final list = _notificationsBox.values
        .map((e) => AppNotification.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveNotification(AppNotification notif) async =>
      _notificationsBox.put(notif.id, notif.toMap());

  // CRM Customers
  List<CustomerProfile> loadCustomers() => _crmBox.values
      .map((e) => CustomerProfile.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveCustomers(List<CustomerProfile> items) async {
    await _crmBox.clear();
    for (final c in items) {
      await _crmBox.put(c.id, c.toMap());
    }
  }

  // Coupons
  List<PromoCoupon> loadCoupons() => _couponsBox.values
      .map((e) => PromoCoupon.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveCoupons(List<PromoCoupon> items) async {
    await _couponsBox.clear();
    for (final c in items) {
      await _couponsBox.put(c.id, c.toMap());
    }
  }

  // Reservations
  List<TableReservation> loadReservations() => _reservationsBox.values
      .map((e) => TableReservation.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveReservations(List<TableReservation> items) async {
    await _reservationsBox.clear();
    for (final r in items) {
      await _reservationsBox.put(r.id, r.toMap());
    }
  }

  // Raw Materials
  List<RawMaterial> loadRawMaterials() => _rawMaterialsBox.values
      .map((e) => RawMaterial.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveRawMaterials(List<RawMaterial> items) async {
    await _rawMaterialsBox.clear();
    for (final m in items) {
      await _rawMaterialsBox.put(m.id, m.toMap());
    }
  }

  // Vendors
  List<Vendor> loadVendors() => _vendorsBox.values
      .map((e) => Vendor.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveVendors(List<Vendor> items) async {
    await _vendorsBox.clear();
    for (final v in items) {
      await _vendorsBox.put(v.id, v.toMap());
    }
  }

  // Purchase Orders
  List<PurchaseOrder> loadPurchaseOrders() {
    final list = _poBox.values
        .map((e) => PurchaseOrder.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> savePurchaseOrders(List<PurchaseOrder> items) async {
    await _poBox.clear();
    for (final po in items) {
      await _poBox.put(po.id, po.toMap());
    }
  }

  // Daily Expenses
  List<DailyExpenseItem> loadExpenses() => _expensesBox.values
      .map((e) => DailyExpenseItem.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> saveExpenses(List<DailyExpenseItem> items) async {
    await _expensesBox.clear();
    for (var i = 0; i < items.length; i++) {
      await _expensesBox.put('exp_$i', items[i].toMap());
    }
  }

  // Store Profile, Staff, Tables & Categories
  StoreProfile loadStoreProfile() {
    final raw = _configBox.get('store_profile');
    if (raw == null) return StoreProfile();
    return StoreProfile.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> saveStoreProfile(StoreProfile profile) async =>
      _configBox.put('store_profile', profile.toMap());

  List<AppUser> loadStaff() {
    final raw = _configBox.get('staff_list');
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => AppUser.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveStaff(List<AppUser> staff) async =>
      _configBox.put('staff_list', staff.map((s) => s.toMap()).toList());

  List<String>? loadStringList(String key) {
    final raw = _configBox.get(key);
    if (raw == null) return null;
    return (raw as List<dynamic>).map((e) => e.toString()).toList();
  }

  Future<void> saveStringList(String key, List<String> list) async =>
      _configBox.put(key, list);

  // Session
  Future<void> saveCurrentUser(AppUser? user) async {
    if (user == null) {
      await _sessionBox.delete('current_user');
    } else {
      await _sessionBox.put('current_user', user.toMap());
    }
  }

  AppUser? loadCurrentUser() {
    final raw = _sessionBox.get('current_user');
    if (raw == null) return null;
    return AppUser.fromMap(Map<String, dynamic>.from(raw as Map));
  }
}
