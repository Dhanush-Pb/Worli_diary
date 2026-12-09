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

  static const _heroImage =
      'https://images.unsplash.com/photo-1500595046743-cd271d694d30?auto=format&fit=crop&w=1000&q=70';
  static const _cowImage =
      'https://images.unsplash.com/photo-1570042225831-d98fa7577f1e?auto=format&fit=crop&w=1000&q=70';

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
        children: [
          _welcomeBanner(),
          const SizedBox(height: 14),
          _trustStrip(),
          const SectionTitle(
            title: 'Fresh from our dairy',
            subtitle: 'Swipe to explore. Tap a product for photos, or add it to your next delivery',
          ),
          if (controller.products.isEmpty)
            const EmptyState(
              title: 'No products available',
              message: 'Please check again soon.',
            )
          else
            _productCarousel(),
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
          if (controller.visibleOffers.isNotEmpty) ...[
            const SectionTitle(
              title: 'Offers for you',
              subtitle: 'Applied automatically when you qualify',
            ),
            ...controller.visibleOffers.map(_offerCard),
          ],
          const SectionTitle(
            title: 'Your delivery streak',
            subtitle: 'Consecutive days with a successful delivery',
          ),
          _streakCard(),
          const SizedBox(height: 14),
          _farmStory(),
          const SizedBox(height: 8),
          _helpTile(),
        ],
      );
    });
  }

  // ---------------------------------------------------------------- banner
  Widget _welcomeBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        height: 215,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF155477), Color(0xFF3596D2)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              _heroImage,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              loadingBuilder: (c, child, p) => p == null ? child : const SizedBox.shrink(),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Color(0xCC0B2E45)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Pill(text: 'FARM FRESH \u2022 A2 MILK', color: Colors.white),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Log out',
                        onPressed: AuthService.signOut,
                        icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Text(
                    'Hello, Consumer! \u{1F44B}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pure desi cow milk, at your door between 5 and 7 AM.',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.schedule_rounded, color: Colors.white, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            controller.cutoffNote,
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- trust strip
  Widget _trustStrip() {
    Widget chip(IconData icon, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(height: 4),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        chip(Icons.grass_rounded, 'Grass-fed\ndesi cows'),
        const SizedBox(width: 8),
        chip(Icons.local_drink_rounded, 'Glass\nbottles'),
        const SizedBox(width: 8),
        chip(Icons.wb_twilight_rounded, 'Delivered\n5 to 7 AM'),
        const SizedBox(width: 8),
        chip(Icons.verified_rounded, 'No\nadulteration'),
      ],
    );
  }

  // ---------------------------------------------------------------- farm story
  Widget _farmStory() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 150,
        color: AppColors.cream,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              _cowImage,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xE6155477), Color(0x33155477)],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('From our farm to your doorstep',
                      style: TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  SizedBox(height: 6),
                  SizedBox(
                    width: 220,
                    child: Text(
                      'Milked fresh every morning, packed in glass and delivered before you wake up.',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- product carousel
  Widget _productCarousel() {
    final list = controller.products.toList();
    return SizedBox(
      height: 300,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _productCard(list[i]),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.to(() => ProductDetailView(product: product)),
      child: Container(
        width: 190,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 5)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: Container(
                height: 135,
                width: double.infinity,
                color: AppColors.primaryLight,
                child: product.imageUrl.isEmpty
                    ? const Icon(Icons.local_drink_rounded, color: AppColors.primary, size: 45)
                    : Image.network(
                        product.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.local_drink_rounded,
                          color: AppColors.primary,
                          size: 45,
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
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
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(product.unit,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '\u20B9${product.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Obx(() {
                    final adding = controller.addingProducts.contains(product.id);
                    return SizedBox(
                      width: 76,
                      child: ElevatedButton(
                        onPressed: adding || !product.active
                            ? null
                            : () => ConsumerActions.addOn(product),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        child: adding
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('+ Add', style: TextStyle(fontSize: 12)),
                      ),
                    );
                  }),
                ],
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