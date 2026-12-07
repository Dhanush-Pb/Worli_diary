import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/auth_service.dart';
import '../controllers/admin_controller.dart';
import 'admin_pages.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _S();
}

class _S extends State<AdminShell> {
  int i = 0;
  @override
  void initState() {
    super.initState();
    Get.put(AdminController());
  }

  static const items = [
    (Icons.dashboard, 'Today'),
    (Icons.inventory_2, 'Demand'),
    (Icons.local_drink, 'Products'),
    (Icons.people, 'Customers'),
    (Icons.delivery_dining, 'Riders'),
    (Icons.local_offer, 'Offers'),
    (Icons.settings, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    const pages = [TodayPage(), DemandPage(), ProductsPage(), CustomersPage(), RidersPage(), OffersPage(), SettingsPage()];
    return Scaffold(
      body: Row(children: [
        NavigationRail(
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          labelType: NavigationRailLabelType.all,
          trailing: IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await Get.delete<AdminController>();
                await AuthService.signOut();
              }),
          destinations: [for (final e in items) NavigationRailDestination(icon: Icon(e.$1), label: Text(e.$2))],
        ),
        const VerticalDivider(width: 1),
        Expanded(child: Padding(padding: const EdgeInsets.all(20), child: pages[i])),
      ]),
    );
  }
}
