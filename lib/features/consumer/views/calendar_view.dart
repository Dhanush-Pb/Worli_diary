import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/widget.dart';



class CalendarView extends GetView<ConsumerController> {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final now = Ist.now();
      final first = DateTime(now.year, now.month, 1);
      final days = DateTime(now.year, now.month + 1, 0).day;
      final offset = first.weekday - 1;

      final deliveryMap = {
        for (final d in controller.deliveries) d.date: d,
      };

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        children: [
          const Text(
            'Delivery history',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Track your monthly dairy deliveries',
            style: TextStyle(color: AppColors.muted),
          ),

          const SizedBox(height: 20),

          // Calendar container
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text(
                  '${_monthName(now.month)} ${now.year}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 18),

                // Weekday headings
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      .map((d) {
                    return SizedBox(
                      width: 34,
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 12),

                // Calendar dates
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: offset + days,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 5,
                  ),
                  itemBuilder: (context, index) {
                    if (index < offset) {
                      return const SizedBox();
                    }

                    final day = index - offset + 1;

                    final date = Ist.key(
                      DateTime(now.year, now.month, day),
                    );

                    final delivery = deliveryMap[date];

                    Color color = AppColors.background;
                    Color textColor = AppColors.ink;

                    if (delivery != null) {
                      switch (delivery.status) {
                        case 'delivered':
                          color = AppColors.grass;
                          textColor = Colors.white;
                          break;

                        case 'skipped':
                          color = AppColors.warning;
                          textColor = Colors.white;
                          break;

                        case 'not_delivered':
                          color = AppColors.danger;
                          textColor = Colors.white;
                          break;
                      }
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          '$day',
                          style: TextStyle(
                            color: textColor,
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

          // Delivery status legend
          const SectionTitle(
            title: 'Delivery status',
          ),

          const Wrap(
            spacing: 15,
            runSpacing: 10,
            children: [
              _Legend(
                color: AppColors.grass,
                text: 'Delivered',
              ),
              _Legend(
                color: AppColors.warning,
                text: 'Skipped',
              ),
              _Legend(
                color: AppColors.danger,
                text: 'Not delivered',
              ),
            ],
          ),

          // Recent deliveries
          const SectionTitle(
            title: 'Recent deliveries',
          ),

          if (controller.deliveries.isEmpty)
            const EmptyState(
              title: 'No delivery history',
              message: 'Your delivery records will appear here.',
            )
          else
            ...controller.deliveries.map((delivery) {
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    Ist.pretty(delivery.date),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  subtitle: Text(
                    '${delivery.units} units • ${delivery.status}',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                ),
              );
            }),
        ],
      );
    });
  }

  String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return names[month - 1];
  }
}

// Delivery status indicator
class _Legend extends StatelessWidget {
  final Color color;
  final String text;

  const _Legend({
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 5,
          backgroundColor: color,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}
