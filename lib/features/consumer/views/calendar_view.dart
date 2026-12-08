import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/complaint_view.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  final controller = Get.find<ConsumerController>();
  late DateTime _month = DateTime(Ist.now().year, Ist.now().month, 1);

  static const _names = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  Color _color(String? status) {
    switch (status) {
      case 'delivered':
        return AppColors.grass;
      case 'skipped':
        return AppColors.warning;
      case 'not_delivered':
        return AppColors.danger;
      case 'paused':
        return AppColors.muted;
      case 'pending':
        return AppColors.primary;
      default:
        return AppColors.background;
    }
  }

  String _label(String s) => {
        'delivered': 'Delivered',
        'skipped': 'Skipped',
        'not_delivered': 'Not delivered',
        'paused': 'Paused',
        'pending': 'Scheduled',
      }[s] ?? s;

  String _reasonText(String? r) {
    if (r == null || r.isEmpty) return '';
    if (r == 'missed_delivery_window') return 'missed delivery window';
    return r.replaceAll('_', ' ');
  }

  /// Bottom sheet with the details of one day.
  void _showDay(String key) {
    final status = controller.dayStatus(key);
    final lines = controller.orderLines(key);
    final docs = controller.deliveriesOn(key);
    final doc = docs.isEmpty ? null : docs.first;
    final reason = _reasonText(docs.firstWhereOrNull((d) => (d.reason ?? '').isNotEmpty)?.reason);
    final canReport = status == 'delivered' || status == 'not_delivered';

    Get.bottomSheet(
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(Ist.pretty(key),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)),
                  ),
                  if (status != null) Pill(text: _label(status).toUpperCase(), color: _color(status)),
                ],
              ),
              const SizedBox(height: 12),
              if (status == null)
                const Text('No delivery on this day.', style: TextStyle(color: AppColors.muted))
              else if (status == 'skipped')
                const Text('You skipped this delivery. You are not charged.')
              else if (status == 'paused')
                const Text('Your subscription is paused on this day. You are not charged.')
              else ...[
                for (final l in lines)
                  Text(l, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                if (status == 'not_delivered')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      reason.isEmpty
                          ? 'Not delivered. You are not charged.'
                          : 'Not delivered: $reason. You are not charged.',
                      style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                    ),
                  ),
                if (status == 'pending')
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Arrives between 5 and 7 AM.',
                        style: TextStyle(color: AppColors.muted)),
                  ),
              ],
              if (canReport) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () {
                    Get.back();
                    Get.to(() => ComplaintView(delivery: doc));
                  },
                  icon: const Icon(Icons.report_gmailerrorred_outlined),
                  label: const Text('Report a problem'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final days = DateTime(_month.year, _month.month + 1, 0).day;
      final offset = _month.weekday - 1;
      final today = controller.todayKey;

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          const Text(
            'Delivery calendar',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          const Text('Delivered, skipped or not delivered. Tap a day for details.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1, 1)),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      '${_names[_month.month - 1]} ${_month.year}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1, 1)),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      .map((d) => SizedBox(
                            width: 34,
                            child: Center(
                              child: Text(d,
                                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w800)),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: offset + days,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 5,
                  ),
                  itemBuilder: (context, index) {
                    if (index < offset) return const SizedBox();
                    final day = index - offset + 1;
                    final key = Ist.key(DateTime(_month.year, _month.month, day));
                    final status = controller.dayStatus(key);
                    final filled = status != null;

                    return InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () => _showDay(key),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _color(status),
                          borderRadius: BorderRadius.circular(11),
                          border: key == today ? Border.all(color: AppColors.ink, width: 2) : null,
                        ),
                        child: Center(
                          child: Text(
                            '$day',
                            style: TextStyle(
                              color: filled ? Colors.white : AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SectionTitle(title: 'Legend'),
          Wrap(
            spacing: 15,
            runSpacing: 10,
            children: [
              for (final s in ['delivered', 'skipped', 'not_delivered', 'paused', 'pending'])
                _Legend(color: _color(s), text: _label(s)),
            ],
          ),
          const SectionTitle(title: 'Recent deliveries'),
          if (controller.deliveries.isEmpty)
            const EmptyState(
              title: 'No delivery history',
              message: 'Your delivery records will appear here.',
            )
          else
            ...controller.deliveries
                .where((d) => d.status != 'pending' || d.date.compareTo(today) >= 0)
                .take(30)
                .map(_deliveryTile),
        ],
      );
    });
  }

  Widget _deliveryTile(Delivery d) {
    final color = _color(d.status);
    final what = d.items.isNotEmpty
        ? d.items.map((i) => '${i['qty'] ?? i['quantity'] ?? 1} × ${i['name'] ?? 'Item'}').join(', ')
        : '${d.quantity} × ${d.productName}';
    final reason = _reasonText(d.reason);
    return Card(
      child: ListTile(
        onTap: () => _showDay(d.date),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(.12),
          child: Icon(Icons.local_shipping_outlined, color: color),
        ),
        title: Text(Ist.pretty(d.date), style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(
          d.status == 'not_delivered' && reason.isNotEmpty ? '$what • $reason' : what,
        ),
        trailing: Pill(text: _label(d.status).toUpperCase(), color: color),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;

  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ],
    );
  }
}
