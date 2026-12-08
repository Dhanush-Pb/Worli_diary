import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/auth_service.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/complaint_view.dart';
import 'package:worli_dairy/features/consumer/views/consumer_actions.dart';
import 'package:worli_dairy/features/consumer/views/product_details.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';

class HomeView extends GetView<ConsumerController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          _welcomeBanner(),
          const SizedBox(height: 18),
          if (controller.notices.isNotEmpty) ...[
            _updatesCard(),
            const SizedBox(height: 14),
          ],
          if (controller.lowBalance) ...[
            Notice(
              text: 'Your wallet covers only ${controller.deliveriesCovered} '
                  'more ${controller.deliveriesCovered == 1 ? 'delivery' : 'deliveries'}. '
                  'Recharge to avoid missed deliveries.',
              color: AppColors.danger,
              icon: Icons.account_balance_wallet_outlined,
            ),
            const SizedBox(height: 14),
          ],
          _tomorrowCard(),
          if (controller.bottlesDue > 0) ...[
            const SizedBox(height: 14),
            Notice(
              text: 'You have ${controller.bottlesDue} empty glass '
                  '${controller.bottlesDue == 1 ? 'bottle' : 'bottles'} to hand back to the rider.',
              color: AppColors.primary,
              icon: Icons.recycling_rounded,
            ),
          ],
          const SectionTitle(
            title: 'Your delivery streak',
            subtitle: 'Consecutive days with a successful delivery',
          ),
          _streakCard(),
          const SectionTitle(
            title: 'Fresh from our dairy',
            subtitle: 'Tap a product for photos, or add it to your next delivery',
          ),
          if (controller.products.isEmpty)
            const EmptyState(
              title: 'No products available',
              message: 'Please check again soon.',
            )
          else
            ...controller.products.map(_productCard),
          if (controller.visibleOffers.isNotEmpty) ...[
            const SectionTitle(
              title: 'Offers for you',
              subtitle: 'Applied automatically when you qualify',
            ),
            ...controller.visibleOffers.map(_offerCard),
          ],
          const SizedBox(height: 8),
          _helpTile(),
        ],
      );
    });
  }

  // ---------------------------------------------------------------- banner
  Widget _welcomeBanner() {
    final name = controller.userName;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1769AA), Color(0xFF3596D2)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -5,
            top: 20,
            child: Icon(Icons.water_drop_rounded, size: 105, color: Colors.white24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Pill(text: 'FRESH EVERY MORNING', color: Colors.white),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Log out',
                    onPressed: AuthService.signOut,
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name.isEmpty ? 'Good morning!' : 'Good morning, $name!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Fresh dairy delivered between 5 and 7 AM.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Text(
                controller.cutoffNote,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- updates
  Widget _updatesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grassLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_rounded, color: AppColors.grass),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Delivery updates',
                    style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
              ),
              TextButton(onPressed: controller.clearNotices, child: const Text('Clear')),
            ],
          ),
          for (final n in controller.notices)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(n, style: const TextStyle(fontSize: 12, color: AppColors.ink)),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- tomorrow
  Widget _tomorrowCard() {
    final date = controller.tomorrowKey;
    final status = controller.dayStatus(date);
    final lines = controller.orderLines(date);
    final locked = controller.isAfterCutoff;
    final canSkip = controller.sub.value != null &&
        status == 'pending' &&
        !locked &&
        controller.willDeliverOn(date);

    Widget body;
    if (status == 'skipped') {
      body = const Text('Skipped. You will not be charged.',
          style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w800));
    } else if (status == 'paused') {
      body = const Text('Your subscription is paused.',
          style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w800));
    } else if (lines.isEmpty) {
      body = const Text('No delivery planned.',
          style: TextStyle(color: AppColors.muted));
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(l,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.ink)),
            ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text("Tomorrow's delivery • ${Ist.pretty(date)}",
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.ink)),
              ),
              Pill(
                text: locked ? 'LOCKED' : 'OPEN',
                color: locked ? AppColors.danger : AppColors.grass,
              ),
            ],
          ),
          const SizedBox(height: 10),
          body,
          const SizedBox(height: 10),
          Text(
            locked
                ? 'Orders for tomorrow are locked (cutoff ${controller.cutoffText}). '
                    'New changes apply from ${Ist.pretty(controller.dayAfterKey)}.'
                : 'Orders lock in ${controller.cutoffCountdown} (at ${controller.cutoffText}).',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (canSkip) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: ConsumerActions.skip,
              icon: const Icon(Icons.skip_next_rounded),
              label: const Text('Skip tomorrow'),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- streak
  Widget _streakCard() {
    final next = controller.nextMilestone;
    final left = next - controller.streak;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 55,
                width: 55,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.flame,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${controller.streak} day streak',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      left > 0
                          ? '$left more ${left == 1 ? 'day' : 'days'} to your $next-day reward'
                          : 'Top milestone reached!',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: controller.milestoneProgress,
              minHeight: 8,
              backgroundColor: AppColors.border,
              color: AppColors.flame,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: ConsumerController.milestones.map((m) {
              final done = controller.badges.contains('streak_$m');
              return Expanded(
                child: Column(
                  children: [
                    Icon(
                      done ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                      color: done ? AppColors.warning : AppColors.muted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$m days',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: done ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                    Text(
                      done ? 'Earned' : (ConsumerController.milestoneRewards[m] ?? ''),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: done ? AppColors.grass : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Text(
            'A pause for a vacation keeps your streak. A missed or unpaid delivery resets it. '
            'Each reward is given once.',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- product
  Widget _productCard(Product product) {
    final adding = controller.addingProducts.contains(product.id);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.to(() => ProductDetailView(product: product)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 76,
                width: 76,
                color: AppColors.primaryLight,
                child: product.imageUrl.isEmpty
                    ? const Icon(Icons.local_drink_rounded, color: AppColors.primary, size: 35)
                    : Image.network(
                        product.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.local_drink_rounded,
                          color: AppColors.primary,
                          size: 35,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.imageUrls.length > 1
                        ? '${product.unit} • ${product.imageUrls.length} photos'
                        : product.unit,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '₹${product.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 84,
              child: ElevatedButton(
                onPressed: adding || !product.active ? null : () => ConsumerActions.addOn(product),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: adding
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('+ Add', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- offers
  Widget _offerCard(Offer o) {
    final used = controller.offerExhausted(o);
    final left = o.limitPerCustomer - controller.offerUsedCount(o);
    final text = o.description.isNotEmpty
        ? o.description
        : o.type == 'recharge_bonus'
            ? 'Recharge ₹${o.minRecharge.toStringAsFixed(0)} or more and get ₹${o.value.toStringAsFixed(0)} extra.'
            : o.type == 'first_week'
                ? 'New subscribers get ${o.value.toStringAsFixed(0)}% off the first 7 days.'
                : 'Valid until ${o.endDate}.';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: used ? AppColors.border : AppColors.grassLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.card_giftcard_rounded,
              color: used ? AppColors.muted : AppColors.grass, size: 32),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 6),
                Pill(
                  text: used ? 'ALREADY USED' : (left > 0 ? '$left USE LEFT' : 'AVAILABLE'),
                  color: used ? AppColors.muted : AppColors.grass,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- help
  Widget _helpTile() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.support_agent_rounded, color: AppColors.primary),
        title: const Text('Problem with a delivery?',
            style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Report spoilt, leaked or missed milk with a photo'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Get.to(() => const ComplaintView()),
      ),
    );
  }
}
