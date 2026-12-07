import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/svg_art.dart';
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
    (Icons.dashboard_outlined, 'Today'),
    (Icons.inventory_2_outlined, 'Demand'),
    (Icons.local_drink_outlined, 'Products'),
    (Icons.people_outline, 'Customers'),
    (Icons.delivery_dining_outlined, 'Riders'),
    (Icons.local_offer_outlined, 'Offers'),
    (Icons.settings_outlined, 'Settings'),
  ];

  Future<void> _logout() async {
    await Get.delete<AdminController>();
    await AuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      TodayPage(), DemandPage(), ProductsPage(), CustomersPage(),
      RidersPage(), OffersPage(), SettingsPage(),
    ];
    final wide = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: Row(children: [
        // Sidebar
        Container(
          width: wide ? 230 : 84,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: Color(0xFFE5EAF2))),
          ),
          child: Column(children: [
            const SizedBox(height: 22),
            SvgArt.draw(SvgArt.cow, size: wide ? 60 : 42),
            if (wide) ...[
              const SizedBox(height: 8),
              const Text('Worli Dairy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const Text('Admin panel', style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
            const SizedBox(height: 18),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 10), children: [
                for (var k = 0; k < items.length; k++)
                  _NavTile(
                    icon: items[k].$1,
                    label: items[k].$2,
                    selected: i == k,
                    wide: wide,
                    onTap: () => setState(() => i = k),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              child: _NavTile(
                icon: Icons.logout,
                label: 'Logout',
                selected: false,
                wide: wide,
                onTap: _logout,
              ),
            ),
          ]),
        ),
        // Content
        Expanded(
          child: Column(children: [
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE5EAF2))),
              ),
              child: Row(children: [
                Text(items[i].$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                Obx(() => Row(children: [
                      const CircleAvatar(radius: 16, child: Icon(Icons.person, size: 18)),
                      const SizedBox(width: 8),
                      Text(AuthService.session.value?['name'] ?? 'Admin',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ])),
              ]),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Padding(padding: const EdgeInsets.all(24), child: pages[i]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected, wide;
  final VoidCallback onTap;
  const _NavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.wide,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : Colors.black54;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: wide ? 14 : 0),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: wide
              ? Row(children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 12),
                  Text(label,
                      style: TextStyle(
                          color: color, fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
                ])
              : Column(children: [
                  Icon(icon, color: color),
                  const SizedBox(height: 2),
                  Text(label, style: TextStyle(color: color, fontSize: 11)),
                ]),
        ),
      ),
    );
  }
}