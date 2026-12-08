double _toDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

int _toInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

DateTime? _toDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  try {
    final result = value.toDate();
    if (result is DateTime) return result;
  } catch (_) {}
  try {
    return DateTime.parse(value.toString());
  } catch (_) {
    return null;
  }
}

class Product {
  final String id;
  final String name;
  final String unit;
  final String category;
  final double price;
  final bool active;
  final String imageUrl;
  final List<String> imageUrls;
  final String purchaseType;

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.category,
    required this.price,
    this.active = true,
    this.imageUrl = '',
    this.imageUrls = const [],
    this.purchaseType = 'both',
  });

  /// Products that can be put on a recurring plan (everything except one-time items).
  bool get canSubscribe => purchaseType != 'one_time';

  factory Product.from(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: data['name']?.toString() ?? '',
      unit: data['unit']?.toString() ?? '',
      category: data['category']?.toString() ?? 'milk',
      price: _toDouble(data['price']),
      active: data['active'] is bool ? data['active'] as bool : true,
      imageUrl: data['imageUrl']?.toString() ?? '',
      imageUrls: (data['imageUrls'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      purchaseType: data['purchaseType']?.toString() ?? 'both',
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'unit': unit,
        'category': category,
        'price': price,
        'active': active,
        'imageUrl': imageUrl,
        'imageUrls': imageUrls,
        'purchaseType': purchaseType,
      };
}

class Subscription {
  final String productId;
  final int qty;
  final String frequency;
  final List<int> weekdays;
  final String startDate;
  final String? pausedFrom;
  final String? pausedTo;

  const Subscription({
    required this.productId,
    required this.qty,
    required this.frequency,
    this.weekdays = const [],
    required this.startDate,
    this.pausedFrom,
    this.pausedTo,
  });

  factory Subscription.from(Map<String, dynamic> data) {
    return Subscription(
      productId: data['productId']?.toString() ?? '',
      qty: _toInt(data['qty']),
      frequency: data['frequency']?.toString() ?? 'daily',
      weekdays: (data['weekdays'] as List? ?? const [])
          .map(_toInt)
          .toList(),
      startDate: data['startDate']?.toString() ?? '',
      pausedFrom: data['pausedFrom']?.toString(),
      pausedTo: data['pausedTo']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'qty': qty,
        'frequency': frequency,
        'weekdays': weekdays,
        'startDate': startDate,
        'pausedFrom': pausedFrom,
        'pausedTo': pausedTo,
      };
}

class Delivery {
  final String id;
  final String date;
  final String customerId;
  final String status;
  final String name;
  final String address;
  final String instructions;
  final String? riderId;
  final String? reason;
  final int seq;
  final double? lat;
  final double? lng;
  final List<Map<String, dynamic>> items;

  // Compatibility fields used by the Consumer delivery-history UI.
  final String productName;
  final int quantity;

  const Delivery({
    required this.id,
    required this.date,
    required this.status,
    this.customerId = '',
    this.name = '',
    this.address = '',
    this.instructions = '',
    this.riderId,
    this.reason,
    this.seq = 0,
    this.lat,
    this.lng,
    this.items = const [],
    this.productName = 'Milk',
    this.quantity = 1,
  });

  int get units {
    if (items.isEmpty) return quantity;
    return items.fold<int>(
      0,
      (sum, item) => sum + _toInt(item['qty'] ?? item['quantity']),
    );
  }

  factory Delivery.from(String id, Map<String, dynamic> data) {
    final rawItems = data['items'] as List? ?? const [];
    final parsedItems = rawItems
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final firstItem = parsedItems.isEmpty ? <String, dynamic>{} : parsedItems.first;
    final rawLat = data['lat'];
    final rawLng = data['lng'];

    return Delivery(
      id: id,
      date: data['date']?.toString() ??
          data['deliveryDate']?.toString() ?? '',
      customerId: data['customerId']?.toString() ?? '',
      status: data['status']?.toString() ?? 'pending',
      name: data['name']?.toString() ??
          data['customerName']?.toString() ?? '',
      address: data['address']?.toString() ?? '',
      instructions: data['instructions']?.toString() ?? '',
      riderId: data['riderId']?.toString(),
      reason: data['reason']?.toString(),
      seq: _toInt(data['seq']),
      lat: rawLat == null ? null : _toDouble(rawLat),
      lng: rawLng == null ? null : _toDouble(rawLng),
      items: parsedItems,
      productName: data['productName']?.toString() ??
          firstItem['name']?.toString() ?? 'Milk',
      quantity: _toInt(data['quantity'] ?? data['qty'] ?? firstItem['qty'] ?? 1),
    );
  }
}

class WalletTxn {
  final String id;
  final String type;
  final double amount;
  final String note;
  final DateTime? ts;

  String get description => note;
  DateTime? get timestamp => ts;

  const WalletTxn({
    this.id = '',
    required this.type,
    required this.amount,
    String? note,
    String? description,
    DateTime? ts,
    DateTime? timestamp,
  })  : note = note ?? description ?? '',
        ts = ts ?? timestamp;

  factory WalletTxn.from(
    Map<String, dynamic> data, {
    String id = '',
  }) {
    return WalletTxn(
      id: id,
      type: data['type']?.toString() ?? 'debit',
      amount: _toDouble(data['amount']),
      note: data['note']?.toString() ??
          data['description']?.toString() ?? '',
      ts: _toDateTime(data['ts'] ?? data['createdAt'] ?? data['timestamp']),
    );
  }
}

class Offer {
  final String id;
  final String title;
  final String description;
  final String type;
  final double value;
  final double minRecharge;
  final int limitPerCustomer;
  final String startDate;
  final String endDate;
  final bool active;
  final int usedCount;
  final double totalDiscount;

  const Offer({
    required this.id,
    required this.title,
    this.description = '',
    required this.type,
    required this.value,
    this.minRecharge = 0,
    this.limitPerCustomer = 1,
    this.startDate = '',
    this.endDate = '',
    this.active = true,
    this.usedCount = 0,
    this.totalDiscount = 0,
  });

  factory Offer.from(String id, Map<String, dynamic> data) {
    return Offer(
      id: id,
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      type: data['type']?.toString() ?? '',
      value: _toDouble(data['value']),
      minRecharge: _toDouble(data['minRecharge']),
      limitPerCustomer: _toInt(data['limitPerCustomer'] ?? 1),
      startDate: data['startDate']?.toString() ?? '',
      endDate: data['endDate']?.toString() ?? '',
      active: data['active'] is bool ? data['active'] as bool : true,
      usedCount: _toInt(data['usedCount']),
      totalDiscount: _toDouble(data['totalDiscount']),
    );
  }
}
