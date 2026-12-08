import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/consumer_actions.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';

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

// =====================================================================
// Create a subscription
// =====================================================================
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
  DateTime? picked; // null = first available date
  final weekdays = <int>{};

  String _startKey(ConsumerController c) {
    final k = picked == null ? c.effectiveDate : Ist.key(picked!);
    // never earlier than the first date a change can apply to (cutoff rule)
    return k.compareTo(c.effectiveDate) < 0 ? c.effectiveDate : k;
  }

  String? _firstDelivery(String start) {
    for (var i = 0; i < 14; i++) {
      final d = Ist.addDays(start, i);
      if (ConsumerController.scheduleMatches(frequency, weekdays.toList(), start, d)) {
        return d;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Obx(() {
      final list = c.subscribableProducts;
      final product = list.firstWhereOrNull((p) => p.id == productId);
      final start = _startKey(c);
      final first = _firstDelivery(start);
      final needsWeekdays = frequency == 'weekdays' && weekdays.isEmpty;
      final canStart = product != null && !needsWeekdays && c.hasAddress && first != null;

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
              value: product?.id,
              isExpanded: true,
              decoration: const InputDecoration(hintText: 'Choose dairy product'),
              items: list.map((p) {
                return DropdownMenuItem(
                  value: p.id,
                  child: Text('${p.name} (${p.unit}) • ₹${p.price.toStringAsFixed(0)}'),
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
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: qty < 10 ? () => setState(() => qty++) : null,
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
                DropdownMenuItem(value: 'alternate', child: Text('Alternate days')),
                DropdownMenuItem(value: 'weekdays', child: Text('Selected weekdays')),
              ],
              onChanged: (v) => setState(() => frequency = v ?? 'daily'),
            ),
            if (frequency == 'weekdays') ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                children: List.generate(7, (i) {
                  final day = i + 1;
                  final selected = weekdays.contains(day);
                  return FilterChip(
                    label: Text(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i]),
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
                final firstDate = Ist.localDate(c.effectiveDate);
                final date = await showDatePicker(
                  context: context,
                  initialDate: Ist.localDate(start),
                  firstDate: firstDate,
                  lastDate: firstDate.add(const Duration(days: 365)),
                );
                if (date != null) setState(() => picked = date);
              },
              icon: const Icon(Icons.calendar_today_rounded),
              label: Text(Ist.pretty(start)),
            ),
            const SizedBox(height: 6),
            Text(
              c.isAfterCutoff
                  ? 'The ${c.cutoffText} cutoff has passed, so the earliest start is ${Ist.pretty(c.dayAfterKey)}.'
                  : 'The earliest start is tomorrow (order before ${c.cutoffText}).',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (product != null) ..._summary(c, product, start, first),
            if (!c.hasAddress) ...[
              const SizedBox(height: 12),
              const Notice(
                text: 'Add your delivery address in the Delivery profile below, then start your plan.',
                color: AppColors.danger,
                icon: Icons.location_off_outlined,
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: !canStart
                    ? null
                    : () => c.saveSubscription(
                          productId: product!.id,
                          quantity: qty,
                          frequency: frequency,
                          weekdays: weekdays.toList()..sort(),
                          startDate: start,
                        ),
                child: const Text('Start subscription'),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Price, first delivery, offer saving and wallet check, shown BEFORE the customer commits.
  List<Widget> _summary(ConsumerController c, Product p, String start, String? first) {
    final cost = p.price * qty;
    final days = weekdays.toList();
    final nWeek = c.deliveriesInFirstWeek(frequency: frequency, weekdays: days, startDate: start);
    final saving = c.estimateFirstWeekSaving(
      product: p,
      qty: qty,
      frequency: frequency,
      weekdays: days,
      startDate: start,
    );
    final covers = cost <= 0 ? 0 : (c.balance / cost).floor();
    return [
      const SizedBox(height: 16),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('₹${cost.toStringAsFixed(0)} per delivery',
                style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
            const SizedBox(height: 4),
            Text(first == null ? 'Pick at least one weekday.' : 'First delivery: ${Ist.pretty(first)}',
                style: const TextStyle(fontSize: 12)),
            Text('$nWeek ${nWeek == 1 ? 'delivery' : 'deliveries'} in the first 7 days',
                style: const TextStyle(fontSize: 12)),
            if (saving > 0) ...[
              const SizedBox(height: 6),
              Text(
                'Offer: ${c.firstWeekOffer?.title ?? 'First week offer'} — you save about ₹${saving.toStringAsFixed(0)}',
                style: const TextStyle(color: AppColors.grass, fontWeight: FontWeight.w900),
              ),
              const Text(
                'The exact saving is calculated when we deliver and shown on your wallet statement.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              covers >= 2
                  ? 'Your wallet (₹${c.balance.toStringAsFixed(0)}) covers about $covers deliveries.'
                  : 'Your wallet (₹${c.balance.toStringAsFixed(0)}) covers less than 2 deliveries. Recharge from the Wallet tab.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: covers >= 2 ? AppColors.muted : AppColors.danger,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

// =====================================================================
// Manage an existing subscription
// =====================================================================
class _ManageSubscription extends StatelessWidget {
  final ConsumerController controller;
  final Subscription subscription;

  const _ManageSubscription({
    required this.controller,
    required this.subscription,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller;
      final s = c.sub.value ?? subscription;
      final product = c.productById(s.productId);
      final pause = c.pauseLabel;
      final next = c.nextDeliveryDate;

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
                Pill(
                  text: pause ?? 'ACTIVE',
                  color: pause != null ? AppColors.warning : AppColors.grass,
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
            Text('Quantity: ${s.qty}'),
            Text('Frequency: ${_frequencyLabel(s)}'),
            Text('Start date: ${Ist.pretty(s.startDate)}'),
            if (product != null)
              Text('Cost per delivery: ₹${(product.price * s.qty).toStringAsFixed(0)}'),
            Text(next == null ? 'Next delivery: none planned' : 'Next delivery: ${Ist.pretty(next)}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            if (pause != null && (s.pausedFrom ?? '').isNotEmpty && (s.pausedTo ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Paused ${Ist.pretty(s.pausedFrom!)} to ${Ist.pretty(s.pausedTo!)}',
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            const Divider(height: 28),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.skip_next_rounded, color: AppColors.primary),
              title: const Text('Skip tomorrow'),
              subtitle: Text(c.isAfterCutoff
                  ? 'Locked for tomorrow. Skips apply from ${Ist.pretty(c.dayAfterKey)}'
                  : 'Skip your next scheduled delivery'),
              onTap: ConsumerActions.skip,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.pause_circle_outline_rounded, color: AppColors.warning),
              title: const Text('Pause for a vacation'),
              subtitle: const Text('Pick a date range. Your streak is kept.'),
              onTap: () => _pickPauseDates(context),
            ),
            if (pause != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.play_circle_outline_rounded, color: AppColors.grass),
                title: const Text('Resume subscription'),
                subtitle: Text('Restarts from ${Ist.pretty(c.effectiveDate)}'),
                onTap: () async {
                  final ok = await ConsumerActions.confirm(
                    title: 'Resume deliveries?',
                    message: 'Deliveries restart from ${Ist.pretty(c.effectiveDate)}.',
                    confirmText: 'Resume',
                  );
                  if (ok) c.resumeSubscription();
                },
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Change quantity'),
              subtitle: Text('New quantity applies from ${Ist.pretty(c.effectiveDate)}'),
              onTap: () => _changeQuantity(context, s, product),
            ),
          ],
        ),
      );
    });
  }

  static String _frequencyLabel(Subscription s) {
    switch (s.frequency) {
      case 'alternate':
        return 'Alternate days';
      case 'weekdays':
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final days = s.weekdays.where((d) => d >= 1 && d <= 7).map((d) => names[d - 1]);
        return days.join(', ');
      default:
        return 'Every day';
    }
  }

  Future<void> _pickPauseDates(BuildContext context) async {
    final first = Ist.localDate(controller.effectiveDate);
    final range = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: first.add(const Duration(days: 365)),
      helpText: 'Pause deliveries',
      saveText: 'Next',
    );
    if (range == null) return;

    final from = Ist.key(range.start);
    final to = Ist.key(range.end);
    if (Ist.daysBetween(from, to) > 90) {
      Get.snackbar('Too long', 'You can pause for up to 90 days at a time.');
      return;
    }
    final ok = await ConsumerActions.confirm(
      title: 'Pause deliveries?',
      message: 'No deliveries and no charges from ${Ist.pretty(from)} to ${Ist.pretty(to)}.\n\n'
          'Deliveries restart on ${Ist.pretty(Ist.addDays(to, 1))}. Your streak is kept.',
      confirmText: 'Pause',
    );
    if (ok) controller.pauseSubscription(from, to);
  }

  Future<void> _changeQuantity(BuildContext context, Subscription s, Product? product) async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        int value = s.qty;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Change quantity'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: value > 1 ? () => setDialogState(() => value--) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      Text(
                        '$value',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        onPressed: value < 10 ? () => setDialogState(() => value++) : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  if (product != null)
                    Text('₹${(product.price * value).toStringAsFixed(0)} per delivery',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                    'Applies from ${Ist.pretty(controller.effectiveDate)}.'
                    '${controller.isAfterCutoff ? '\nThe ${controller.cutoffText} cutoff has passed, so tomorrow stays as it is.' : ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: value == s.qty ? null : () => Navigator.pop(context, value),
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

// =====================================================================
// Delivery profile (address, phone, delivery instructions)
// =====================================================================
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
  late final Worker _worker;
  bool _filled = false;

  static const _quick = [
    'Ring the bell',
    'Do not ring the bell',
    'Leave at the door',
    'Hang the bag on the gate',
  ];

  void _prefill(Map<String, dynamic> u) {
    if (_filled || u.isEmpty) return;
    _filled = true;
    name.text = u['name']?.toString() ?? '';
    phone.text = u['phone']?.toString() ?? '';
    address.text = u['address']?.toString() ?? '';
    instructions.text = u['deliveryInstructions']?.toString() ?? '';
  }

  @override
  void initState() {
    super.initState();
    final c = Get.find<ConsumerController>();
    _prefill(c.user);
    _worker = ever(c.user, (m) => _prefill(Map<String, dynamic>.from(m as Map)));
  }

  @override
  void dispose() {
    _worker.dispose();
    name.dispose();
    phone.dispose();
    address.dispose();
    instructions.dispose();
    super.dispose();
  }

  void _addQuick(String text) {
    final t = instructions.text.trim();
    if (t.toLowerCase().contains(text.toLowerCase())) return;
    setState(() => instructions.text = t.isEmpty ? text : '$t, $text');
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
            readOnly: true, // the phone number is the login, it cannot be edited here
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number (login)',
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
              hintText: 'e.g. Ring the bell, leave at the door, hang on the gate',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final q in _quick)
                  ActionChip(label: Text(q, style: const TextStyle(fontSize: 12)), onPressed: () => _addQuick(q)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (address.text.trim().isEmpty) {
                  Get.snackbar('Address needed', 'Please enter your delivery address.');
                  return;
                }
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
