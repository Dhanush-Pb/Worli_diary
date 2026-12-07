double _d(dynamic v) => v == null ? 0 : (v as num).toDouble();

class Product {
  final String id, name, unit, category;
  final double price;
  final bool active;
  Product(this.id, this.name, this.unit, this.category, this.price, this.active);
  factory Product.from(String id, Map<String, dynamic> m) => Product(id, m['name'] ?? '',
      m['unit'] ?? '', m['category'] ?? 'milk', _d(m['price']), m['active'] ?? true);
}

class Subscription {
  final String productId, frequency, startDate;
  final int qty;
  final List<int> weekdays; // 1=Mon..7=Sun
  final String? pausedFrom, pausedTo;
  Subscription(this.productId, this.qty, this.frequency, this.weekdays, this.startDate,
      this.pausedFrom, this.pausedTo);
  factory Subscription.from(Map<String, dynamic> m) => Subscription(
      m['productId'] ?? '', (m['qty'] ?? 1) as int, m['frequency'] ?? 'daily',
      List<int>.from(m['weekdays'] ?? []), m['startDate'] ?? '', m['pausedFrom'], m['pausedTo']);
}

class Delivery {
  final String id, date, customerId, status, name, address, instructions;
  final String? riderId, reason;
  final int seq;
  final double? lat, lng;
  final List<Map<String, dynamic>> items;
  Delivery(this.id, this.date, this.customerId, this.status, this.name, this.address,
      this.instructions, this.riderId, this.reason, this.seq, this.lat, this.lng, this.items);
  factory Delivery.from(String id, Map<String, dynamic> m) => Delivery(
      id, m['date'] ?? '', m['customerId'] ?? '', m['status'] ?? 'pending', m['name'] ?? '',
      m['address'] ?? '', m['instructions'] ?? '', m['riderId'], m['reason'],
      (m['seq'] ?? 0) as int, m['lat'] == null ? null : _d(m['lat']),
      m['lng'] == null ? null : _d(m['lng']),
      List<Map<String, dynamic>>.from((m['items'] ?? []).map((e) => Map<String, dynamic>.from(e))));
  int get units => items.fold(0, (a, e) => a + (e['qty'] as int));
}

class WalletTxn {
  final String type, note;
  final double amount;
  final DateTime ts;
  WalletTxn(this.type, this.note, this.amount, this.ts);
  factory WalletTxn.from(Map<String, dynamic> m) => WalletTxn(m['type'] ?? '', m['note'] ?? '',
      _d(m['amount']), (m['ts'] as dynamic)?.toDate() ?? DateTime.now());
}

class Offer {
  final String id, type, title;
  final double value, minRecharge, totalDiscount;
  final int limitPerCustomer, usedCount;
  final bool active;
  final String? startDate, endDate;
  Offer(this.id, this.type, this.title, this.value, this.minRecharge, this.limitPerCustomer,
      this.active, this.startDate, this.endDate, this.usedCount, this.totalDiscount);
  factory Offer.from(String id, Map<String, dynamic> m) => Offer(id, m['type'] ?? '',
      m['title'] ?? '', _d(m['value']), _d(m['minRecharge']), (m['limitPerCustomer'] ?? 1) as int,
      m['active'] ?? false, m['startDate'], m['endDate'], (m['usedCount'] ?? 0) as int,
      _d(m['totalDiscount']));
}
