import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/auth_service.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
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
          if (controller.lowBalance)
            Notice(
              text: 'Your wallet covers only ${controller.deliveriesCovered} '
                  'more ${controller.deliveriesCovered == 1 ? 'delivery' : 'deliveries'}. '
                  'Recharge to avoid missed deliveries.',
              color: AppColors.danger,
              icon: Icons.account_balance_wallet_outlined,
            ),
          const SectionTitle(
            title: 'Your delivery streak',
            subtitle: 'Consecutive days with a successful delivery',
          ),
          _streakCard(),
          const SectionTitle(
            title: 'Fresh from our dairy',
            subtitle: 'Tap a product for photos and details',
          ),
          if (controller.products.isEmpty)
            const EmptyState(
              title: 'No products available',
              message: 'Please check again soon.',
            )
          else
            ...controller.products.map(_productCard),
          if (controller.offers.isNotEmpty) ...[
            const SectionTitle(
              title: 'Offers for you',
              subtitle: 'Applied automatically when you qualify',
            ),
            ...controller.offers.map(_offerCard),
          ],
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
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Text(
            'A pause for a vacation keeps your streak. A missed or unpaid delivery resets it.',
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
              width: 92,
              child: ElevatedButton(
                onPressed: adding || !product.active ? null : () => controller.addOn(product.id),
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
                    : const Text('+1 Tomorrow', style: TextStyle(fontSize: 11)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- offers
  Widget _offerCard(Offer o) {
    final text = o.description.isNotEmpty
        ? o.description
        : o.type == 'recharge_bonus'
            ? 'Recharge ₹${o.minRecharge.toStringAsFixed(0)} or more and get ₹${o.value.toStringAsFixed(0)} extra.'
            : 'Valid until ${o.endDate}.';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grassLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.card_giftcard_rounded, color: AppColors.grass, size: 32),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}