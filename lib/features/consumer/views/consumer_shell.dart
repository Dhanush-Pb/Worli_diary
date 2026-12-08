import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/theme/app_colors.dart';
import 'package:worli_dairy/features/consumer/controllers/consumer_controller.dart';
import 'package:worli_dairy/features/consumer/views/calendar_view.dart';
import 'package:worli_dairy/features/consumer/views/home_view.dart';
import 'package:worli_dairy/features/consumer/views/plan_view.dart';
import 'package:worli_dairy/features/consumer/views/wallet_view.dart';

/// Only the 4 tabs. Every screen lives in its own file.
class ConsumerShell extends StatefulWidget {
  const ConsumerShell({super.key});

  @override
  State<ConsumerShell> createState() => _ConsumerShellState();
}

class _ConsumerShellState extends State<ConsumerShell> {
  int selectedIndex = 0;

  final pages = const [
    HomeView(),
    PlanView(),
    WalletView(),
    CalendarView(),
  ];

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<ConsumerController>()) {
      Get.put(ConsumerController());
    }
  }

  @override
  void dispose() {
    // Logging out closes this screen. Delete the controller so the NEXT customer who logs
    // in on this phone never sees the previous customer's data.
    if (Get.isRegistered<ConsumerController>()) {
      Get.delete<ConsumerController>(force: true);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(index: selectedIndex, children: pages),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (i) => setState(() => selectedIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.muted,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.local_drink_rounded), label: 'My Plan'),
            BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Wallet'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Calendar'),
          ],
        ),
      ),
    );
  }
}
