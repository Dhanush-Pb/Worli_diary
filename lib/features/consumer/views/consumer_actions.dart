import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';

/// Confirmation dialogs shared by Home, My Plan and Product pages.
/// Every dialog states clearly WHICH date the change applies to (the 8 PM cutoff rule).
class ConsumerActions {
  static ConsumerController get _c => Get.find<ConsumerController>();

  static Future<bool> confirm({
    required String title,
    required String message,
    required String confirmText,
  }) async {
    final r = await Get.dialog<bool>(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Get.back(result: true), child: Text(confirmText)),
        ],
      ),
    );
    return r == true;
  }

  // ------------------------------------------------------------ skip
  static Future<void> skip() async {
    final c = _c;
    if (c.sub.value == null) {
      Get.snackbar('No subscription', 'Start a subscription first.');
      return;
    }
    final date = c.nextSkippableDate;
    if (date == null) {
      Get.snackbar('Nothing to skip', 'You have no upcoming deliveries.');
      return;
    }
    final pretty = Ist.pretty(date);
    final String message;
    if (c.isAfterCutoff) {
      message = 'The ${c.cutoffText} cutoff has passed, so ${Ist.pretty(c.tomorrowKey)} is locked '
          'and cannot be skipped.\n\nSkip $pretty instead? You will not be charged for it.';
    } else if (date == c.tomorrowKey) {
      message = 'Tomorrow\'s delivery will be removed from the route and you will not be charged.\n\n'
          'You can skip until ${c.cutoffText} tonight.';
    } else {
      message = 'Your next delivery is on $pretty. It will be skipped and you will not be charged.';
    }
    final ok = await confirm(
      title: 'Skip delivery on $pretty?',
      message: message,
      confirmText: 'Skip $pretty',
    );
    if (ok) await c.skipDelivery(date);
  }

  // ------------------------------------------------------------ add-on
  static Future<void> addOn(Product p) async {
    final c = _c;
    final date = Ist.pretty(c.effectiveDate);
    var qty = 1;

    final result = await Get.dialog<int>(
      StatefulBuilder(builder: (context, setState) {
        final total = p.price * qty;
        final short = c.balance < total;
        return AlertDialog(
          title: Text('Add ${p.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('One-time add-on for $date.'),
              if (c.isAfterCutoff)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'The ${c.cutoffText} cutoff has passed, so it goes to the day after tomorrow.',
                    style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: qty > 1 ? () => setState(() => qty--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text('$qty',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  ),
                  IconButton.filledTonal(
                    onPressed: qty < 5 ? () => setState(() => qty++) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Total ₹${total.toStringAsFixed(0)} (${p.unit} × $qty)',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              if (short)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Your wallet balance is lower than this. Recharge to avoid a missed delivery.',
                    style: TextStyle(color: AppColors.danger, fontSize: 12),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Get.back(result: qty),
              child: Text('Add for $date'),
            ),
          ],
        );
      }),
    );

    if (result != null) await c.addOn(p.id, qty: result);
  }
}
