import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart' show SectionTitle, EmptyState;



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
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your dairy delivery balance',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 20),

          _balanceCard(),

          const SectionTitle(
            title: 'Recharge wallet',
            subtitle: 'Add money for uninterrupted deliveries',
          ),

          _RechargeSection(controller: controller),

          const SectionTitle(
            title: 'Recent transactions',
            subtitle: 'Your wallet activity',
          ),

          if (controller.txns.isEmpty)
            const EmptyState(
              title: 'No transactions yet',
              message: 'Your wallet transactions will appear here.',
              icon: Icons.receipt_long_rounded,
            )
          else
            ...controller.txns.map((txn) {
              final credit = txn.type.toLowerCase().contains('credit') ||
                  txn.type.toLowerCase().contains('recharge');

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: credit
                        ? AppColors.grassLight
                        : AppColors.nose,
                    child: Icon(
                      credit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: credit ? AppColors.grass : AppColors.danger,
                    ),
                  ),
                  title: Text(
                    txn.note,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    txn.ts.toString().substring(0, 16),
                    style: const TextStyle(fontSize: 11),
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
            }),
        ],
      );
    });
  }

  Widget _balanceCard() {
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF104B7D),
            Color(0xFF2589C8),
          ],
        ),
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
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Icon(Icons.verified_rounded, color: Colors.white70, size: 17),
              SizedBox(width: 7),
              Text(
                'Secure wallet balance',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RechargeSection extends StatefulWidget {
  final ConsumerController controller;

  const _RechargeSection({required this.controller});

  @override
  State<_RechargeSection> createState() => _RechargeSectionState();
}

class _RechargeSectionState extends State<_RechargeSection> {
  final amount = TextEditingController();

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          const Text(
            'Choose recharge amount',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 9,
            children: [500, 1000, 2000].map((value) {
              return ActionChip(
                label: Text('₹$value'),
                onPressed: () {
                  amount.text = value.toString();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              prefixText: '₹ ',
              hintText: 'Enter amount',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              final value = double.tryParse(amount.text.trim());
              if (value == null || value < 1) {
                Get.snackbar('Invalid amount', 'Enter a valid recharge amount.');
                return;
              }

              // This must call your actual Razorpay test-payment flow.
              widget.controller.recharge(value);
            },
            icon: const Icon(Icons.lock_outline_rounded),
            label: const Text('Recharge securely'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Razorpay test mode is intended for assignment demonstration.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}