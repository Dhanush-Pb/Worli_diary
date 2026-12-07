import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../controllers/consumer_controller.dart';

class WalletView extends StatefulWidget {
  const WalletView({super.key});
  @override
  State<WalletView> createState() => _S();
}

class _S extends State<WalletView> {
  final c = Get.find<ConsumerController>();
  final amt = TextEditingController(text: '500');

  @override
  Widget build(BuildContext context) => Obx(() {
        final a = double.tryParse(amt.text) ?? 0;
        final bonus = c.bonusFor(a);
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Wallet balance', style: TextStyle(color: Colors.white70)),
                Text('₹${c.balance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
          if (c.lowBalance)
            Notice('Low balance: less than 2 days of your subscription.', AppColors.danger,
                icon: Icons.warning_amber),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Recharge (UPI / Card)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 8),
                TextField(
                    controller: amt,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Amount')),
                Wrap(spacing: 8, children: [
                  for (final v in [500, 1000, 2000])
                    ActionChip(label: Text('₹$v'), onPressed: () => setState(() => amt.text = '$v')),
                ]),
                if (c.bonusOffer != null)
                  Notice(
                      bonus > 0
                          ? 'You pay ₹${a.toStringAsFixed(0)} and get ₹${(a + bonus).toStringAsFixed(0)} in your wallet (₹${bonus.toStringAsFixed(0)} bonus).'
                          : '${c.bonusOffer!.title} (recharge ₹${c.bonusOffer!.minRecharge.toStringAsFixed(0)} or more)',
                      AppColors.grass,
                      icon: Icons.card_giftcard),
                const SizedBox(height: 8),
                ElevatedButton(onPressed: a >= 10 ? () => c.recharge(a) : null, child: const Text('Pay with Razorpay')),
              ]),
            ),
          ),
          const Text('Statement', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          if (c.txns.isEmpty) const SizedBox(height: 160, child: EmptyState('No transactions yet')),
          for (final t in c.txns)
            ListTile(
              leading: Icon(
                  t.type == 'debit' ? Icons.remove_circle : (t.type == 'offer' ? Icons.local_offer : Icons.add_circle),
                  color: t.type == 'debit' ? AppColors.danger : AppColors.grass),
              title: Text(t.note),
              subtitle: Text(DateFormat('d MMM, h:mm a').format(t.ts)),
              trailing: Text('${t.type == 'debit' ? '-' : '+'}₹${t.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: t.type == 'debit' ? AppColors.danger : AppColors.grass)),
            ),
        ]);
      });
}
