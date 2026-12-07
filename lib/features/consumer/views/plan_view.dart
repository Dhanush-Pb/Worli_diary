import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';
import 'package:worli_dairy/shared/widgets/widgets.dart' hide Notice, Pill;



class PlanView extends GetView<ConsumerController> {
  const PlanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sub = controller.sub.value;

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          const Text(
            'My subscription',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your daily dairy delivery',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),

          Notice(
            text: controller.cutoffNote,
            icon: Icons.access_time_rounded,
          ),

          if (sub == null)
            _SubscriptionForm(controller: controller)
          else
            _ManageSubscription(
              controller: controller,
              subscription: sub,
            ),

          const SectionTitle(title: 'Delivery profile'),
          const _ProfileForm(),
        ],
      );
    });
  }
}

class _SubscriptionForm extends StatefulWidget {
  final ConsumerController controller;

  const _SubscriptionForm({required this.controller});

  @override
  State<_SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends State<_SubscriptionForm> {
  String? productId;
  int qty = 1;
  String frequency = 'daily';
  DateTime startDate = Ist.now();
  final weekdays = <int>{};

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Start a subscription',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 18),

          const Text('Select product'),
          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            value: productId,
            isExpanded: true,
            decoration: const InputDecoration(
              hintText: 'Choose dairy product',
            ),
            items: c.products.map((p) {
              return DropdownMenuItem(
                value: p.id,
                child: Text('${p.name} • ₹${p.price}'),
              );
            }).toList(),
            onChanged: (v) => setState(() => productId = v),
          ),

          const SizedBox(height: 18),
          const Text('Quantity'),
          const SizedBox(height: 8),

          Row(
            children: [
              IconButton.filledTonal(
                onPressed: qty > 1 ? () => setState(() => qty--) : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Text(
                  '$qty',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => qty++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Text('Delivery frequency'),
          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            value: frequency,
            decoration: const InputDecoration(),
            items: const [
              DropdownMenuItem(value: 'daily', child: Text('Every day')),
              DropdownMenuItem(
                value: 'alternate',
                child: Text('Alternate days'),
              ),
              DropdownMenuItem(
                value: 'weekdays',
                child: Text('Selected weekdays'),
              ),
            ],
            onChanged: (v) {
              setState(() {
                frequency = v ?? 'daily';
              });
            },
          ),

          if (frequency == 'weekdays') ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              children: List.generate(7, (i) {
                final day = i + 1;
                final selected = weekdays.contains(day);
                return FilterChip(
                  label: Text(
                    ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i],
                  ),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      v ? weekdays.add(day) : weekdays.remove(day);
                    });
                  },
                );
              }),
            ),
          ],

          const SizedBox(height: 18),
          const Text('Start date'),
          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: startDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(
                  const Duration(days: 365),
                ),
              );
              if (date != null) setState(() => startDate = date);
            },
            icon: const Icon(Icons.calendar_today_rounded),
            label: Text(Ist.key(startDate)),
          ),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: productId == null ||
                      (frequency == 'weekdays' && weekdays.isEmpty)
                  ? null
                  : () => c.saveSubscription(
                        productId: productId!,
                        quantity: qty,
                        frequency: frequency,
                        weekdays: weekdays.toList()..sort(),
                        startDate: Ist.key(startDate),
                      ),
              child: const Text('Start subscription'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageSubscription extends StatelessWidget {
  final ConsumerController controller;
  final Subscription subscription;

  const _ManageSubscription({
    required this.controller,
    required this.subscription,
  });

  @override
  Widget build(BuildContext context) {
    final product = controller.productById(subscription.productId);

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Active subscription',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Pill(
                text: 'ACTIVE',
                color: AppColors.grass,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            product?.name ?? 'Dairy product',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text('Quantity: ${subscription.qty}'),
          Text('Frequency: ${subscription.frequency}'),
          Text('Start date: ${subscription.startDate}'),
          const Divider(height: 28),

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.skip_next_rounded,
              color: AppColors.primary,
            ),
            title: const Text('Skip tomorrow'),
            subtitle: const Text('Skip your next scheduled delivery'),
            onTap: () => controller.skipTomorrow(),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.pause_circle_outline_rounded,
              color: AppColors.warning,
            ),
            title: const Text('Pause subscription'),
            subtitle: const Text('Pause your delivery temporarily'),
            onTap: () => _pickPauseDates(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.play_circle_outline_rounded,
              color: AppColors.grass,
            ),
            title: const Text('Resume subscription'),
            onTap: () => controller.resumeSubscription(),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Change quantity'),
            onTap: () => _changeQuantity(context),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPauseDates(BuildContext context) async {
    final from = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
      helpText: 'Pause from',
    );

    if (from == null || !context.mounted) return;

    final to = await showDatePicker(
      context: context,
      firstDate: from,
      lastDate: from.add(const Duration(days: 90)),
      initialDate: from.add(const Duration(days: 2)),
      helpText: 'Pause until',
    );

    if (to == null) return;

    controller.pauseSubscription(Ist.key(from), Ist.key(to));
  }

  Future<void> _changeQuantity(BuildContext context) async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        int value = subscription.qty;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Change quantity'),
              content: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: value > 1
                        ? () => setDialogState(() => value--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setDialogState(() => value++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, value),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) controller.updateQuantity(result);
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm();

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final instructions = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: address,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Delivery address',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: instructions,
            decoration: const InputDecoration(
              labelText: 'Delivery instructions',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
            onPressed: () {
              Get.find<ConsumerController>().saveProfile(
                name.text,
                phone.text,
                address.text,
                instructions: instructions.text,
              );
            },
            child: const Text('Save profile'),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: AppColors.border),
  );
}