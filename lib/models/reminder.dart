enum ReminderStatus { overdue, dueSoon, upcoming }

/// A service reminder that can be due by date, by mileage, or both.
class Reminder {
  final int? id;
  final int vehicleId;
  final String type; // key from serviceTypes
  final DateTime? dueDate;
  final int? dueMileage;
  final int notifyDaysBefore;
  final int notifyKmBefore;
  final int? repeatMonths;
  final int? repeatKm;
  final bool done;

  /// Set once the "mileage threshold reached" notification has been shown,
  /// so it is not repeated every time the odometer is updated.
  final bool mileageNotified;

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

  bool get byDate => dueDate != null;
  bool get byMileage => dueMileage != null;

  ReminderStatus status(int currentMileage, [DateTime? now]) {
    now ??= DateTime.now();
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

  /// True when the odometer has entered the "notify" window.
  bool mileageThresholdReached(int currentMileage) =>
      dueMileage != null && currentMileage >= dueMileage! - notifyKmBefore;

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

  /// Builds the next occurrence for a repeating reminder, or null.
  Reminder? nextOccurrence({required DateTime completedOn, required int completedAt}) {
    final hasDate = repeatMonths != null && repeatMonths! > 0;
    final hasKm = repeatKm != null && repeatKm! > 0;
    if (!hasDate && !hasKm) return null;
    return Reminder(
      vehicleId: vehicleId,
      type: type,
      dueDate: hasDate
          ? DateTime(completedOn.year, completedOn.month + repeatMonths!, completedOn.day)
          : null,
      dueMileage: hasKm ? completedAt + repeatKm! : null,
      notifyDaysBefore: notifyDaysBefore,
      notifyKmBefore: notifyKmBefore,
      repeatMonths: repeatMonths,
      repeatKm: repeatKm,
    );
  }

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
