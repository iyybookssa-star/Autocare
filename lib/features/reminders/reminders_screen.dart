/// Reminders tab listing active reminders across all vehicles with urgency filters.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../models/reminder.dart';
import '../../../state/app_state.dart';
import 'reminder_form_screen.dart';
import 'widgets/reminder_tile.dart';

/// Displays Overdue / Due Soon / Upcoming count cards and the filtered reminder list.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  /// Active status filter selected by tapping one of the top summary cards.
  ReminderStatus? _filter;

  /// Prompts for a vehicle (when multiple exist) and opens [ReminderFormScreen].
  Future<void> _add(BuildContext context, AppState state) async {
    if (state.vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'select_vehicle_first'))),
      );
      return;
    }
    int? vehicleId = state.vehicles.first.id;
    if (state.vehicles.length > 1) {
      vehicleId = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(tr(context, 'vehicle')),
          children: [
            for (final v in state.vehicles)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, v.id),
                child: Row(children: [
                  const Icon(Icons.directions_car_outlined, size: 20),
                  const SizedBox(width: 12),
                  Text(v.name),
                ]),
              ),
          ],
        ),
      );
    }
    if (vehicleId == null || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ReminderFormScreen(vehicleId: vehicleId!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.activeReminders();
    ReminderStatus statusOf(Reminder r) =>
        r.status(state.vehicleById(r.vehicleId)?.mileage ?? 0);
    int count(ReminderStatus s) => all.where((r) => statusOf(r) == s).length;
    final list = _filter == null
        ? all
        : all.where((r) => statusOf(r) == _filter).toList();

    return Scaffold(
      appBar: BrandAppBar(section: tr(context, 'reminders')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'reminders_fab',
        tooltip: tr(context, 'add_reminder'),
        onPressed: () => _add(context, state),
        child: const Icon(Icons.add, size: 30),
      ),
      body: all.isEmpty
          ? EmptyState(
              icon: Icons.notifications_none,
              text: tr(context, 'no_reminders'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Row(children: [
                  for (final s in ReminderStatus.values) ...[
                    if (s != ReminderStatus.overdue) const SizedBox(width: 10),
                    Expanded(
                      child: _CountCard(
                        status: s,
                        count: count(s),
                        selected: _filter == s,
                        onTap: () =>
                            setState(() => _filter = _filter == s ? null : s),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 16),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: EmptyState(
                      icon: Icons.notifications_none,
                      text: tr(context, 'no_reminders'),
                    ),
                  ),
                for (final r in list) ReminderTile(reminder: r),
              ],
            ),
    );
  }
}

/// Interactive status summary card that toggles filtering for [status].
class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.status,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final ReminderStatus status;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = statusStyle(context, status);
    return Material(
      color: s.bg,
      borderRadius: BorderRadius.circular(14),
      elevation: selected ? 3 : 0.5,
      shadowColor: s.fg.withOpacity(0.4),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? s.fg : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(s.icon, color: s.fg, size: 22),
              const Spacer(),
              Text(
                '$count',
                style: TextStyle(
                  color: s.fg,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabularFigures,
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(
              s.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: s.fg,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
