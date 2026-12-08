import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/core/services/ist_time.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/consumer_actions.dart';

/// Full product page: swipeable image gallery + all product details.
class ProductDetailView extends StatefulWidget {
  final Product product;

  const ProductDetailView({super.key, required this.product});

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  final PageController _pager = PageController();
  int _index = 0;

  late final List<String> _images = _buildImages(widget.product);

  static List<String> _buildImages(Product p) {
    final list = <String>[];
    if (p.imageUrl.isNotEmpty) list.add(p.imageUrl);
    for (final url in p.imageUrls) {
      if (url.isNotEmpty && !list.contains(url)) list.add(url);
    }
    return list;
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    _pager.animateToPage(
      i,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final c = Get.find<ConsumerController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          p.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _gallery(),
          if (_images.length > 1) _thumbnails(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${p.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(Icons.scale_outlined, p.unit),
                    _chip(Icons.category_outlined, _titleCase(p.category)),
                    _chip(
                      Icons.local_shipping_outlined,
                      p.purchaseType == 'subscription'
                          ? 'Subscription'
                          : p.purchaseType == 'one_time'
                              ? 'One-time purchase'
                              : 'Subscription or one-time',
                    ),
                    _chip(
                      p.active
                          ? Icons.check_circle_outline
                          : Icons.block_outlined,
                      p.active ? 'Available' : 'Unavailable',
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Product details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                _row('Name', p.name),
                _row('Pack size', p.unit),
                _row('Category', _titleCase(p.category)),
                _row('Price', '₹${p.price.toStringAsFixed(2)}'),
                const SizedBox(height: 22),
                Obx(() {
                  final adding = c.addingProducts.contains(p.id);
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: adding || !p.active
                          ? null
                          : () => ConsumerActions.addOn(p),
                      child: adding
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text('Add for ${Ist.pretty(c.effectiveDate)}'),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gallery() {
    return Container(
      color: AppColors.primaryLight,
      child: AspectRatio(
        aspectRatio: 1,
        child: _images.isEmpty
            ? const Center(
                child: Icon(
                  Icons.local_drink_rounded,
                  size: 80,
                  color: AppColors.primary,
                ),
              )
            : Stack(
                children: [
                  PageView.builder(
                    controller: _pager,
                    itemCount: _images.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: Image.network(
                        _images[i],
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, progress) =>
                            progress == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: 60,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_images.length > 1)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_index + 1}/${_images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (_images.length > 1)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 10,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_images.length, (i) {
                          final active = i == _index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 8,
                            width: active ? 22 : 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primary
                                  : Colors.black26,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _thumbnails() {
    return SizedBox(
      height: 74,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        scrollDirection: Axis.horizontal,
        itemCount: _images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = i == _index;
          return GestureDetector(
            onTap: () => _goTo(i),
            child: Container(
              width: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _images[i],
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.image_not_supported_outlined,
                    size: 20,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryDark),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}