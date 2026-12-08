import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';

class WalletView extends GetView<ConsumerController> {
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          const Text(
            'My wallet',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          const Text('Prepaid balance for your deliveries', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 20),
          _balanceCard(),
          if (controller.lowBalance) ...[
            const SizedBox(height: 14),
            Notice(
              text: 'Low balance: your wallet covers ${controller.deliveriesCovered} more '
                  '${controller.deliveriesCovered == 1 ? 'delivery' : 'deliveries'} '
                  '(less than 2 days). Recharge to avoid interruptions.',
              color: AppColors.danger,
              icon: Icons.warning_amber_rounded,
            ),
          ],
          const SectionTitle(
            title: 'Recharge wallet',
            subtitle: 'See your bonus before you pay',
          ),
          const _RechargeSection(),
          const SectionTitle(
            title: 'Statement',
            subtitle: 'Every deduction, credit and offer',
          ),
          if (controller.txns.isEmpty)
            const EmptyState(
              title: 'No transactions yet',
              message: 'Your wallet activity will appear here.',
              icon: Icons.receipt_long_rounded,
            )
          else
            ...controller.txns.map(_txnTile),
        ],
      );
    });
  }

  Widget _balanceCard() {
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF104B7D), Color(0xFF2589C8)]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AVAILABLE BALANCE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '₹${controller.balance.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          Text(
            controller.dailyCost > 0
                ? 'Covers about ${controller.deliveriesCovered} deliveries at ₹${controller.dailyCost.toStringAsFixed(0)} each'
                : 'Start a plan to see how long your balance lasts',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _txnTile(WalletTxn txn) {
    final t = txn.type.toLowerCase();
    final credit = ['credit', 'recharge', 'offer', 'reward', 'refund'].contains(t);
    final label = {
      'offer': 'OFFER',
      'reward': 'REWARD',
      'recharge': 'RECHARGE',
      'refund': 'REFUND',
    }[t];

    final when = txn.ts == null
        ? ''
        : DateFormat('d MMM, h:mm a').format(txn.ts!.toUtc().add(const Duration(hours: 5, minutes: 30)));

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: credit ? AppColors.grassLight : const Color(0xFFFDECEC),
          child: Icon(
            credit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: credit ? AppColors.grass : AppColors.danger,
          ),
        ),
        title: Text(
          txn.note.isEmpty ? (credit ? 'Credit' : 'Delivery charge') : txn.note,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        subtitle: Row(
          children: [
            Text(when, style: const TextStyle(fontSize: 11)),
            if (label != null) ...[
              const SizedBox(width: 8),
              Pill(text: label, color: credit ? AppColors.grass : AppColors.danger),
            ],
          ],
        ),
        trailing: Text(
          '${credit ? '+' : '-'}₹${txn.amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: credit ? AppColors.grass : AppColors.danger,
          ),
        ),
      ),
    );
  }
}

class _RechargeSection extends StatefulWidget {
  const _RechargeSection();

  @override
  State<_RechargeSection> createState() => _RechargeSectionState();
}

class _RechargeSectionState extends State<_RechargeSection> {
  final _c = Get.find<ConsumerController>();
  final _amount = TextEditingController(text: '500');
  Map<String, dynamic>? _quote;
  Timer? _debounce;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _amount.dispose();
    super.dispose();
  }

  int? get _value {
    final v = int.tryParse(_amount.text.trim());
    return (v == null || v < 100 || v > 50000) ? null : v;
  }

  void _changed(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _fetch);
  }

  Future<void> _fetch() async {
    final v = _value;
    if (v == null) {
      setState(() => _quote = null);
      return;
    }
    setState(() => _loading = true);
    final q = await _c.quoteRecharge(v);
    if (!mounted) return;
    setState(() {
      _quote = q;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bonus = (_quote?['bonus'] as num?)?.toInt() ?? 0;
    final total = (_quote?['total'] as num?)?.toInt();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 9,
            children: [500, 1000, 2000].map((v) {
              return ActionChip(
                label: Text('₹$v'),
                onPressed: () {
                  _amount.text = '$v';
                  _fetch();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            onChanged: _changed,
            decoration: const InputDecoration(
              prefixText: '₹ ',
              labelText: 'Amount (₹100 – ₹50,000)',
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else if (_quote != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bonus > 0 ? AppColors.grassLight : AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You pay: ₹${_value ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (bonus > 0)
                    Text(
                      '${_quote?['offerTitle'] ?? 'Offer'}: +₹$bonus bonus',
                      style: const TextStyle(color: AppColors.grass, fontWeight: FontWeight.w800),
                    ),
                  Text(
                    'Wallet credit: ₹${total ?? _value}',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink),
                  ),
                ],
              ),
            )
          else
            const Text(
              'Enter an amount between ₹100 and ₹50,000.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _value == null ? null : () => _c.recharge(_value!),
              icon: const Icon(Icons.lock_outline_rounded),
              label: const Text('Pay with Razorpay'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Test mode: use a Razorpay test card or UPI id success@razorpay. No real money is charged.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}