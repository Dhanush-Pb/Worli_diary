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
      final month = controller.monthTxns;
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
              text: 'Low balance: your wallet covers only ${controller.deliveriesCovered} more '
                  '${controller.deliveriesCovered == 1 ? 'delivery' : 'deliveries'} '
                  '(less than 2). Recharge to avoid missed deliveries.',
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
          _monthBar(),
          const SizedBox(height: 10),
          _monthTotals(),
          const SizedBox(height: 10),
          if (month.isEmpty)
            const EmptyState(
              title: 'No transactions this month',
              message: 'Your wallet activity will appear here.',
              icon: Icons.receipt_long_rounded,
            )
          else
            ...month.map(_txnTile),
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

  // ---------------------------------------------------------------- statement
  Widget _monthBar() {
    final m = controller.statementMonth.value;
    final now = DateTime(controller.clock.value.year, controller.clock.value.month, 1);
    final isCurrent = m.year == now.year && m.month == now.month;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => controller.shiftStatementMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            DateFormat('MMMM yyyy').format(m),
            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink),
          ),
          IconButton(
            onPressed: isCurrent ? null : () => controller.shiftStatementMonth(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _monthTotals() {
    Widget cell(String label, double v, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text('₹${v.toStringAsFixed(0)}',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        cell('Recharged', controller.monthRecharged, AppColors.primary),
        const SizedBox(width: 8),
        cell('Offers & rewards', controller.monthOffers, AppColors.grass),
        const SizedBox(width: 8),
        cell('Spent', controller.monthSpent, AppColors.danger),
      ],
    );
  }

  Widget _txnTile(WalletTxn txn) {
    final credit = ConsumerController.isCredit(txn);
    final t = txn.type.toLowerCase();
    String? label;
    if (t.contains('offer')) {
      label = 'OFFER';
    } else if (t.contains('reward')) {
      label = 'REWARD';
    } else if (t.contains('bonus')) {
      label = 'BONUS';
    } else if (t.contains('recharge') || t.contains('topup')) {
      label = 'RECHARGE';
    } else if (t.contains('refund')) {
      label = 'REFUND';
    }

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

// =====================================================================
// Recharge (Razorpay test mode)
// =====================================================================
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
  int _requestNo = 0; // ignore old answers when the customer types fast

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
    setState(() {}); // refresh the Pay button state
    _debounce = Timer(const Duration(milliseconds: 350), _fetch);
  }

  Future<void> _fetch() async {
    final v = _value;
    if (v == null) {
      setState(() => _quote = null);
      return;
    }
    final no = ++_requestNo;
    setState(() => _loading = true);
    final q = await _c.quoteRecharge(v);
    if (!mounted || no != _requestNo) return;
    setState(() {
      _quote = q;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bonus = (_quote?['bonus'] as num?)?.toInt() ?? 0;
    final total = (_quote?['total'] as num?)?.toInt();
    final quoteFailed = !_loading && _quote == null && _value != null;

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
                  _changed('$v');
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
          else if (quoteFailed)
            const Text(
              'Could not check offers right now. You can still recharge; any bonus is added by our server.',
              style: TextStyle(color: AppColors.warning, fontSize: 12, fontWeight: FontWeight.w700),
            )
          else
            const Text(
              'Enter an amount between ₹100 and ₹50,000.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          const SizedBox(height: 14),
          Obx(() {
            final paying = _c.paying.value;
            return SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_value == null || paying) ? null : () => _c.recharge(_value!),
                icon: paying
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.lock_outline_rounded),
                label: Text(paying ? 'Processing payment...' : 'Pay with Razorpay'),
              ),
            );
          }),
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
