import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final days = DateTime(_month.year, _month.month + 1, 0).day;
      final offset = _month.weekday - 1;
      final today = Ist.today();

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          const Text(
            'Delivery calendar',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          const Text('Delivered, skipped or not delivered', style: TextStyle(color: AppColors.muted)),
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

                    return Container(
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
            ...controller.deliveries.take(30).map((d) {
              final color = _color(d.status);
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(.12),
                    child: Icon(Icons.local_shipping_outlined, color: color),
                  ),
                  title: Text(Ist.pretty(d.date), style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(
                    d.status == 'not_delivered' && (d.reason ?? '').isNotEmpty
                        ? '${d.units} units • ${d.reason!.replaceAll('_', ' ')}'
                        : '${d.units} units',
                  ),
                  trailing: Pill(text: _label(d.status).toUpperCase(), color: color),
                ),
              );
            }),
        ],
      );
    });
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