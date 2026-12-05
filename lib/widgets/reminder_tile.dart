import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reminder.dart';
import '../screens/reminder_form_screen.dart';
import '../state/app_state.dart';
import 'common.dart';

/// Reminder card (Stitch "Reminders" design): status pill, check button,
/// title, vehicle line, due text and repeat pill.
class ReminderTile extends StatelessWidget {
  const ReminderTile({super.key, required this.reminder, this.showVehicle = true});
  final Reminder reminder;
  final bool showVehicle;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final r = reminder;
    final v = state.vehicleById(r.vehicleId);
    final km = v?.mileage ?? 0;
    final status = r.status(km);
    final repeat = repeatText(context, r);
    final dueText = reminderDueText(context, r, km);
    final vehicleLabel = v == null
        ? null
        : (v.subtitle.isNotEmpty ? '${v.name} · ${v.subtitle}' : v.name);

    final due = Text(
      dueText,
      style: TextStyle(
        fontSize: 15,
        fontFeatures: tabularFigures,
        color: status == ReminderStatus.overdue
            ? statusStyle(context, status).fg
            : scheme.onSurface,
      ),
    );
    final repeatPill = repeat == null
        ? null
        : Pill(label: repeat, icon: Icons.repeat, fontSize: 12);

    return SurfaceCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReminderFormScreen(vehicleId: r.vehicleId, reminder: r),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          StatusChip(status),
          const Spacer(),
          Material(
            color: scheme.surfaceContainerHigh,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: tr(context, 'mark_done'),
              icon: Icon(Icons.check, color: scheme.onSurfaceVariant),
              onPressed: () async {
                await context.read<AppState>().completeReminder(r);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr(context, 'done'))),
                  );
                }
              },
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Text(serviceTypeLabel(context, r.type),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        if (showVehicle && vehicleLabel != null) ...[
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.directions_car_outlined, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(vehicleLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
            ),
          ]),
        ],
        const SizedBox(height: 12),
        if (repeatPill == null)
          due
        else
          LayoutBuilder(builder: (context, c) {
            // Put the repeat pill on the same line when there is room.
            final long = dueText.length + (repeat?.length ?? 0) > 34;
            return long
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    due,
                    const SizedBox(height: 8),
                    repeatPill,
                  ])
                : Row(children: [Expanded(child: due), repeatPill]);
          }),
      ]),
    );
  }
}
