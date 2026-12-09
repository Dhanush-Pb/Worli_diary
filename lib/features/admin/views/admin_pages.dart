import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/models/models.dart';
import '../../../core/services/seed_data.dart';
import '../../../core/services/ist_time.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../controllers/admin_controller.dart';

AdminController get _c => Get.find<AdminController>();
Widget _title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12), child: Text(t, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)));

/// Today's delivery status per route, live.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});
  @override
  Widget build(BuildContext context) => Obx(() {
        final byRider = <String, List<dynamic>>{};
        for (final d in _c.todayList) {
          byRider.putIfAbsent(d.riderId ?? 'unassigned', () => []).add(d);
        }
        int n(List l, String s) => l.where((d) => d.status == s).length;
        return ListView(children: [
          _title('Today\'s delivery status'),
          Wrap(spacing: 8, children: [
            ElevatedButton(onPressed: () => _c.generateDeliveries(Ist.today()), child: const Text('Generate today\'s deliveries')),
            ElevatedButton(onPressed: () => _c.generateDeliveries(Ist.tomorrow()), child: const Text('Generate tomorrow')),
          ]),
          const SizedBox(height: 12),
          if (byRider.isEmpty) const SizedBox(height: 200, child: EmptyState('No deliveries generated for today')),
          for (final e in byRider.entries)
            Card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ListTile(
                title: Text(_c.riders.firstWhereOrNull((r) => r['id'] == e.key)?['name'] ?? e.key,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${e.value.length} stops'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Wrap(spacing: 8, runSpacing: 6, children: [
                  Pill('Delivered ${n(e.value, 'delivered')}', AppColors.grass),
                  Pill('Pending ${n(e.value, 'pending')}', AppColors.flame),
                  Pill('Not delivered ${n(e.value, 'not_delivered')}', AppColors.danger),
                ]),
              ),
            ]),
            ),
        ]);
      });
}

/// Tomorrow's procurement and packing sheet.
class DemandPage extends StatelessWidget {
  const DemandPage({super.key});
  @override
  Widget build(BuildContext context) => Obx(() {
        final d = _c.demand;
        return ListView(children: [
          _title('Tomorrow\'s demand'),
          Notice(_c.demandLocked ? 'Locked: cutoff has passed. Use this as the procurement sheet.' : 'Not locked yet. Customers can still change orders.',
              _c.demandLocked ? AppColors.grass : AppColors.flame,
              icon: _c.demandLocked ? Icons.lock : Icons.lock_open),
          if (d.isEmpty) const SizedBox(height: 200, child: EmptyState('No demand for tomorrow yet')),
          for (final e in d.entries)
            Card(child: ListTile(title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w800)), trailing: Text('${e.value}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)))),
        ]);
      });
}

class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});
  Future<void> _edit({String? id, String name = '', String unit = '', String price = '', String cat = 'milk', bool active = true}) async {
    final r = await askForm(id == null ? 'Add product' : 'Edit product',
        {'Name': name, 'Unit (e.g. 500 ml)': unit, 'Price': price, 'Category (milk/curd/paneer/ghee/butter)': cat});
    if (r == null) return;
    _c.saveProduct({
      'id': id,
      'name': r['Name'],
      'unit': r['Unit (e.g. 500 ml)'],
      'price': double.tryParse(r['Price'] ?? '') ?? 0,
      'category': r['Category (milk/curd/paneer/ghee/butter)'],
      'active': active,
    });
  }

  @override
  Widget build(BuildContext context) => Obx(() => ListView(children: [
        Row(children: [Expanded(child: _title('Products')), ElevatedButton(onPressed: () => _edit(), child: const Text('Add product'))]),
        for (final p in _c.products)
          Card(
            child: ListTile(
              title: Text('${p.name} • ${p.unit}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('₹${p.price.toStringAsFixed(0)} • ${p.category}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _edit(id: p.id, name: p.name, unit: p.unit, price: '${p.price}', cat: p.category, active: p.active)),
                Switch(
                    value: p.active,
                    onChanged: (v) => _c.saveProduct({'id': p.id, 'name': p.name, 'unit': p.unit, 'price': p.price, 'category': p.category, 'active': v})),
              ]),
            ),
          ),
      ]));
}

class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});
  @override
  Widget build(BuildContext context) => Obx(() => ListView(children: [
        _title('Customers'),
        for (final u in _c.customers)
          Card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              title: Text('${u['name'] ?? u['phone'] ?? u['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(() {
                final s = _c.subs[u['id']];
                final p = s == null ? null : _c.products.firstWhereOrNull((p) => p.id == s.productId);
                return '${u['phone'] ?? ''} • ${s == null ? 'No subscription' : '${s.qty} × ${p?.name ?? s.productId} (${s.frequency})'} • Wallet ₹${((u['walletBalance'] ?? 0) as num).toStringAsFixed(0)}';
              }()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                DropdownButton<String?>(
                  value: _c.riders.any((r) => r['id'] == u['riderId']) ? u['riderId'] as String? : null,
                  hint: const Text('Assign rider'),
                  items: [for (final r in _c.riders) DropdownMenuItem(value: r['id'] as String, child: Text('${r['name']}'))],
                  onChanged: (v) => _c.assignRider(u['id'], v),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final r = await askForm('Wallet credit / debit', {'Amount (+credit, -debit)': '', 'Reason (required)': ''});
                    final a = double.tryParse(r?['Amount (+credit, -debit)'] ?? '');
                    final why = r?['Reason (required)'] ?? '';
                    if (a == null || a == 0 || why.isEmpty) {
                      Get.snackbar('Missing', 'Amount and reason are required');
                      return;
                    }
                    _c.adjustWallet(u['id'], a, why);
                  },
                  child: const Text('Adjust wallet'),
                ),
              ]),
            ),
            ]),
          ),
      ]));
}

class RidersPage extends StatelessWidget {
  const RidersPage({super.key});
  @override
  Widget build(BuildContext context) => Obx(() => ListView(children: [
        Row(children: [
          Expanded(child: _title('Riders')),
          ElevatedButton(
              onPressed: () async {
                final r = await askForm('Add rider', {'Name': '', 'Phone (10 digits)': ''});
                if (r != null && (r['Phone (10 digits)'] ?? '').length == 10) _c.addRider(r['Name']!, r['Phone (10 digits)']!);
              },
              child: const Text('Add rider')),
        ]),
        for (final r in _c.riders)
          Card(
            child: ListTile(
              title: Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${r['phone']} • ${_c.customers.where((u) => u['riderId'] == r['id']).length} customers on route'),
            ),
          ),
      ]));
}

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});
  Future<void> _edit([Offer? o]) async {
    final r = await askForm(o == null ? 'Create offer' : 'Edit offer', {
      'Title': o?.title ?? '',
      'Type (first_week / recharge_bonus)': o?.type ?? 'recharge_bonus',
      'Value (bonus rupees)': '${o?.value ?? 100}',
      'Min recharge': '${o?.minRecharge ?? 2000}',
      'Limit per customer': '${o?.limitPerCustomer ?? 1}',
      'Start date (yyyy-MM-dd)': o?.startDate ?? '',
      'End date (yyyy-MM-dd)': o?.endDate ?? '',
    });
    if (r == null) return;
    _c.saveOffer({
      'id': o?.id,
      'title': r['Title'],
      'type': r['Type (first_week / recharge_bonus)'],
      'value': double.tryParse(r['Value (bonus rupees)'] ?? '') ?? 0,
      'minRecharge': double.tryParse(r['Min recharge'] ?? '') ?? 0,
      'limitPerCustomer': int.tryParse(r['Limit per customer'] ?? '') ?? 1,
      'startDate': r['Start date (yyyy-MM-dd)'],
      'endDate': r['End date (yyyy-MM-dd)'],
      'active': o?.active ?? true,
    });
  }

  @override
  Widget build(BuildContext context) => Obx(() => ListView(children: [
        Row(children: [Expanded(child: _title('Offers')), ElevatedButton(onPressed: () => _edit(), child: const Text('Create offer'))]),
        for (final o in _c.offers)
          Card(
            child: ListTile(
              title: Text(o.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${o.type} • value ₹${o.value.toStringAsFixed(0)} • limit ${o.limitPerCustomer}/customer\n'
                  'Used by ${o.usedCount} customers • total discount ₹${o.totalDiscount.toStringAsFixed(0)}'),
              isThreeLine: true,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(o)),
                Switch(
                    value: o.active,
                    onChanged: (v) => _c.saveOffer({
                          'id': o.id, 'title': o.title, 'type': o.type, 'value': o.value, 'minRecharge': o.minRecharge,
                          'limitPerCustomer': o.limitPerCustomer, 'startDate': o.startDate, 'endDate': o.endDate, 'active': v,
                        })),
              ]),
            ),
          ),
      ]));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Obx(() {
        final s = _c.settings;
        return ListView(children: [
          _title('Settings (IST)'),
          Card(
            child: ListTile(
              title: const Text('Order cutoff and rider lockout'),
              subtitle: Text('Cutoff ${s['cutoffHour']}:${'${s['cutoffMinute']}'.padLeft(2, '0')}  •  Rider lockout ${s['lockoutHour']}:${'${s['lockoutMinute']}'.padLeft(2, '0')} (24h)'),
              trailing: ElevatedButton(
                onPressed: () async {
                  final r = await askForm('Edit times (24h, IST)', {
                    'Cutoff hour': '${s['cutoffHour']}', 'Cutoff minute': '${s['cutoffMinute']}',
                    'Lockout hour': '${s['lockoutHour']}', 'Lockout minute': '${s['lockoutMinute']}',
                  });
                  if (r == null) return;
                  _c.saveSettings({
                    'cutoffHour': int.tryParse(r['Cutoff hour']!) ?? 20, 'cutoffMinute': int.tryParse(r['Cutoff minute']!) ?? 0,
                    'lockoutHour': int.tryParse(r['Lockout hour']!) ?? 7, 'lockoutMinute': int.tryParse(r['Lockout minute']!) ?? 0,
                  });
                },
                child: const Text('Edit'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Demo data'),
              subtitle: const Text('Adds sample products, offers and settings'),
              trailing: ElevatedButton(
                onPressed: () async {
                  try {
                    await SeedData.run();
                    Get.snackbar('Done', 'Demo data added');
                  } catch (e) {
                    Get.snackbar('Failed', '$e');
                  }
                },
                child: const Text('Load demo data'),
              ),
            ),
          ),
        ]);
      });
}