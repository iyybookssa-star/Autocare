/// Root navigation shell hosting the four primary tabs via a bottom NavigationBar.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/reminder.dart';
import '../../state/app_state.dart';
import '../costs/costs_screen.dart';
import '../reminders/reminders_screen.dart';
import '../settings/settings_screen.dart';
import '../vehicles/vehicles_screen.dart';

/// Top-level tabbed container switching between Vehicles, Reminders, Costs, and Settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final attention = state.activeReminders().where((r) {
      final km = state.vehicleById(r.vehicleId)?.mileage ?? 0;
      return r.status(km) != ReminderStatus.upcoming;
    }).length;

    const pages = [
      VehiclesScreen(),
      RemindersScreen(),
      CostsScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      // IndexedStack keeps each tab's scroll position and filter state alive.
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.directions_car_outlined),
            selectedIcon: const Icon(Icons.directions_car),
            label: tr(context, 'vehicles'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: attention > 0,
              label: Text('$attention'),
              child: const Icon(Icons.notifications_active_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: attention > 0,
              label: Text('$attention'),
              child: const Icon(Icons.notifications_active),
            ),
            label: tr(context, 'reminders'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.payments_outlined),
            selectedIcon: const Icon(Icons.payments),
            label: tr(context, 'costs'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: tr(context, 'settings'),
          ),
        ],
      ),
    );
  }
}
