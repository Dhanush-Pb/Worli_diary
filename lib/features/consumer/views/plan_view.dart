import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/ist_time.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../controllers/consumer_controller.dart';

class PlanView extends GetView<ConsumerController> {
  const PlanView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        final c = controller;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Notice(c.cutoffNote, c.pastCutoff ? AppColors.flame : AppColors.primary, icon: Icons.schedule),
          if (c.sub.value == null) _SubForm(c) else _Manage(c),
          const SizedBox(height: 12),
          _Profile(c),
        ]);
      });
}

class _SubForm extends StatefulWidget {
  final ConsumerController c;
  const _SubForm(this.c);
  @override
  State<_SubForm> createState() => _SubFormState();
}

class _SubFormState extends State<_SubForm> {
  String? pid;
  int qty = 1;
  String freq = 'daily';
  final days = <int>{};
  String start = Ist.tomorrow();

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final p = c.productById(pid ?? '');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Start a subscription', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: pid,
            hint: const Text('Choose product'),
            items: [
              for (final p in c.products)
                DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.unit}) ₹${p.price.toStringAsFixed(0)}'))
            ],
            onChanged: (v) => setState(() => pid = v),
          ),
          Row(children: [
            const Text('Quantity'),
            IconButton(
                onPressed: qty > 1 ? () => setState(() => qty--) : null,
                icon: const Icon(Icons.remove_circle_outline)),
            Text('$qty', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            IconButton(onPressed: () => setState(() => qty++), icon: const Icon(Icons.add_circle_outline)),
          ]),
          Wrap(spacing: 8, children: [
            for (final f in const {'daily': 'Daily', 'alternate': 'Alternate days', 'weekdays': 'Choose days'}.entries)
              ChoiceChip(label: Text(f.value), selected: freq == f.key, onSelected: (_) => setState(() => freq = f.key)),
          ]),
          if (freq == 'weekdays')
            Wrap(spacing: 6, children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d - 1]),
                  selected: days.contains(d),
                  onSelected: (v) => setState(() => v ? days.add(d) : days.remove(d)),
                ),
            ]),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Start date: ${Ist.pretty(start)}'),
            trailing: const Icon(Icons.edit_calendar),
            onTap: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.parse(start),
                  firstDate: DateTime.parse(Ist.tomorrow()),
                  lastDate: DateTime.now().add(const Duration(days: 90)));
              if (d != null) setState(() => start = Ist.key(d));
            },
          ),
          if (c.firstWeekOffer != null)
            Notice('${c.firstWeekOffer!.title}\nSaving is applied automatically on your first 7 deliveries.',
                AppColors.grass, icon: Icons.local_offer),
          if (p != null)
            Text('Normal price ₹${(p.price * qty).toStringAsFixed(0)} per delivery',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: pid == null || (freq == 'weekdays' && days.isEmpty)
                ? null
                : () => c.saveSubscription(pid!, qty, freq, days.toList()..sort(), start),
            child: const Text('Create subscription'),
          ),
        ]),
      ),
    );
  }
}

class _Manage extends StatelessWidget {
  final ConsumerController c;
  const _Manage(this.c);
  @override
  Widget build(BuildContext context) {
    final s = c.sub.value!;
    final p = c.productById(s.productId);
    final paused = s.pausedFrom != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${s.qty} × ${p?.name ?? '...'}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          Text('${s.frequency == 'weekdays' ? 'Days ${s.weekdays.join(',')}' : s.frequency} • from ${s.startDate}'),
          if (paused) Notice('Paused ${s.pausedFrom} to ${s.pausedTo}', AppColors.flame, icon: Icons.pause_circle),
          const SizedBox(height: 10),
          ElevatedButton(
              onPressed: c.skipTomorrow,
              child: Text('Skip ${c.pastCutoff ? "day after tomorrow" : "tomorrow"}')),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              if (paused) return c.resume();
              final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime.parse(Ist.tomorrow()),
                  lastDate: DateTime.now().add(const Duration(days: 90)));
              if (r != null) c.pause(Ist.key(r.start), Ist.key(r.end));
            },
            child: Text(paused ? 'Resume now' : 'Pause (vacation)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              final r = await askForm('Change quantity', {'Quantity': '${s.qty}'});
              final q = int.tryParse(r?['Quantity'] ?? '');
              if (q != null && q > 0) c.changeQty(q);
            },
            child: const Text('Change quantity'),
          ),
        ]),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  final ConsumerController c;
  const _Profile(this.c);
  @override
  Widget build(BuildContext context) {
    final name = TextEditingController(text: '${c.user['name'] ?? ''}');
    final addr = TextEditingController(text: '${c.user['address'] ?? ''}');
    final ins = TextEditingController(text: '${c.user['instructions'] ?? ''}');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('Delivery details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
          const SizedBox(height: 8),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 8),
          TextField(controller: addr, decoration: const InputDecoration(labelText: 'Address'), maxLines: 2),
          const SizedBox(height: 8),
          TextField(
              controller: ins,
              decoration: const InputDecoration(labelText: 'Instructions (ring bell, hang on gate...)')),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: () => c.saveProfile(name.text, addr.text, ins.text), child: const Text('Save')),
        ]),
      ),
    );
  }
}
