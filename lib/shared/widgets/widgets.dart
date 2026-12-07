import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../svg_art.dart';

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext c) => Center(
          child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SvgArt.draw(SvgArt.cow, size: 90),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center),
        ]),
      ));
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});
  @override
  Widget build(BuildContext c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withOpacity(.15), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
      );
}

class Notice extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const Notice(this.text, this.color, {this.icon = Icons.info_outline, super.key});
  @override
  Widget build(BuildContext c) => Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

/// Quick generic form dialog. Keys are labels, values are initial text.
Future<Map<String, String>?> askForm(String title, Map<String, String> fields) {
  final ctrls = {for (final e in fields.entries) e.key: TextEditingController(text: e.value)};
  return Get.dialog<Map<String, String>>(AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final e in ctrls.entries)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TextField(controller: e.value, decoration: InputDecoration(labelText: e.key)),
          ),
      ]),
    ),
    actions: [
      TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
      ElevatedButton(
          onPressed: () => Get.back(result: {for (final e in ctrls.entries) e.key: e.value.text.trim()}),
          child: const Text('Save')),
    ],
  ));
}
