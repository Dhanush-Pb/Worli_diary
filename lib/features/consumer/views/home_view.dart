import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/svg_art.dart';
import '../../../shared/widgets/widgets.dart';
import '../controllers/consumer_controller.dart';

class HomeView extends GetView<ConsumerController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        final c = controller;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                SvgArt.draw(SvgArt.flame, size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${c.streak} day streak',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                    const Text('Successful deliveries in a row', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, children: [
                      for (final m in const [7, 30, 90])
                        Pill('${m}d${c.badges.contains('$m') ? ' ✓' : ''}',
                            c.badges.contains('$m') ? AppColors.flame : Colors.white),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
          if (c.lowBalance)
            Notice('Balance ₹${c.balance.toStringAsFixed(0)} covers less than 2 days. Recharge in the Wallet tab.',
                AppColors.danger, icon: Icons.warning_amber),
          if (c.firstWeekOffer != null && c.sub.value == null)
            Notice(c.firstWeekOffer!.title, AppColors.grass, icon: Icons.local_offer),
          const SizedBox(height: 8),
          Text('Our products',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          if (c.products.isEmpty) const SizedBox(height: 200, child: EmptyState('No products yet')),
          for (final p in c.products)
            Card(
              child: ListTile(
                leading: SvgArt.draw(SvgArt.forCategory(p.category), size: 42),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${p.unit} • ₹${p.price.toStringAsFixed(0)}'),
                trailing: TextButton(onPressed: () => c.addOn(p.id), child: const Text('+1 tomorrow')),
              ),
            ),
          const Padding(
              padding: EdgeInsets.all(8),
              child: Text("'+1 tomorrow' adds a one-time item to tomorrow's delivery.",
                  style: TextStyle(fontSize: 12))),
        ]);
      });
}
