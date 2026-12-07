
import 'package:cloud_firestore/cloud_firestore.dart';

class SeedData {
  static Future<void> run() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    // Official Worli Dairy images supplied by you.
    const img59 =
        'https://www.worlidairy.com/web/image/product.image/59/image_1024/WhatsApp%20Image%202026-03-23%20at%203.24.56%20PM.webp?unique=9d1f85a';

    const img89 =
        'https://www.worlidairy.com/web/image/product.image/89/image_1024/2.webp?unique=d406e15';

    const ghee =
        'https://www.worlidairy.com/web/image/product.product/114/image_1024/A2%20Bilona%20Desi%20Ghee%20400ml?unique=382514f';

    const milk251 =
        'https://www.worlidairy.com/web/image/product.product/251/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%20Subscribe%21%20%281%20L%2C%20Daily%2C%201%20Week%29?unique=faa5622';

    const milk67 =
        'https://www.worlidairy.com/web/image/product.image/67/image_1024/Farm%20Fresh%20Desi%20A2%20Milk%20-%20Subscribe%21?unique=f395a65';

    const img68 =
        'https://www.worlidairy.com/web/image/product.image/68/image_1024/WEBSITE%20IMAGES%20-%201.webp?unique=f395a65';

    const paneer =
        'https://www.worlidairy.com/web/image/product.product/334/image_1024/A2%20Buffalo%20Paneer%20%28200g%29?unique=3b5f431';

    const img83 =
        'https://www.worlidairy.com/web/image/product.image/83/image_1024/WhatsApp%20Image%202026-05-25%20at%203.54.56%20PM.webp?unique=fe3c91b';

    const img85 =
        'https://www.worlidairy.com/web/image/product.image/85/image_1024/WhatsApp%20Image%202026-05-25%20at%203.55.31%20PM.webp?unique=fe3c91b';

    const butter =
        'https://www.worlidairy.com/web/image/product.product/352/image_1024/A2%20Bilona%20White%20Unsalted%20Butter?unique=c8986e1';

    const butter94 =
        'https://www.worlidairy.com/web/image/product.image/94/image_1024/A2%20Bilona%20White%20Unsalted%20Butter?unique=1636b80';

    // Seven products from the official Worli Dairy catalogue.
    final products = <Map<String, dynamic>>[
      {
        'id': 'a2_ghee_400',
        'name': 'A2 Bilona Desi Ghee',
        'description': 'A2 Bilona Desi Ghee from Worli Dairy.',
        'unit': '400 ml',
        'price': 840,
        'category': 'ghee',
        'imageUrl': ghee,
        'imageUrls': [ghee],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_milk',
        'name': 'Farm Fresh Desi A2 Milk',
        'description': 'Fresh A2 milk delivered to your doorstep.',
        'unit': '500 ml',
        'price': 60,
        'category': 'milk',
        'imageUrl': milk67,
        'imageUrls': [milk67, milk251, img68],
        'purchaseType': 'subscription',
        'subscriptionAllowed': true,
        'active': true,
      },
      {
        'id': 'a2_milk_trial_3',
        'name': 'Farm Fresh A2 Milk - 3 Day Trial',
        'description': 'Try Worli Dairy A2 milk with a 3-day trial.',
        'unit': 'Trial pack',
        'price': 99,
        'category': 'trial',
        'imageUrl': img59,
        'imageUrls': [img59, img89],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_paneer_200',
        'name': 'A2 Buffalo Paneer',
        'description': 'Fresh A2 Buffalo Paneer.',
        'unit': '200 g',
        'price': 150,
        'category': 'paneer',
        'imageUrl': paneer,
        'imageUrls': [paneer],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_milk_trial_7',
        'name': 'Farm Fresh A2 Milk - 7 Day Trial',
        'description': 'Try Worli Dairy A2 milk with a 7-day trial.',
        'unit': 'Trial pack',
        'price': 299,
        'category': 'trial',
        'imageUrl': img83,
        'imageUrls': [img83, img85],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'a2_white_butter',
        'name': 'A2 Bilona White Unsalted Butter',
        'description': 'A2 Bilona White Unsalted Butter.',
        'unit': '100 g',
        'price': 150,
        'category': 'butter',
        'imageUrl': butter,
        'imageUrls': [butter, butter94],
        'purchaseType': 'one_time',
        'active': true,
      },
      {
        'id': 'perfect_dairy_bundle',
        'name': 'The Perfect Dairy Bundle',
        'description': 'Worli Dairy special dairy bundle.',
        'unit': '1 bundle',
        'price': 299,
        'category': 'bundle',
        'imageUrl': img68,
        'imageUrls': [img68, img89],
        'purchaseType': 'one_time',
        'active': true,
      },
    ];

    for (final product in products) {
      final id = product['id'] as String;
      final data = Map<String, dynamic>.from(product)..remove('id');

      batch.set(
        db.doc('products/$id'),
        data,
        SetOptions(merge: true),
      );
    }

    // Save every supplied image in a separate gallery collection.
    final gallery = <Map<String, String>>[
      {'id': 'image_59', 'imageUrl': img59},
      {'id': 'image_89', 'imageUrl': img89},
      {'id': 'image_114', 'imageUrl': ghee},
      {'id': 'image_251', 'imageUrl': milk251},
      {'id': 'image_67', 'imageUrl': milk67},
      {'id': 'image_68', 'imageUrl': img68},
      {'id': 'image_334', 'imageUrl': paneer},
      {'id': 'image_83', 'imageUrl': img83},
      {'id': 'image_85', 'imageUrl': img85},
      {'id': 'image_352', 'imageUrl': butter},
      {'id': 'image_94', 'imageUrl': butter94},
    ];

    for (final image in gallery) {
      batch.set(
        db.doc('product_gallery/${image['id']}'),
        {
          'imageUrl': image['imageUrl'],
          'active': true,
        },
        SetOptions(merge: true),
      );
    }

    // First-week offer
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

    // Recharge bonus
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

    // Application settings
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
