/// Maintenance reminder model with urgency calculation and repeat-rollover logic.
library;

/// Urgency level of an active reminder, ordered from most to least urgent.
enum ReminderStatus { overdue, dueSoon, upcoming }

/// A maintenance reminder triggered by due date, due mileage, or both.
class Reminder {
  /// Database primary key (`null` before initial insert).
  final int? id;

  /// Foreign key referencing the parent [Vehicle.id].
  final int vehicleId;

  /// Service category key from `serviceTypes`.
  final String type;

  /// Target due date, or `null` for mileage-only reminders.
  final DateTime? dueDate;

  /// Target odometer reading in km, or `null` for date-only reminders.
  final int? dueMileage;

  /// Number of days before [dueDate] to mark as due soon and send an early alert.
  final int notifyDaysBefore;

  /// Kilometres before [dueMileage] to mark as due soon and fire a mileage alert.
  final int notifyKmBefore;

  /// Optional repeat interval in months when the reminder is completed.
  final int? repeatMonths;

  /// Optional repeat interval in kilometres when the reminder is completed.
  final int? repeatKm;

  /// Whether this reminder has been completed.
  final bool done;

  /// Tracks whether the mileage-threshold alert has already fired so it does
  /// not re-trigger on every subsequent odometer update.
  final bool mileageNotified;

  /// Creates an immutable [Reminder] instance.
  const Reminder({
    this.id,
    required this.vehicleId,
    required this.type,
    this.dueDate,
    this.dueMileage,
    this.notifyDaysBefore = 3,
    this.notifyKmBefore = 500,
    this.repeatMonths,
    this.repeatKm,
    this.done = false,
    this.mileageNotified = false,
  });

  /// Whether this reminder tracks a calendar due date.
  bool get byDate => dueDate != null;

  /// Whether this reminder tracks an odometer due mileage.
  bool get byMileage => dueMileage != null;

  /// Computes the urgency [ReminderStatus] against [currentMileage] and [now].
  ///
  /// Returns [ReminderStatus.overdue] if either date or mileage is past due,
  /// [ReminderStatus.dueSoon] if within either lead-time window, or
  /// [ReminderStatus.upcoming] otherwise.
  ReminderStatus status(int currentMileage, [DateTime? now]) {
    now ??= DateTime.now();
    // Strip time-of-day so due-today reminders are "due soon", not overdue.
    final today = DateTime(now.year, now.month, now.day);
    bool overdue = false;
    bool soon = false;
    if (dueDate != null) {
      final d = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
      if (d.isBefore(today)) overdue = true;
      if (!d.isAfter(today.add(Duration(days: notifyDaysBefore)))) soon = true;
    }
    if (dueMileage != null) {
      if (currentMileage >= dueMileage!) overdue = true;
      if (currentMileage >= dueMileage! - notifyKmBefore) soon = true;
    }
    if (overdue) return ReminderStatus.overdue;
    if (soon) return ReminderStatus.dueSoon;
    return ReminderStatus.upcoming;
  }

  /// Returns `true` when [currentMileage] has reached or passed the alert window.
  bool mileageThresholdReached(int currentMileage) =>
      dueMileage != null && currentMileage >= dueMileage! - notifyKmBefore;

  /// Returns a copy of this reminder with updated [id], [done], or [mileageNotified].
  Reminder copyWith({
    int? id,
    bool? done,
    bool? mileageNotified,
  }) =>
      Reminder(
        id: id ?? this.id,
        vehicleId: vehicleId,
        type: type,
        dueDate: dueDate,
        dueMileage: dueMileage,
        notifyDaysBefore: notifyDaysBefore,
        notifyKmBefore: notifyKmBefore,
        repeatMonths: repeatMonths,
        repeatKm: repeatKm,
        done: done ?? this.done,
        mileageNotified: mileageNotified ?? this.mileageNotified,
      );

  /// Computes the next reminder occurrence when a repeating reminder completes.
  ///
  /// Rolls forward from [completedOn] by [repeatMonths] and/or from
  /// [completedAt] by [repeatKm]. Returns `null` if neither repeat interval is set.
  Reminder? nextOccurrence({
    required DateTime completedOn,
    required int completedAt,
  }) {
    final hasDate = repeatMonths != null && repeatMonths! > 0;
    final hasKm = repeatKm != null && repeatKm! > 0;
    if (!hasDate && !hasKm) return null;
    return Reminder(
      vehicleId: vehicleId,
      type: type,
      dueDate: hasDate
          ? DateTime(
              completedOn.year, completedOn.month + repeatMonths!, completedOn.day)
          : null,
      dueMileage: hasKm ? completedAt + repeatKm! : null,
      notifyDaysBefore: notifyDaysBefore,
      notifyKmBefore: notifyKmBefore,
      repeatMonths: repeatMonths,
      repeatKm: repeatKm,
    );
  }

  /// Serializes this reminder into a SQLite column map for `reminders`.
  Map<String, Object?> toMap() => {
        'id': id,
        'vehicle_id': vehicleId,
        'type': type,
        'due_date': dueDate?.millisecondsSinceEpoch,
        'due_mileage': dueMileage,
        'notify_days_before': notifyDaysBefore,
        'notify_km_before': notifyKmBefore,
        'repeat_months': repeatMonths,
        'repeat_km': repeatKm,
        'done': done ? 1 : 0,
        'mileage_notified': mileageNotified ? 1 : 0,
      };

  /// Reconstructs a [Reminder] from a SQLite row map [m].
  factory Reminder.fromMap(Map<String, Object?> m) => Reminder(
        id: m['id'] as int?,
        vehicleId: m['vehicle_id'] as int,
        type: m['type'] as String,
        dueDate: m['due_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['due_date'] as int),
        dueMileage: m['due_mileage'] as int?,
        notifyDaysBefore: (m['notify_days_before'] as int?) ?? 3,
        notifyKmBefore: (m['notify_km_before'] as int?) ?? 500,
        repeatMonths: m['repeat_months'] as int?,
        repeatKm: m['repeat_km'] as int?,
        done: (m['done'] as int? ?? 0) == 1,
        mileageNotified: (m['mileage_notified'] as int? ?? 0) == 1,
      );
}
