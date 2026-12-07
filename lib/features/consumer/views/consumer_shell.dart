import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/auth_service.dart';
import '../controllers/consumer_controller.dart';
import 'calendar_view.dart';
import 'home_view.dart';
import 'plan_view.dart';
import 'wallet_view.dart';

class ConsumerShell extends StatefulWidget {
  const ConsumerShell({super.key});
  @override
  State<ConsumerShell> createState() => _S();
}

class _S extends State<ConsumerShell> {
  int i = 0;
  @override
  void initState() {
    super.initState();
    Get.put(ConsumerController());
  }

  @override
  Widget build(BuildContext context) {
    const pages = [HomeView(), PlanView(), WalletView(), CalendarView()];
    return Scaffold(
      appBar: AppBar(title: const Text('Worli Dairy'), actions: [
        IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Get.delete<ConsumerController>();
              await AuthService.signOut();
            })
      ]),
      body: pages[i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.repeat), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Wallet'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Calendar'),
        ],
      ),
    );
  }
}
