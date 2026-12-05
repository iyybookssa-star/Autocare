import 'package:autocare/models/reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 1, 10);

  test('date reminder status', () {
    Reminder r(DateTime d) => Reminder(vehicleId: 1, type: 'oil_change', dueDate: d);
    expect(r(DateTime(2026, 1, 9)).status(0, now), ReminderStatus.overdue);
    expect(r(DateTime(2026, 1, 12)).status(0, now), ReminderStatus.dueSoon);
    expect(r(DateTime(2026, 3, 1)).status(0, now), ReminderStatus.upcoming);
  });

  test('mileage reminder status and threshold', () {
    const r = Reminder(vehicleId: 1, type: 'oil_change', dueMileage: 10000);
    expect(r.status(9000, now), ReminderStatus.upcoming);
    expect(r.status(9600, now), ReminderStatus.dueSoon);
    expect(r.mileageThresholdReached(9600), isTrue);
    expect(r.status(10000, now), ReminderStatus.overdue);
  });

  test('repeating reminder rolls forward', () {
    const r = Reminder(
      vehicleId: 1,
      type: 'oil_change',
      dueMileage: 10000,
      repeatKm: 5000,
      repeatMonths: 6,
    );
    final next = r.nextOccurrence(completedOn: now, completedAt: 10200)!;
    expect(next.dueMileage, 15200);
    expect(next.dueDate, DateTime(2026, 7, 10));
    expect(next.done, isFalse);
  });

  test('non-repeating reminder has no next occurrence', () {
    const r = Reminder(vehicleId: 1, type: 'battery', dueMileage: 1);
    expect(r.nextOccurrence(completedOn: now, completedAt: 0), isNull);
  });
}
