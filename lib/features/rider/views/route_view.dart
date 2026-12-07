import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../controllers/rider_controller.dart';

class RouteView extends StatefulWidget {
  const RouteView({super.key});
  @override
  State<RouteView> createState() => _S();
}

class _S extends State<RouteView> {
  late final RiderController c;
  @override
  void initState() {
    super.initState();
    c = Get.put(RiderController());
  }

  static const reasons = {
    'customer_unavailable': 'Customer unavailable',
    'gate_locked': 'Gate locked',
    'address_not_found': 'Address not found',
  };

  Future<void> _notDelivered(Delivery d) async {
    final r = await Get.bottomSheet<String>(Container(
      color: AppColors.nightCard,
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Why not delivered?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          for (final e in reasons.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                  onPressed: () => Get.back(result: e.key),
                  child: Text(e.value)),
            ),
        ]),
      ),
    ));
    if (r != null) c.mark(d, 'not_delivered', reason: r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Today\'s route'), actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: c.flush),
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await Get.delete<RiderController>();
                await AuthService.signOut();
              }),
        ]),
        body: Obx(() => ListView(padding: const EdgeInsets.all(12), children: [
              if (c.lockedOut)
                const Notice('Delivery window closed. Open stops count as "missed delivery window".', AppColors.danger,
                    icon: Icons.lock_clock),
              if (c.pendingCount.value > 0)
                Notice('${c.pendingCount.value} action(s) waiting for network. They will sync automatically.',
                    AppColors.flame, icon: Icons.cloud_off),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Load summary (pick up at hub)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    const SizedBox(height: 6),
                    if (c.loadSummary.isEmpty) const Text('No stops today'),
                    for (final e in c.loadSummary.entries)
                      Text('${e.value} × ${e.key}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const Divider(),
                    Text('Done ${c.count('delivered')} • Pending ${c.count('pending')} • Not delivered ${c.count('not_delivered')}'),
                  ]),
                ),
              ),
              if (c.stops.isEmpty) const SizedBox(height: 200, child: EmptyState('No route assigned for today')),
              for (final d in c.stops) _stop(d),
            ])),
      );

  Widget _stop(Delivery d) {
    final st = c.statusOf(d);
    final queued = c.localStatus.containsKey(d.id);
    final open = st == 'pending';
    final col = st == 'delivered' ? AppColors.grass : (st == 'pending' ? Colors.white54 : AppColors.danger);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 16, child: Text('${d.seq}')),
            const SizedBox(width: 10),
            Expanded(child: Text(d.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
            Pill(queued ? '$st (queued)' : st, col),
          ]),
          const SizedBox(height: 6),
          Text(d.address),
          const SizedBox(height: 4),
          Text(d.items.map((i) => '${i['qty']} × ${i['name']}').join(', '),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (d.instructions.isNotEmpty) Text('Note: ${d.instructions}', style: const TextStyle(color: AppColors.flame)),
          if (d.reason != null) Text('Reason: ${d.reason}'),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => c.navigate(d), icon: const Icon(Icons.navigation), label: const Text('Navigate')),
          if (open && !queued) ...[
            const SizedBox(height: 8),
            ElevatedButton(
                onPressed: c.lockedOut ? null : () => c.mark(d, 'delivered'),
                child: const Text('DELIVERED')),
            const SizedBox(height: 8),
            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                onPressed: () => _notDelivered(d),
                child: const Text('NOT DELIVERED')),
          ],
        ]),
      ),
    );
  }
}
