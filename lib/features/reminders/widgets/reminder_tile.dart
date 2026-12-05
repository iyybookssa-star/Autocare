/// Reusable reminder list card displaying urgency status, vehicle, due info, and complete action.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../models/reminder.dart';
import '../../../state/app_state.dart';
import '../reminder_form_screen.dart';

/// Card representing a single active [reminder].
///
/// Tapping the card opens [ReminderFormScreen] for editing; tapping the check
/// button marks the reminder complete (and rolls repeating reminders forward).
class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    this.showVehicle = true,
  });

  /// Reminder data to render.
  final Reminder reminder;

  /// Whether to show the parent vehicle subtitle (hidden on Vehicle Details).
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
          builder: (_) =>
              ReminderFormScreen(vehicleId: r.vehicleId, reminder: r),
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
        Text(
          serviceTypeLabel(context, r.type),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        if (showVehicle && vehicleLabel != null) ...[
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.directions_car_outlined,
                size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                vehicleLabel,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 12),
        if (repeatPill == null)
          due
        else
          LayoutBuilder(builder: (context, c) {
            // Stack vertically when combined labels would crowd a single row.
            final long = dueText.length + (repeat?.length ?? 0) > 34;
            return long
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      due,
                      const SizedBox(height: 8),
                      repeatPill,
                    ],
                  )
                : Row(children: [Expanded(child: due), repeatPill]);
          }),
      ]),
    );
  }
}
