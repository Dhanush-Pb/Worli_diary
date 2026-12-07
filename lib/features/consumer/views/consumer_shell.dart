import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/product_details.dart';

class ConsumerShell extends StatefulWidget {
  const ConsumerShell({super.key});

  @override
  State<ConsumerShell> createState() => _ConsumerShellState();
}

class _ConsumerShellState extends State<ConsumerShell> {
  late final ConsumerController controller;
  int selectedIndex = 0;

  final pages = const [
    HomeView(),
    PlanView(),
    WalletView(),
    CalendarView(),
  ];

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<ConsumerController>()
        ? Get.find<ConsumerController>()
        : Get.put(ConsumerController());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) => setState(() => selectedIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.muted,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.local_drink_rounded),
              label: 'My Plan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Wallet',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: 'Calendar',
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// HOME
// ------------------------------------------------------------

class HomeView extends GetView<ConsumerController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return RefreshIndicator(
        onRefresh: () async {
          await controller.db.collection('products').get();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'GOOD DAY 👋',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Hello, ${controller.user['name'] ?? 'Customer'}',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.primaryLight,
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            _WalletSummary(
              balance: controller.balance,
              lowBalance: controller.lowBalance,
              onTap: () {
                Get.snackbar(
                  'Your wallet',
                  'Open the Wallet tab to view your balance.',
                );
              },
            ),

            const SizedBox(height: 16),

            _StreakCard(streak: controller.streak),

            const SizedBox(height: 22),

            _SectionHeader(
              title: 'Fresh from our dairy',
              subtitle: 'Choose your favourites for tomorrow',
            ),

            const SizedBox(height: 14),

            if (controller.isLoading.value)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(35),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (controller.products.isEmpty)
              const _EmptyView(
                icon: Icons.inventory_2_outlined,
                title: 'No products available',
                message: 'Please check again later.',
              )
            else
              ...controller.products.map(
                (product) => _ProductCard(
                  product: product,
                  isAdding:
                      controller.addingProducts.contains(product.id),
                  onAdd: () => controller.addOn(product.id),
                ),
              ),

            const SizedBox(height: 18),

            if (controller.offers.isNotEmpty) ...[
              const _SectionHeader(
                title: 'Special offers',
                subtitle: 'Offers available on your account',
              ),
              const SizedBox(height: 12),
              ...controller.offers.map(
                (offer) => _OfferCard(offer: offer),
              ),
            ],

            const SizedBox(height: 20),

            _SectionHeader(
              title: 'Your delivery',
              subtitle: 'Your upcoming delivery schedule',
            ),
            const SizedBox(height: 12),

            _InfoCard(
              icon: Icons.delivery_dining_rounded,
              title: 'Tomorrow’s delivery',
              subtitle: 'Morning delivery between 5 AM – 7 AM',
              trailing: Ist.pretty(controller.effectiveDate),
            ),
          ],
        ),
      );
    });
  }
}

// ------------------------------------------------------------
// MY PLAN
// ------------------------------------------------------------

class PlanView extends GetView<ConsumerController> {
  const PlanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final subscription = controller.sub.value;
      final product = subscription == null
          ? null
          : controller.productById(subscription.productId);

      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _PageHeading(
            title: 'My subscription',
            subtitle: 'Manage your daily dairy essentials',
          ),
          const SizedBox(height: 20),

          if (subscription == null)
            const _EmptyView(
              icon: Icons.local_drink_outlined,
              title: 'No active subscription',
              message: 'Choose a product from Home to start your plan.',
            )
          else ...[
            Container(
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
                    'ACTIVE PLAN',
                    style: TextStyle(
                      color: AppColors.grass,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product?.name ?? 'Product',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${subscription.qty} × ${product?.unit ?? ''}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const Divider(height: 28),
                  _DetailRow(
                    label: 'Frequency',
                    value: subscription.frequency,
                  ),
                  _DetailRow(
                    label: 'Daily cost',
                    value: '₹${controller.dailyCost.toStringAsFixed(2)}',
                  ),
                  _DetailRow(
                    label: 'Start date',
                    value: subscription.startDate,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            const _SectionHeader(
              title: 'Manage your plan',
              subtitle: 'Changes follow the daily cutoff time',
            ),

            const SizedBox(height: 12),

            _ActionTile(
              icon: Icons.exposure_plus_1_rounded,
              title: 'Change quantity',
              subtitle: 'Update the daily quantity',
              onTap: () => _changeQuantity(context, subscription.qty),
            ),

            _ActionTile(
              icon: Icons.skip_next_rounded,
              title: 'Skip next delivery',
              subtitle: 'Skip the next eligible delivery',
              onTap: () => _confirmSkip(context),
            ),

            _ActionTile(
              icon: Icons.beach_access_rounded,
              title: 'Vacation pause',
              subtitle: 'Pause deliveries for a date range',
              onTap: () => _pausePlan(context),
            ),

            if (subscription.pausedFrom != null)
              _ActionTile(
                icon: Icons.play_circle_outline_rounded,
                title: 'Resume subscription',
                subtitle: 'Restart your delivery plan',
                onTap: controller.resumeSubscription,
              ),

            const SizedBox(height: 15),

            _NoticeCard(text: controller.cutoffNote),
          ],
        ],
      );
    });
  }

  void _changeQuantity(BuildContext context, int current) {
    int quantity = current;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Change quantity'),
            content: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: quantity > 1
                      ? () => setState(() => quantity--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$quantity',
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => quantity++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: Get.back,
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Get.back();
                  controller.updateQuantity(quantity);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmSkip(BuildContext context) {
    Get.dialog(
      AlertDialog(
        title: const Text('Skip next delivery?'),
        content: Text(controller.cutoffNote),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.skipTomorrow();
            },
            child: const Text('Confirm skip'),
          ),
        ],
      ),
    );
  }

  Future<void> _pausePlan(BuildContext context) async {
    final from = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (from == null || !context.mounted) return;

    final to = await showDatePicker(
      context: context,
      firstDate: from,
      lastDate: from.add(const Duration(days: 90)),
      initialDate: from.add(const Duration(days: 2)),
    );

    if (to == null) return;

    controller.pauseSubscription(
      Ist.key(from),
      Ist.key(to),
    );
  }
}

// ------------------------------------------------------------
// WALLET
// ------------------------------------------------------------

class WalletView extends GetView<ConsumerController> {
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _PageHeading(
            title: 'My wallet',
            subtitle: 'Manage your dairy delivery balance',
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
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
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '₹${controller.balance.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _recharge(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Recharge wallet'),
                  ),
                ),
              ],
            ),
          ),

          if (controller.lowBalance) ...[
            const SizedBox(height: 14),
            const _NoticeCard(
              text: 'Your balance is below two days of subscription cost. Recharge to avoid delivery interruptions.',
              warning: true,
            ),
          ],

          const SizedBox(height: 26),

          const _SectionHeader(
            title: 'Transaction history',
            subtitle: 'Your wallet activity',
          ),

          const SizedBox(height: 12),

          if (controller.txns.isEmpty)
            const _EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No transactions yet',
              message: 'Your wallet transactions will appear here.',
            )
          else
            ...controller.txns.map((txn) {
              final isCredit = txn.type.toLowerCase() == 'credit' ||
                  txn.type.toLowerCase() == 'recharge' ||
                  txn.type.toLowerCase() == 'offer';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: isCredit
                          ? AppColors.grassLight
                          : AppColors.primaryLight,
                      child: Icon(
                        isCredit
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        color: isCredit
                            ? AppColors.grass
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            txn.description,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            txn.timestamp == null
                                ? 'Transaction'
                                : Ist.pretty(
                                    Ist.key(txn.timestamp!),
                                  ),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${isCredit ? '+' : '-'}₹${txn.amount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: isCredit
                            ? AppColors.grass
                            : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      );
    });
  }

  void _recharge(BuildContext context) {
    final amountController = TextEditingController(text: '500');

    Get.dialog(
      AlertDialog(
        title: const Text('Recharge wallet'),
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            prefixText: '₹ ',
            labelText: 'Recharge amount',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount =
                  double.tryParse(amountController.text.trim()) ?? 0;

              if (amount < 1) {
                Get.snackbar('Invalid amount', 'Enter a valid amount.');
                return;
              }

              Get.back();
              controller.recharge(amount);
            },
            child: const Text('Demo recharge'),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// CALENDAR
// ------------------------------------------------------------

class CalendarView extends GetView<ConsumerController> {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sorted = [...controller.deliveries]
        ..sort((a, b) => b.date.compareTo(a.date));

      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _PageHeading(
            title: 'Delivery calendar',
            subtitle: 'Track your daily milk deliveries',
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primary,
                  size: 32,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Morning delivery',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Expected between 5 AM and 7 AM',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const _SectionHeader(
            title: 'Delivery history',
            subtitle: 'Your recent delivery records',
          ),

          const SizedBox(height: 12),

          if (sorted.isEmpty)
            const _EmptyView(
              icon: Icons.calendar_today_outlined,
              title: 'No delivery records',
              message: 'Your delivery history will appear here.',
            )
          else
            ...sorted.map((delivery) {
              final status = delivery.status.toLowerCase();

              final color = status == 'delivered'
                  ? AppColors.grass
                  : status == 'skipped'
                      ? AppColors.warning
                      : status == 'not_delivered'
                          ? AppColors.danger
                          : AppColors.muted;

              final icon = status == 'delivered'
                  ? Icons.check_circle_rounded
                  : status == 'skipped'
                      ? Icons.skip_next_rounded
                      : status == 'not_delivered'
                          ? Icons.cancel_rounded
                          : Icons.pending_actions_rounded;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(icon, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            delivery.productName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${Ist.pretty(delivery.date)} • Qty ${delivery.quantity}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                          if (delivery.reason!.isNotEmpty)
                            Text(
                              delivery.reason!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      status.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      );
    });
  }
}

// ------------------------------------------------------------
// REUSABLE UI COMPONENTS
// ------------------------------------------------------------

class _PageHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PageHeading({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _WalletSummary extends StatelessWidget {
  final double balance;
  final bool lowBalance;
  final VoidCallback onTap;

  const _WalletSummary({
    required this.balance,
    required this.lowBalance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'WALLET BALANCE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '₹${balance.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (lowBalance)
                    const Text(
                      'Low balance — please recharge',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 34,
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final int streak;

  const _StreakCard({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: AppColors.warning,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$streak day streak',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Keep your delivery streak going!',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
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

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool isAdding;
  final VoidCallback onAdd;

  const _ProductCard({
    required this.product,
    required this.isAdding,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.to(() => ProductDetailView(product: product)),
      child: Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 90,
              height: 95,
              color: AppColors.primaryLight,
              child: product.imageUrl.isNotEmpty
                  ? Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.local_drink_rounded,
                        color: AppColors.primary,
                        size: 35,
                      ),
                    )
                  : const Icon(
                      Icons.local_drink_rounded,
                      color: AppColors.primary,
                      size: 35,
                    ),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  product.imageUrls.length > 1
                      ? '${product.unit} • ${product.imageUrls.length} photos'
                      : product.unit,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${product.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          SizedBox(
            width: 94,
            child: ElevatedButton(
              onPressed: isAdding ? null : onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isAdding
                  ? const SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      '+ Tomorrow',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    ));
  }
}

class _OfferCard extends StatelessWidget {
  final Offer offer;

  const _OfferCard({required this.offer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grassLight,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.card_giftcard_rounded,
            color: AppColors.grass,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  offer.description,
                  style: const TextStyle(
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

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 29),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            trailing,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final String text;
  final bool warning;

  const _NoticeCard({
    required this.text,
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = warning ? AppColors.warning : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyView({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}