/// Per-vehicle detail screen showing odometer progress, service history, and reminders.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/reminder.dart';
import '../../models/service_record.dart';
import '../../models/vehicle.dart';
import '../../state/app_state.dart';
import '../reminders/reminder_form_screen.dart';
import '../reminders/widgets/reminder_tile.dart';
import '../services/service_form_screen.dart';
import 'vehicle_form_screen.dart';

/// Displays detailed information, service history, and active reminders for [vehicleId].
class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  /// ID of the vehicle to display.
  final int vehicleId;

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  int _tab = 0; // 0 = history, 1 = reminders

  /// Prompts for a new odometer reading and persists it after confirming downward edits.
  Future<void> _updateMileage(Vehicle v) async {
    final value = await promptInt(
      context,
      title: tr(context, 'update_mileage'),
      initial: v.mileage,
      suffix: tr(context, 'km'),
    );
    if (value == null || !mounted) return;
    if (value < v.mileage &&
        !await confirm(context, tr(context, 'mileage_lower'))) {
      return;
    }
    if (!mounted) return;
    await context.read<AppState>().updateMileage(v.id!, value);
  }

  /// Confirms and deletes [v] along with all cascaded records, then pops the route.
  Future<void> _delete(Vehicle v) async {
    if (!await confirm(context, tr(context, 'delete_vehicle_confirm'))) return;
    if (!mounted) return;
    await context.read<AppState>().deleteVehicle(v.id!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final v = state.vehicleById(widget.vehicleId);
    if (v == null) return const Scaffold();
    final records = state.servicesFor(v.id!);
    final reminders = state.activeReminders(v.id);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text(tr(context, 'vehicle_details')),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (a) {
              if (a == 'edit') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => VehicleFormScreen(vehicle: v)),
                );
              } else if (a == 'mileage') {
                _updateMileage(v);
              } else if (a == 'delete') {
                _delete(v);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(tr(context, 'edit_vehicle')),
                ),
              ),
              PopupMenuItem(
                value: 'mileage',
                child: ListTile(
                  leading: const Icon(Icons.speed),
                  title: Text(tr(context, 'update_mileage')),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: const Icon(Icons.delete_outline,
                      color: AppColors.overdueFg),
                  title: Text(
                    tr(context, 'delete_vehicle'),
                    style: const TextStyle(color: AppColors.overdueFg),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'vehicle_detail_fab',
        tooltip: tr(context, _tab == 0 ? 'log_service' : 'add_reminder'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _tab == 0
                ? ServiceFormScreen(vehicleId: v.id!)
                : ReminderFormScreen(vehicleId: v.id!),
          ),
        ),
        child: const Icon(Icons.add, size: 30),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          _HeaderCard(
            vehicle: v,
            records: records,
            reminders: reminders,
            onOdometerTap: () => _updateMileage(v),
          ),
          const SizedBox(height: 16),
          PillToggle<int>(
            value: _tab,
            options: [
              (0, '${tr(context, 'history')} (${records.length})', Icons.history),
              (
                1,
                '${tr(context, 'reminders')} (${reminders.length})',
                Icons.notifications_active_outlined,
              ),
            ],
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 16),
          if (_tab == 0) ...[
            if (records.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                    icon: Icons.history, text: tr(context, 'no_services')),
              ),
            for (final s in records) _HistoryCard(record: s),
          ] else ...[
            if (reminders.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.notifications_none,
                  text: tr(context, 'no_reminders'),
                ),
              ),
            for (final r in reminders)
              ReminderTile(reminder: r, showVehicle: false),
          ],
        ],
      ),
    );
  }
}

/// Top summary card showing vehicle metadata, health status, and next-service progress.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.vehicle,
    required this.records,
    required this.reminders,
    required this.onOdometerTap,
  });

  final Vehicle vehicle;
  final List<ServiceRecord> records;
  final List<Reminder> reminders;
  final VoidCallback onOdometerTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = vehicle;
    final worst = reminders.isEmpty
        ? ReminderStatus.upcoming
        : reminders
            .map((r) => r.status(v.mileage))
            .reduce((a, b) => a.index < b.index ? a : b);
    final healthy = worst == ReminderStatus.upcoming;

    // Pick the nearest mileage-based reminder to drive the circular progress ring.
    final kmReminders = reminders.where((r) => r.dueMileage != null).toList()
      ..sort((a, b) => a.dueMileage!.compareTo(b.dueMileage!));
    final next = kmReminders.isEmpty ? null : kmReminders.first;
    final dateNext = next == null
        ? (reminders.where((r) => r.dueDate != null).toList()
              ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!)))
            .firstOrNull
        : null;
    double? progress;
    if (next != null) {
      // Anchor the interval at the highest logged service mileage below the due target.
      final start = records
          .map((s) => s.mileage)
          .where((m) => m <= v.mileage && m < next.dueMileage!)
          .fold<int>(0, (a, b) => b > a ? b : a);
      final span = next.dueMileage! - start;
      progress = span <= 0 ? 1 : ((v.mileage - start) / span).clamp(0.0, 1.0);
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [Color(0xFF1565C0), Color(0xFF004D99)],
              ),
            ),
            child: const Icon(Icons.directions_car_filled,
                color: Colors.white, size: 40),
          ),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                v.subtitle.isNotEmpty ? v.subtitle : v.name,
                style:
                    const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              ),
              if (v.subtitle.isNotEmpty)
                Text(
                  v.name,
                  style:
                      TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                if (v.plate.isNotEmpty)
                  Pill(
                    label: v.plate,
                    icon: Icons.directions_car_outlined,
                    fg: scheme.onSecondaryContainer,
                    bg: scheme.secondaryContainer,
                    fontSize: 13,
                  ),
                Pill(
                  label: tr(context, healthy ? 'healthy' : 'needs_attention'),
                  icon: healthy
                      ? Icons.check_circle_outline
                      : Icons.error_outline,
                  fg: healthy
                      ? const Color(0xFF001B3D)
                      : statusStyle(context, worst).fg,
                  bg: healthy
                      ? const Color(0xFFD6E3FF)
                      : statusStyle(context, worst).bg,
                  fontSize: 13,
                ),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onOdometerTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const IconBox(icon: Icons.speed, size: 44, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context, 'current_odometer'),
                          style: TextStyle(
                              fontSize: 13, color: scheme.onSurfaceVariant),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            '${fmtNum(context, v.mileage)} ${tr(context, 'km')}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              fontFeatures: tabularFigures,
                            ),
                          ),
                        ),
                      ]),
                ),
                if (next != null || dateNext != null) ...[
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(
                      tr(context, 'next_service'),
                      style: TextStyle(
                          fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      next != null
                          ? '${fmtNum(context, next.dueMileage!)} ${tr(context, 'km')}'
                          : fmtDate(context, dateNext!.dueDate!),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: scheme.primary,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ]),
                  if (progress != null) ...[
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: scheme.surfaceContainerHighest,
                        color: progress >= 1
                            ? AppColors.overdueFg
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ] else
                  Icon(Icons.edit_outlined,
                      size: 20, color: scheme.onSurfaceVariant),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tappable service history card that opens [ServiceFormScreen] for editing.
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final ServiceRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = record;
    final (fg, bg) = serviceTint(context, s.type);
    return SurfaceCard(
      margin: const EdgeInsets.only(bottom: 14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ServiceFormScreen(vehicleId: s.vehicleId, record: s),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBox(icon: serviceIcon(s.type), fg: fg, bg: bg),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                serviceTypeLabel(context, s.type),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                '${fmtDate(context, s.date)}  •  ${fmtNum(context, s.mileage)} ${tr(context, 'km')}',
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  fontFeatures: tabularFigures,
                ),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Text(
            fmtMoney(context, s.cost),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
              fontFeatures: tabularFigures,
            ),
          ),
        ]),
        if (s.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              s.notes,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ]),
    );
  }
}
