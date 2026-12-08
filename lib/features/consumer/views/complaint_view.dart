import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';

/// Needs packages: image_picker, firebase_storage (see README notes).
class ComplaintView extends StatefulWidget {
  final Delivery? delivery;
  const ComplaintView({super.key, this.delivery});

  @override
  State<ComplaintView> createState() => _ComplaintViewState();
}

class _ComplaintViewState extends State<ComplaintView> {
  final c = Get.find<ConsumerController>();
  final note = TextEditingController();

  String type = 'spoilt';
  String? deliveryId;
  Uint8List? photo;
  bool busy = false;

  static const types = {
    'spoilt': 'Spoilt milk / product',
    'leaked': 'Leaked packet or bottle',
    'missed': 'Missed delivery',
  };

  @override
  void initState() {
    super.initState();
    deliveryId = widget.delivery?.id;
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(source: source, imageQuality: 70, maxWidth: 1280);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (mounted) setState(() => photo = bytes);
    } catch (_) {
      Get.snackbar('Photo', 'Could not open the camera or gallery. Check app permissions.');
    }
  }

  Future<void> _submit() async {
    if ((type == 'spoilt' || type == 'leaked') && photo == null) {
      Get.snackbar('Photo needed', 'Please add a photo of the problem.');
      return;
    }
    setState(() => busy = true);
    String? url;
    try {
      if (photo != null) {
        final ref = FirebaseStorage.instance
            .ref('complaints/${c.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg');
        await ref.putData(photo!, SettableMetadata(contentType: 'image/jpeg'));
        url = await ref.getDownloadURL();
      }
    } catch (_) {
      if (mounted) setState(() => busy = false);
      Get.snackbar('Photo upload failed', 'Check your internet and try again.');
      return;
    }

    Delivery? d;
    for (final x in c.deliveries) {
      if (x.id == deliveryId) d = x;
    }
    final ok = await c.submitComplaint(
      type: type,
      note: note.text,
      deliveryId: d?.id,
      date: d?.date,
      photoUrl: url,
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) {
      Get.back();
      Get.snackbar('Complaint sent', 'We will look into it and update your wallet if a refund is due.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = c.deliveries.take(7).toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Report a problem')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('What went wrong?',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in types.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: type == e.key,
                  onSelected: (_) => setState(() => type = e.key),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (recent.isNotEmpty) ...[
            const Text('Which delivery?',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: recent.any((d) => d.id == deliveryId) ? deliveryId : null,
              isExpanded: true,
              decoration: const InputDecoration(hintText: 'Choose a delivery (optional)'),
              items: [
                for (final d in recent)
                  DropdownMenuItem(
                    value: d.id,
                    child: Text('${Ist.pretty(d.date)} • ${d.status.replaceAll('_', ' ')}'),
                  ),
              ],
              onChanged: (v) => setState(() => deliveryId = v),
            ),
            const SizedBox(height: 18),
          ],
          const Text('Photo', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 8),
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(photo!, height: 200, width: double.infinity, fit: BoxFit.cover),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: note,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Details (optional)',
              hintText: 'Tell us what happened',
            ),
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: busy ? null : _submit,
            child: busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Send complaint'),
          ),
        ],
      ),
    );
  }
}
