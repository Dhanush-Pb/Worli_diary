import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/ist_time.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/consumer_controller.dart';

class CalendarView extends GetView<ConsumerController> {
  const CalendarView({super.key});

  Color _col(String? s) {
    switch (s) {
      case 'delivered':
        return AppColors.grass;
      case 'skipped':
        return AppColors.flame;
      case 'not_delivered':
        return AppColors.danger;
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final now = Ist.now();
        final first = DateTime(now.year, now.month, 1);
        final days = DateTime(now.year, now.month + 1, 0).day;
        final status = {for (final d in controller.deliveries) d.date: d.status};
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text('This month', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Row(children: [
            _Dot(AppColors.grass, 'Delivered'),
            _Dot(AppColors.flame, 'Skipped'),
            _Dot(AppColors.danger, 'Not delivered'),
          ]),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 1; i < first.weekday; i++) const SizedBox(),
              for (var d = 1; d <= days; d++)
                Builder(builder: (_) {
                  final k = Ist.key(DateTime(now.year, now.month, d));
                  return Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: _col(status[k]),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    alignment: Alignment.center,
                    child: Text('$d',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _col(status[k]) == Colors.transparent ? Colors.black87 : Colors.white)),
                  );
                }),
            ],
          ),
        ]);
      });
}

class _Dot extends StatelessWidget {
  final Color c;
  final String t;
  const _Dot(this.c, this.t);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Row(children: [
        Icon(Icons.circle, color: c, size: 12),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 12))
      ]));
}
