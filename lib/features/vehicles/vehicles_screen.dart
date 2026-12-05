/// Vehicles overview tab showing garage summary metrics and vehicle cards.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/reminder.dart';
import '../../models/vehicle.dart';
import '../../state/app_state.dart';
import 'vehicle_detail_screen.dart';
import 'vehicle_form_screen.dart';

/// Main garage screen listing all vehicles and fleet-wide reminder health.
class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.activeReminders();
    int countStatus(ReminderStatus s) => all
        .where((r) => r.status(state.vehicleById(r.vehicleId)?.mileage ?? 0) == s)
        .length;
    final overdue = countStatus(ReminderStatus.overdue);
    final soon = countStatus(ReminderStatus.dueSoon);

    return Scaffold(
      appBar: BrandAppBar(section: tr(context, 'vehicles')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'vehicles_fab',
        tooltip: tr(context, 'add_vehicle'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const VehicleFormScreen()),
        ),
        child: const Icon(Icons.add, size: 30),
      ),
      body: state.vehicles.isEmpty
          ? EmptyState(
              icon: Icons.directions_car_outlined,
              text: tr(context, 'no_vehicles'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Row(children: [
                  Expanded(
                    child: _SummaryCard(
                      icon: Icons.garage_outlined,
                      label: tr(context, 'my_garage'),
                      value: state.vehicles.length == 1
                          ? tr(context, 'one_vehicle')
                          : trn(context, 'n_vehicles', state.vehicles.length),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryCard(
                      icon: overdue > 0
                          ? Icons.error_outline
                          : soon > 0
                              ? Icons.timelapse
                              : Icons.verified_outlined,
                      iconFg: overdue > 0
                          ? AppColors.overdueFg
                          : soon > 0
                              ? AppColors.soonFg
                              : Theme.of(context).colorScheme.secondary,
                      iconBg: overdue > 0
                          ? AppColors.overdueBg
                          : soon > 0
                              ? AppColors.soonBg
                              : Theme.of(context).colorScheme.secondaryContainer,
                      label: tr(context, 'fleet_health'),
                      value: overdue > 0
                          ? trn(context, 'n_overdue_cap', overdue)
                          : soon > 0
                              ? trn(context, 'n_due_soon_cap', soon)
                              : tr(context, 'all_good'),
                    ),
                  ),
                ]),
                SectionHeader(
                  tr(context, 'active_vehicles'),
                  trailing: tr(context, 'sorted_by_name'),
                ),
                for (var i = 0; i < state.vehicles.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _VehicleCard(vehicle: state.vehicles[i], index: i),
                  ),
              ],
            ),
    );
  }
}

/// Compact KPI tile used for the top garage count and fleet health row.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    this.iconFg,
    this.iconBg,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconFg;
  final Color? iconBg;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        IconBox(icon: icon, fg: iconFg, bg: iconBg, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Deterministic gradient palettes for vehicle card hero banners (no photos stored).
const _heroGradients = [
  [Color(0xFF1565C0), Color(0xFF004D99)],
  [Color(0xFF455A64), Color(0xFF263238)],
  [Color(0xFF006BA6), Color(0xFF005281)],
  [Color(0xFF5C6BC0), Color(0xFF283593)],
];

/// Card summarizing a single [vehicle]'s identity, reminder status, and odometer.
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle, required this.index});

  final Vehicle vehicle;
  final int index;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final v = vehicle;
    final reminders = state.activeReminders(v.id);
    final overdue =
        reminders.where((r) => r.status(v.mileage) == ReminderStatus.overdue).length;
    final soon =
        reminders.where((r) => r.status(v.mileage) == ReminderStatus.dueSoon).length;

    final Widget status;
    if (overdue > 0) {
      status = Pill(
        label: trn(context, 'n_overdue', overdue),
        icon: Icons.error_outline,
        fg: AppColors.overdueFg,
        bg: AppColors.overdueBg,
        fontSize: 13,
      );
    } else if (soon > 0) {
      status = Pill(
        label: trn(context, 'n_due_soon', soon),
        icon: Icons.schedule,
        fg: AppColors.upcomingFg,
        bg: AppColors.upcomingBg,
        fontSize: 13,
      );
    } else {
      status = Pill(
        label: tr(context, 'all_up_to_date'),
        icon: Icons.check_circle_outline,
        fg: scheme.onSecondaryContainer,
        bg: scheme.secondaryContainer,
        fontSize: 13,
      );
    }

    String hint = tr(context, 'logbook');
    if (reminders.isNotEmpty) {
      final r = reminders.first;
      final label = serviceTypeLabel(context, r.type);
      if (r.dueMileage != null && r.dueMileage! >= v.mileage) {
        hint = tr(context, 'next_in_km')
            .replaceAll('%s', label)
            .replaceAll('%n', fmtNum(context, r.dueMileage! - v.mileage));
      } else if (r.dueDate != null) {
        hint = tr(context, 'next_on')
            .replaceAll('%s', label)
            .replaceAll('%d', fmtDate(context, r.dueDate!));
      } else {
        hint = '$label • ${tr(context, 'overdue')}';
      }
    }

    final gradient = _heroGradients[index % _heroGradients.length];

    return SurfaceCard(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => VehicleDetailScreen(vehicleId: v.id!)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: 150,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: gradient,
            ),
          ),
          child: Stack(children: [
            PositionedDirectional(
              end: -10,
              bottom: -18,
              child: Icon(
                Icons.directions_car_filled,
                size: 170,
                color: Colors.white.withOpacity(0.18),
              ),
            ),
            if (v.plate.isNotEmpty)
              PositionedDirectional(
                start: 16,
                bottom: 14,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.pin_outlined,
                        size: 16, color: Color(0xFF424752)),
                    const SizedBox(width: 6),
                    Text(
                      v.plate,
                      style: const TextStyle(
                        color: Color(0xFF191C1E),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.2,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.name,
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w600),
                      ),
                      if (v.subtitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            v.subtitle,
                            style: TextStyle(
                                fontSize: 15, color: scheme.onSurfaceVariant),
                          ),
                        ),
                    ]),
              ),
              const SizedBox(width: 8),
              Flexible(child: status),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                Icon(Icons.speed, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Text(
                  fmtNum(context, v.mileage),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    fontFeatures: tabularFigures,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  tr(context, 'km'),
                  style:
                      TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hint,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right,
                    size: 20, color: scheme.onSurfaceVariant),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
