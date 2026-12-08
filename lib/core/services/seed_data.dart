import 'package:cloud_firestore/cloud_firestore.dart';

/// Product data copied from https://www.worlidairy.com/shop (checked 7 Dec 2026).
class SeedData {
  static Future<void> run() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    const base = 'https://www.worlidairy.com/web/image';

    // ---- Images exactly as used on the shop page ----
    const ghee114 =
        '$base/product.product/114/image_1024/A2%20Bilona%20Desi%20Ghee%20400ml?unique=382514f';
    const ghee59 =
        '$base/product.image/59/image_1024/WhatsApp%20Image%202026-03-23%20at%203.24.56%20PM.webp?unique=9d1f85a';

    const milk251 =
        '$base/product.product/251/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%20Subscribe%21%20%281%20L%2C%20Daily%2C%201%20Week%29?unique=faa5622';
    const milk67 =
        '$base/product.image/67/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%20Subscribe%21?unique=f395a65';
    const milk68 =
        '$base/product.image/68/image_1024/WEBSITE%20IMAGES%20-%201.webp?unique=f395a65';
    const milk69 =
        '$base/product.image/69/image_1024/image_128?unique=f395a65';
    const milk70 =
        '$base/product.image/70/image_1024/image_1024?unique=f395a65';

    const trial3_348 =
        '$base/product.product/348/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%203%20Day%20Trial%20%280.5%20L%29?unique=a3cd520';
    const trial3_88 =
        '$base/product.image/88/image_1024/43A6C421-2588-45C7-AF7D-A476B0C47055.webp?unique=7fefec2';

    const paneer334 =
        '$base/product.product/334/image_1024/A2%20Buffalo%20Paneer%20%28200g%29?unique=3b5f431';
    const paneer83 =
        '$base/product.image/83/image_1024/WhatsApp%20Image%202026-05-25%20at%203.54.56%20PM.webp?unique=fe3c91b';

    const trial7_351 =
        '$base/product.product/351/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%207%20Day%20Trial%20%280.5%20L%29?unique=18ee93b';
    const trial7_90 =
        '$base/product.image/90/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%203%20Day%20Trial?unique=fc50193';

    const butter352 =
        '$base/product.product/352/image_1024/A2%20Bilona%20White%20Unsalted%20Butter?unique=c8986e1';
    const butter94 =
        '$base/product.image/94/image_1024/A2%20Bilona%20White%20Unsalted%20Butter?unique=1636b80';

    // ---- The 6 products currently listed on /shop ----
    final products = <Map<String, dynamic>>[
      {
        'id': 'a2_ghee_400',
        'name': 'A2 Bilona Desi Ghee 400ml',
        'unit': '400 ml',
        'price': 840,
        'category': 'ghee',
        'imageUrl': ghee114,
        'imageUrls': [ghee114, ghee59],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_milk',
        'name': 'Farm Fresh Desi A2 Milk - Subscribe!',
        'unit': '500 ml',
        'price': 60,
        'category': 'milk',
        'imageUrl': milk251,
        'imageUrls': [milk251, milk67, milk68, milk69, milk70],
        'purchaseType': 'subscription',
        'subscriptionAllowed': true,
        'active': true,
      },
      {
        'id': 'a2_milk_trial_3',
        'name': 'Farm Fresh Desi A2 Milk - 3 Day Trial',
        'unit': '0.5 L',
        'price': 99,
        'category': 'trial',
        'imageUrl': trial3_348,
        'imageUrls': [trial3_348, trial3_88],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_paneer_200',
        'name': 'A2 Buffalo Paneer',
        'unit': '200 g',
        'price': 150,
        'category': 'paneer',
        'imageUrl': paneer334,
        'imageUrls': [paneer334, paneer83],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_milk_trial_7',
        'name': 'Farm Fresh Desi A2 Milk - 7 Day Trial',
        'unit': '0.5 L',
        'price': 299,
        'category': 'trial',
        'imageUrl': trial7_351,
        'imageUrls': [trial7_351, trial7_90],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_white_butter',
        'name': 'A2 Bilona White Unsalted Butter',
        'unit': '100 g',
        'price': 150,
        'category': 'butter',
        'imageUrl': butter352,
        'imageUrls': [butter352, butter94],
        'purchaseType': 'one_time',
        'active': true,
      },
    ];

    for (final product in products) {
      final id = product['id'] as String;
      final data = Map<String, dynamic>.from(product)..remove('id');
      // No merge: replaces old wrong names/images from the previous seed.
      batch.set(db.doc('products/$id'), data);
    }

    // The bundle is not on the official shop, so remove it from Firestore.
    batch.delete(db.doc('products/perfect_dairy_bundle'));

    // ---- Image gallery (only images that appear on /shop) ----
    final gallery = <Map<String, String>>[
      {'id': 'image_114', 'imageUrl': ghee114},
      {'id': 'image_59', 'imageUrl': ghee59},
      {'id': 'image_251', 'imageUrl': milk251},
      {'id': 'image_67', 'imageUrl': milk67},
      {'id': 'image_68', 'imageUrl': milk68},
      {'id': 'image_69', 'imageUrl': milk69},
      {'id': 'image_70', 'imageUrl': milk70},
      {'id': 'image_348', 'imageUrl': trial3_348},
      {'id': 'image_88', 'imageUrl': trial3_88},
      {'id': 'image_334', 'imageUrl': paneer334},
      {'id': 'image_83', 'imageUrl': paneer83},
      {'id': 'image_351', 'imageUrl': trial7_351},
      {'id': 'image_90', 'imageUrl': trial7_90},
      {'id': 'image_352', 'imageUrl': butter352},
      {'id': 'image_94', 'imageUrl': butter94},
    ];

    for (final image in gallery) {
      batch.set(
        db.doc('product_gallery/${image['id']}'),
        {'imageUrl': image['imageUrl'], 'active': true},
        SetOptions(merge: true),
      );
    }
    // Old gallery entries not used on the shop.
    for (final old in ['image_85', 'image_89']) {
      batch.delete(db.doc('product_gallery/$old'));
    }

    // ---- Offers ----
    batch.set(
      db.doc('offers/first_week'),
      {
        'title': 'First week 10% off',
        'type': 'first_week',
        'value': 10,
        'minRecharge': 0,
        'limitPerCustomer': 1,
        'startDate': '2026-01-01',
        'endDate': '2027-12-31',
        'active': true,
        'usedCount': 0,
        'totalDiscount': 0,
      },
      SetOptions(merge: true),
    );

    batch.set(
      db.doc('offers/recharge_bonus'),
      {
        'title': 'Recharge ₹2000, get ₹100 extra',
        'type': 'recharge_bonus',
        'value': 100,
        'minRecharge': 2000,
        'limitPerCustomer': 1,
        'startDate': '2026-01-01',
        'endDate': '2027-12-31',
        'active': true,
        'usedCount': 0,
        'totalDiscount': 0,
      },
      SetOptions(merge: true),
    );

    // ---- Settings ----
    batch.set(
      db.doc('settings/app'),
      {
        'cutoffHour': 20,
        'cutoffMinute': 0,
        'lockoutHour': 7,
        'lockoutMinute': 0,
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }
}