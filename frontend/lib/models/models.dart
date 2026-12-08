enum UserRole { admin, manager, bartender, cashier, waiter, kitchen }

extension UserRoleExt on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.manager:
        return 'Manager';
      case UserRole.bartender:
        return 'Bartender';
      case UserRole.cashier:
        return 'Cashier';
      case UserRole.waiter:
        return 'Waiter';
      case UserRole.kitchen:
        return 'Kitchen / KDS';
    }
  }

  bool get canManageInventory =>
      this == UserRole.admin || this == UserRole.manager;

  bool get canViewAnalytics =>
      this == UserRole.admin || this == UserRole.manager;

  bool get canCancelOrders =>
      this == UserRole.admin || this == UserRole.manager;

  bool get canManageSettings => this == UserRole.admin;

  bool get canTakeOrders => this != UserRole.kitchen;
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String pin;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.pin,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'pin': pin,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Staff',
      email: map['email'] ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => UserRole.cashier,
      ),
      pin: map['pin'] ?? '0000',
    );
  }
}

class Product {
  final String id;
  final String name;
  final double price;
  final String category;
  final String section; // 'bar' | 'restaurant'
  final String type; // 'bar' | 'kitchen'
  final bool isVeg;
  int stockLeft;
  int maxStock;
  final String unit; // 'ml' | 'pcs'
  final int deductionPerUnit; // e.g. 30ml, 60ml, 1pc
  final int totalSoldUnits;
  final List<String> options;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    this.section = 'bar',
    required this.type,
    this.isVeg = false,
    required this.stockLeft,
    required this.maxStock,
    required this.unit,
    this.deductionPerUnit = 1,
    this.totalSoldUnits = 0,
    this.options = const [],
  });

  double get stockRatio {
    if (maxStock <= 0) return 0.0;
    return (stockLeft / maxStock).clamp(0.0, 1.0);
  }

  bool get isLowStock => stockRatio <= 0.25;

  Product copyWith({
    String? name,
    double? price,
    String? category,
    String? section,
    String? type,
    bool? isVeg,
    int? stockLeft,
    int? maxStock,
    String? unit,
    int? deductionPerUnit,
    int? totalSoldUnits,
    List<String>? options,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
      section: section ?? this.section,
      type: type ?? this.type,
      isVeg: isVeg ?? this.isVeg,
      stockLeft: stockLeft ?? this.stockLeft,
      maxStock: maxStock ?? this.maxStock,
      unit: unit ?? this.unit,
      deductionPerUnit: deductionPerUnit ?? this.deductionPerUnit,
      totalSoldUnits: totalSoldUnits ?? this.totalSoldUnits,
      options: options ?? this.options,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'category': category,
        'section': section,
        'type': type,
        'isVeg': isVeg,
        'stockLeft': stockLeft,
        'maxStock': maxStock,
        'unit': unit,
        'deductionPerUnit': deductionPerUnit,
        'totalSoldUnits': totalSoldUnits,
        'options': options,
      };

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      category: map['category'] ?? 'Spirits',
      section: map['section'] ??
          (map['type'] == 'kitchen' ? 'restaurant' : 'bar'),
      type: map['type'] ?? 'bar',
      isVeg: map['isVeg'] ?? false,
      stockLeft: (map['stockLeft'] as num?)?.toInt() ?? 0,
      maxStock: (map['maxStock'] as num?)?.toInt() ?? 100,
      unit: map['unit'] ?? 'pcs',
      deductionPerUnit: (map['deductionPerUnit'] as num?)?.toInt() ?? 1,
      totalSoldUnits: (map['totalSoldUnits'] as num?)?.toInt() ?? 0,
      options: (map['options'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class CartItem {
  final Product product;
  int quantity;
  String note;
  String selectedOption;
  double priceOverride;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.note = '',
    this.selectedOption = '',
    double? priceOverride,
  }) : priceOverride = priceOverride ?? product.price;

  String get displayName {
    final opt = selectedOption.isNotEmpty ? ' ($selectedOption)' : '';
    return '${product.name}$opt';
  }

  int get effectiveDeductionPerUnit {
    if (product.unit == 'ml') {
      final lower = selectedOption.toLowerCase();
      if (lower.contains('750ml') || lower.contains('full bottle')) return 750;
      if (lower.contains('90ml')) return 90;
      if (lower.contains('60ml')) return 60;
    }
    return product.deductionPerUnit;
  }

  bool get isAlcoholTaxExempt =>
      product.section == 'bar' &&
      product.type == 'bar' &&
      (product.category == 'Spirits' ||
          product.category == 'Beers' ||
          product.category == 'Cocktails');

  String get cartKey => '${product.id}::$selectedOption::$note';

  Map<String, dynamic> toMap() => {
        'productId': product.id,
        'name': displayName,
        'price': priceOverride,
        'type': product.type,
        'section': product.section,
        'category': product.category,
        'isVeg': product.isVeg,
        'isAlcohol': isAlcoholTaxExempt,
        'unit': product.unit,
        'deductionPerUnit': effectiveDeductionPerUnit,
        'quantity': quantity,
        'note': note,
        'selectedOption': selectedOption,
      };
}

enum KOTStatus { pending, preparing, ready, served, cancelled }

extension KOTStatusExt on KOTStatus {
  String get label {
    switch (this) {
      case KOTStatus.pending:
        return 'PENDING';
      case KOTStatus.preparing:
        return 'PREPARING';
      case KOTStatus.ready:
        return 'READY';
      case KOTStatus.served:
        return 'SERVED';
      case KOTStatus.cancelled:
        return 'CANCELLED';
    }
  }

  KOTStatus? get next {
    switch (this) {
      case KOTStatus.pending:
        return KOTStatus.preparing;
      case KOTStatus.preparing:
        return KOTStatus.ready;
      case KOTStatus.ready:
        return KOTStatus.served;
      case KOTStatus.served:
      case KOTStatus.cancelled:
        return null;
    }
  }
}

class KOTItem {
  final String name;
  final int quantity;
  final String unitNote;

  KOTItem({
    required this.name,
    required this.quantity,
    this.unitNote = '',
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'quantity': quantity,
        'unitNote': unitNote,
      };

  factory KOTItem.fromMap(Map<String, dynamic> map) => KOTItem(
        name: map['name'] ?? '',
        quantity: (map['quantity'] as num?)?.toInt() ?? 1,
        unitNote: map['unitNote'] ?? '',
      );
}

class KOTTicket {
  final String id;
  final String orderId;
  final String tableNumber;
  final String destination; // 'BAR' | 'KITCHEN'
  final List<KOTItem> items;
  KOTStatus status;
  final DateTime createdAt;

  KOTTicket({
    required this.id,
    required this.orderId,
    required this.tableNumber,
    required this.destination,
    required this.items,
    this.status = KOTStatus.pending,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'orderId': orderId,
        'tableNumber': tableNumber,
        'destination': destination,
        'items': items.map((e) => e.toMap()).toList(),
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory KOTTicket.fromMap(Map<String, dynamic> map) => KOTTicket(
        id: map['id'] ?? '',
        orderId: map['orderId'] ?? '',
        tableNumber: map['tableNumber'] ?? 'T1',
        destination: map['destination'] ?? 'BAR',
        items: (map['items'] as List<dynamic>? ?? [])
            .map((e) => KOTItem.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
        status: KOTStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => KOTStatus.pending,
        ),
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      );
}

class BillOrder {
  final String id;
  final String section; // 'bar' | 'restaurant'
  final String tableNumber;
  final String roomNumber;
  final List<Map<String, dynamic>> items;
  final double subtotal;
  final double discount;
  final String couponCode;
  final double cgst;
  final double sgst;
  final double serviceCharge;
  final double total;
  final String paymentMethod; // 'Cash' | 'UPI' | 'Card' | 'Split' | 'Open'
  final String splitSummary;
  final String cashierName;
  final String guestName;
  final String guestPhone;
  final String status; // 'open' | 'paid'
  final DateTime createdAt;
  bool syncedToFirebase;

  BillOrder({
    required this.id,
    this.section = 'bar',
    required this.tableNumber,
    this.roomNumber = '',
    required this.items,
    required this.subtotal,
    this.discount = 0.0,
    this.couponCode = '',
    required this.cgst,
    required this.sgst,
    required this.serviceCharge,
    required this.total,
    required this.paymentMethod,
    this.splitSummary = 'Full Bill',
    required this.cashierName,
    this.guestName = '',
    this.guestPhone = '',
    this.status = 'paid',
    required this.createdAt,
    this.syncedToFirebase = false,
  });

  bool get isOpen => status == 'open';

  double get alcoholSubtotal {
    return items.fold(0.0, (sum, i) {
      final isAlc = i['isAlcohol'] == true ||
          (i['section'] == 'bar' &&
              i['type'] == 'bar' &&
              (i['category'] == 'Spirits' ||
                  i['category'] == 'Beers' ||
                  i['category'] == 'Cocktails'));
      if (!isAlc) return sum;
      final p = (i['price'] as num?)?.toDouble() ?? 0.0;
      final q = (i['quantity'] as num?)?.toInt() ?? 1;
      return sum + (p * q);
    });
  }

  double get foodMixersSubtotal => (subtotal - alcoholSubtotal).clamp(0.0, subtotal);

  Map<String, dynamic> toMap() => {
        'id': id,
        'section': section,
        'tableNumber': tableNumber,
        'roomNumber': roomNumber,
        'items': items,
        'subtotal': subtotal,
        'discount': discount,
        'couponCode': couponCode,
        'cgst': cgst,
        'sgst': sgst,
        'serviceCharge': serviceCharge,
        'total': total,
        'paymentMethod': paymentMethod,
        'splitSummary': splitSummary,
        'cashierName': cashierName,
        'guestName': guestName,
        'guestPhone': guestPhone,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'syncedToFirebase': syncedToFirebase,
      };

  factory BillOrder.fromMap(Map<String, dynamic> map) => BillOrder(
        id: map['id'] ?? '',
        section: map['section'] ?? 'bar',
        tableNumber: map['tableNumber'] ?? 'T1',
        roomNumber: map['roomNumber'] ?? '',
        items: (map['items'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
        subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
        discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
        couponCode: map['couponCode'] ?? '',
        cgst: (map['cgst'] as num?)?.toDouble() ?? 0.0,
        sgst: (map['sgst'] as num?)?.toDouble() ?? 0.0,
        serviceCharge: (map['serviceCharge'] as num?)?.toDouble() ?? 0.0,
        total: (map['total'] as num?)?.toDouble() ?? 0.0,
        paymentMethod: map['paymentMethod'] ?? 'Cash',
        splitSummary: map['splitSummary'] ?? 'Full Bill',
        cashierName: map['cashierName'] ?? 'Staff',
        guestName: map['guestName'] ?? '',
        guestPhone: map['guestPhone'] ?? '',
        status: map['status'] ?? 'paid',
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
        syncedToFirebase: map['syncedToFirebase'] ?? false,
      );
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type; // 'low_stock' | 'ai_reorder' | 'kot' | 'sync'
  final DateTime createdAt;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'body': body,
        'type': type,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        body: map['body'] ?? '',
        type: map['type'] ?? 'low_stock',
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
        isRead: map['isRead'] ?? false,
      );
}

class DailyExpenseItem {
  final String title;
  final String voucherNo;
  final double amount;

  DailyExpenseItem({
    required this.title,
    required this.voucherNo,
    required this.amount,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'voucherNo': voucherNo,
        'amount': amount,
      };

  factory DailyExpenseItem.fromMap(Map<String, dynamic> map) => DailyExpenseItem(
        title: map['title'] ?? '',
        voucherNo: map['voucherNo'] ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      );
}

class DailySettlementSheet {
  final DateTime date;
  final double openingBalance;
  final double imflSales;
  final double foodSales;
  final double sodaSoftDrinksSales;
  final double nutsSales;
  final double advanceRoomRent;
  final double cardReceived;
  final double gpayReceived;
  final double pinLabReceived;
  final double bijliPayReceived;
  final double complimentaryNC;
  final List<DailyExpenseItem> expenses;

  DailySettlementSheet({
    required this.date,
    this.openingBalance = 149072.50,
    required this.imflSales,
    required this.foodSales,
    required this.sodaSoftDrinksSales,
    required this.nutsSales,
    this.advanceRoomRent = 3885.00,
    required this.cardReceived,
    required this.gpayReceived,
    this.pinLabReceived = 610.00,
    this.bijliPayReceived = 0.00,
    this.complimentaryNC = 145.00,
    required this.expenses,
  });

  double get totalRevenue =>
      imflSales + foodSales + sodaSoftDrinksSales + nutsSales + advanceRoomRent;

  double get totalNonCash =>
      cardReceived + gpayReceived + pinLabReceived + bijliPayReceived + complimentaryNC;

  double get totalExpenses =>
      expenses.fold(0.0, (sum, e) => sum + e.amount);

  double get netCashCollected => (totalRevenue - totalNonCash).clamp(0, double.infinity);

  double get closingBalance =>
      openingBalance + netCashCollected - totalExpenses;
}

class ReorderSuggestion {
  final Product product;
  final double estimatedDaysLeft;
  final int suggestedReorderAmount;
  final String urgency; // 'CRITICAL' | 'LOW' | 'WATCH'
  final String reason;

  ReorderSuggestion({
    required this.product,
    required this.estimatedDaysLeft,
    required this.suggestedReorderAmount,
    required this.urgency,
    required this.reason,
  });
}

class CustomerProfile {
  final String id;
  final String name;
  final String phone;
  int visits;
  double totalSpend;
  int loyaltyPoints;

  CustomerProfile({
    required this.id,
    required this.name,
    required this.phone,
    this.visits = 1,
    this.totalSpend = 0.0,
    this.loyaltyPoints = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'visits': visits,
        'totalSpend': totalSpend,
        'loyaltyPoints': loyaltyPoints,
      };

  factory CustomerProfile.fromMap(Map<String, dynamic> map) => CustomerProfile(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        phone: map['phone'] ?? '',
        visits: (map['visits'] as num?)?.toInt() ?? 1,
        totalSpend: (map['totalSpend'] as num?)?.toDouble() ?? 0.0,
        loyaltyPoints: (map['loyaltyPoints'] as num?)?.toInt() ?? 0,
      );
}

class PromoCoupon {
  final String id;
  final String code;
  final String type; // 'percent' | 'flat'
  final double value;
  final double minOrder;
  bool isActive;

  PromoCoupon({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    this.minOrder = 0.0,
    this.isActive = true,
  });

  double calculateDiscount(double subtotal) {
    if (!isActive || subtotal < minOrder) return 0.0;
    if (type == 'percent') {
      return (subtotal * (value / 100.0)).clamp(0.0, subtotal);
    }
    return value.clamp(0.0, subtotal);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'type': type,
        'value': value,
        'minOrder': minOrder,
        'isActive': isActive,
      };

  factory PromoCoupon.fromMap(Map<String, dynamic> map) => PromoCoupon(
        id: map['id'] ?? '',
        code: map['code'] ?? '',
        type: map['type'] ?? 'percent',
        value: (map['value'] as num?)?.toDouble() ?? 0.0,
        minOrder: (map['minOrder'] as num?)?.toDouble() ?? 0.0,
        isActive: map['isActive'] ?? true,
      );
}

class TableReservation {
  final String id;
  final String guestName;
  final String phone;
  final int partySize;
  final String tableNumber;
  final String timeSlot;
  String status; // 'Waiting' | 'Confirmed' | 'Seated'

  TableReservation({
    required this.id,
    required this.guestName,
    required this.phone,
    required this.partySize,
    required this.tableNumber,
    required this.timeSlot,
    this.status = 'Waiting',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'guestName': guestName,
        'phone': phone,
        'partySize': partySize,
        'tableNumber': tableNumber,
        'timeSlot': timeSlot,
        'status': status,
      };

  factory TableReservation.fromMap(Map<String, dynamic> map) => TableReservation(
        id: map['id'] ?? '',
        guestName: map['guestName'] ?? '',
        phone: map['phone'] ?? '',
        partySize: (map['partySize'] as num?)?.toInt() ?? 2,
        tableNumber: map['tableNumber'] ?? 'Table D1',
        timeSlot: map['timeSlot'] ?? '07:30 PM',
        status: map['status'] ?? 'Waiting',
      );
}

class RawMaterial {
  final String id;
  final String name;
  final String unit; // 'kg' | 'L' | 'pcs'
  double currentStock;
  double reorderThreshold;
  double avgUnitCost;

  RawMaterial({
    required this.id,
    required this.name,
    required this.unit,
    required this.currentStock,
    required this.reorderThreshold,
    required this.avgUnitCost,
  });

  bool get isLow => currentStock <= reorderThreshold;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'unit': unit,
        'currentStock': currentStock,
        'reorderThreshold': reorderThreshold,
        'avgUnitCost': avgUnitCost,
      };

  factory RawMaterial.fromMap(Map<String, dynamic> map) => RawMaterial(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        unit: map['unit'] ?? 'kg',
        currentStock: (map['currentStock'] as num?)?.toDouble() ?? 0.0,
        reorderThreshold: (map['reorderThreshold'] as num?)?.toDouble() ?? 5.0,
        avgUnitCost: (map['avgUnitCost'] as num?)?.toDouble() ?? 0.0,
      );
}

class Vendor {
  final String id;
  final String name;
  final String category;
  final String phone;
  final String gstin;

  Vendor({
    required this.id,
    required this.name,
    required this.category,
    required this.phone,
    this.gstin = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'phone': phone,
        'gstin': gstin,
      };

  factory Vendor.fromMap(Map<String, dynamic> map) => Vendor(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        category: map['category'] ?? 'Kitchen & Provision',
        phone: map['phone'] ?? '',
        gstin: map['gstin'] ?? '',
      );
}

class PurchaseOrder {
  final String id;
  final String vendorId;
  final String vendorName;
  final String itemSummary;
  final double totalAmount;
  final DateTime createdAt;
  String status; // 'Ordered' | 'Received'

  PurchaseOrder({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    required this.itemSummary,
    required this.totalAmount,
    required this.createdAt,
    this.status = 'Received',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'vendorId': vendorId,
        'vendorName': vendorName,
        'itemSummary': itemSummary,
        'totalAmount': totalAmount,
        'createdAt': createdAt.toIso8601String(),
        'status': status,
      };

  factory PurchaseOrder.fromMap(Map<String, dynamic> map) => PurchaseOrder(
        id: map['id'] ?? '',
        vendorId: map['vendorId'] ?? '',
        vendorName: map['vendorName'] ?? '',
        itemSummary: map['itemSummary'] ?? '',
        totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
        status: map['status'] ?? 'Received',
      );
}

class StoreProfile {
  String hotelName;
  String tagline;
  String address;
  String phone;
  String gstin;
  String licenseNo;
  String upiId;

  StoreProfile({
    this.hotelName = 'Hotel Varkala Park International',
    this.tagline = 'Luxury Bar, Lounge & Kerala Fine Dining',
    this.address = 'Varkala, Thiruvananthapuram, Kerala',
    this.phone = '+91 90748 20324',
    this.gstin = '32AXTPS9216Q1ZF',
    this.licenseNo = 'FL3-24/2026-2027/TVPM',
    this.upiId = 'varkalapark@upi',
  });

  Map<String, dynamic> toMap() => {
        'hotelName': hotelName,
        'tagline': tagline,
        'address': address,
        'phone': phone,
        'gstin': gstin,
        'licenseNo': licenseNo,
        'upiId': upiId,
      };

  factory StoreProfile.fromMap(Map<String, dynamic> map) => StoreProfile(
        hotelName: map['hotelName'] ?? 'Hotel Varkala Park International',
        tagline: map['tagline'] ?? 'Luxury Bar, Lounge & Kerala Fine Dining',
        address: map['address'] ?? 'Varkala, Thiruvananthapuram, Kerala',
        phone: map['phone'] ?? '+91 90748 20324',
        gstin: map['gstin'] ?? '32AXTPS9216Q1ZF',
        licenseNo: map['licenseNo'] ?? 'FL3-24/2026-2027/TVPM',
        upiId: map['upiId'] ?? 'varkalapark@upi',
      );
}

