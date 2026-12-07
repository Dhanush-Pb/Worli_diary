import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';
import 'package:worli_dairy/shared/widgets/widgets.dart' hide Notice, EmptyState, Pill;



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
            const Notice(
              text: 'Your wallet balance is running low. Recharge to avoid missed deliveries.',
              color: AppColors.danger,
              icon: Icons.account_balance_wallet_outlined,
            ),

          const SectionTitle(
            title: 'Your delivery streak',
            subtitle: 'Keep your daily deliveries going!',
          ),

          _streakCard(),

          const SectionTitle(
            title: 'Fresh from our dairy',
            subtitle: 'Choose your favourite dairy products',
          ),

          if (controller.products.isEmpty)
            const EmptyState(
              title: 'No products available',
              message: 'Please check again soon.',
            )
          else
            ...controller.products.map(
              (product) => _productCard(product),
            ),

          const SectionTitle(
            title: 'Rewards and offers',
            subtitle: 'Enjoy more with every delivery',
          ),

          _offerCard(),
        ],
      );
    });
  }

  Widget _welcomeBanner() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1769AA),
            Color(0xFF3596D2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -5,
            top: 0,
            child: Icon(
              Icons.water_drop_rounded,
              size: 105,
              color: Colors.white24,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Pill(
                text: 'FRESH EVERY MORNING',
                color: Colors.white,
              ),
              const SizedBox(height: 16),
              const Text(
                'Good food.\nFresh beginnings.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Fresh dairy products delivered to your doorstep.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                'Tomorrow: ${controller.cutoffText}',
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

  Widget _streakCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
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
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const Text(
                  'Your consistency earns rewards',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.emoji_events_rounded,
            color: AppColors.warning,
            size: 27,
          ),
        ],
      ),
    );
  }

  Widget _productCard(Product product) {
    final adding = controller.addingProducts.contains(product.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            height: 68,
            width: 68,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.local_drink_rounded,
              color: AppColors.primary,
              size: 35,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.unit,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 7),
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
            width: 105,
            child: ElevatedButton(
              onPressed: adding || !product.active
                  ? null
                  : () => controller.addOn(product.id),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: adding
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      '+1 Tomorrow',
                      style: TextStyle(fontSize: 11),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _offerCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.grassLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.card_giftcard_rounded,
            color: AppColors.grass,
            size: 35,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fresh rewards await!',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Subscribe and enjoy exclusive dairy offers.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}