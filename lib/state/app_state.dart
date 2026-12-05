import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';
import '../l10n/strings.dart';
import '../models/reminder.dart';
import '../models/service_record.dart';
import '../models/vehicle.dart';
import '../services/notification_service.dart';

/// Central app state: loads everything from SQLite, keeps it in memory and
/// keeps reminder notifications in sync with the data.
class AppState extends ChangeNotifier {
  AppState(this._db, this._prefs)
      : _lang = _prefs.getString('lang') ?? 'en';

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final NotificationService _notif = NotificationService.instance;

  String _lang;
  String get lang => _lang;
  Locale get locale => Locale(_lang);

  // ---------------- Preferences ----------------
  bool get darkMode => _prefs.getBool('dark_mode') ?? false;
  ThemeMode get themeMode => darkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> setDarkMode(bool dark) async {
    await _prefs.setBool('dark_mode', dark);
    notifyListeners();
  }

  /// Default "notify N days before" used when creating a new reminder.
  int get defaultDaysBefore => _prefs.getInt('default_days_before') ?? 3;

  /// Default "notify N km before" used when creating a new reminder.
  int get defaultKmBefore => _prefs.getInt('default_km_before') ?? 500;

  Future<void> setDefaultDaysBefore(int days) async {
    await _prefs.setInt('default_days_before', days);
    notifyListeners();
  }

  Future<void> setDefaultKmBefore(int km) async {
    await _prefs.setInt('default_km_before', km);
    notifyListeners();
  }

  List<Vehicle> vehicles = [];
  List<ServiceRecord> services = [];
  List<Reminder> reminders = [];

  Future<void> load() async {
    vehicles = await _db.vehicles();
    services = await _db.services();
    reminders = await _db.reminders();
    notifyListeners();
    await _rescheduleAll();
    for (final v in vehicles) {
      await _checkMileage(v.id!);
    }
  }

  Future<void> setLang(String lang) async {
    _lang = lang;
    await _prefs.setString('lang', lang);
    notifyListeners();
    // Notification text is stored at schedule time, so re-create it.
    await _rescheduleAll();
  }

  // ---------------- Queries ----------------
  Vehicle? vehicleById(int id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  List<ServiceRecord> servicesFor(int vehicleId) =>
      services.where((s) => s.vehicleId == vehicleId).toList();

  List<Reminder> activeReminders([int? vehicleId]) {
    final list = reminders
        .where((r) => !r.done && (vehicleId == null || r.vehicleId == vehicleId))
        .toList();
    int rank(Reminder r) =>
        r.status(vehicleById(r.vehicleId)?.mileage ?? 0).index;
    list.sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      if (c != 0) return c;
      final ad = a.dueDate ?? DateTime(9999);
      final bd = b.dueDate ?? DateTime(9999);
      return ad.compareTo(bd);
    });
    return list;
  }

  // ---------------- Vehicles ----------------
  Future<void> saveVehicle(Vehicle v) async {
    if (v.id == null) {
      final id = await _db.insertVehicle(v);
      vehicles.add(v.copyWith(id: id));
    } else {
      await _db.updateVehicle(v);
      final i = vehicles.indexWhere((x) => x.id == v.id);
      if (i >= 0) vehicles[i] = v;
      await _checkMileage(v.id!);
      // vehicle name may appear in scheduled notification text
      for (final r in reminders.where((r) => r.vehicleId == v.id)) {
        await _schedule(r);
      }
    }
    vehicles.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  Future<void> deleteVehicle(int id) async {
    for (final r in reminders.where((r) => r.vehicleId == id)) {
      await _cancel(r.id!);
    }
    await _db.deleteVehicle(id); // services & reminders cascade
    vehicles.removeWhere((v) => v.id == id);
    services.removeWhere((s) => s.vehicleId == id);
    reminders.removeWhere((r) => r.vehicleId == id);
    notifyListeners();
  }

  Future<void> updateMileage(int vehicleId, int mileage) async {
    final v = vehicleById(vehicleId);
    if (v == null) return;
    await saveVehicle(v.copyWith(mileage: mileage));
  }

  // ---------------- Services ----------------
  Future<void> saveService(ServiceRecord s) async {
    if (s.id == null) {
      final id = await _db.insertService(s);
      services.add(ServiceRecord(
        id: id,
        vehicleId: s.vehicleId,
        type: s.type,
        date: s.date,
        mileage: s.mileage,
        cost: s.cost,
        notes: s.notes,
      ));
    } else {
      await _db.updateService(s);
      final i = services.indexWhere((x) => x.id == s.id);
      if (i >= 0) services[i] = s;
    }
    services.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    // A service logged at a higher mileage updates the odometer.
    final v = vehicleById(s.vehicleId);
    if (v != null && s.mileage > v.mileage) {
      await updateMileage(v.id!, s.mileage);
    }
  }

  Future<void> deleteService(int id) async {
    await _db.deleteService(id);
    services.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ---------------- Reminders ----------------
  Future<void> saveReminder(Reminder r) async {
    Reminder saved = r;
    if (r.id == null) {
      final id = await _db.insertReminder(r);
      saved = r.copyWith(id: id);
      reminders.add(saved);
    } else {
      await _db.updateReminder(r);
      final i = reminders.indexWhere((x) => x.id == r.id);
      if (i >= 0) reminders[i] = r;
    }
    notifyListeners();
    await _schedule(saved);
    await _checkMileage(saved.vehicleId);
  }

  Future<void> deleteReminder(int id) async {
    await _cancel(id);
    await _db.deleteReminder(id);
    reminders.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  /// Marks a reminder done; repeating reminders get their next occurrence.
  Future<void> completeReminder(Reminder r) async {
    final done = r.copyWith(done: true);
    await _db.updateReminder(done);
    await _cancel(r.id!);
    final i = reminders.indexWhere((x) => x.id == r.id);
    if (i >= 0) reminders[i] = done;
    notifyListeners();
    final v = vehicleById(r.vehicleId);
    final next = r.nextOccurrence(
      completedOn: DateTime.now(),
      completedAt: v?.mileage ?? 0,
    );
    if (next != null) await saveReminder(next);
  }

  /// Completes active reminders of [type] for a vehicle (called after a
  /// matching service is logged).
  Future<void> completeRemindersOfType(int vehicleId, String type) async {
    final matching = reminders
        .where((r) => !r.done && r.vehicleId == vehicleId && r.type == type)
        .toList();
    for (final r in matching) {
      await completeReminder(r);
    }
  }

  // ---------------- Notifications ----------------
  static int _earlyId(int rid) => rid * 10;
  static int _dueId(int rid) => rid * 10 + 1;
  static int _kmId(int rid) => rid * 10 + 2;

  Future<void> _cancel(int rid) async {
    await _notif.cancel(_earlyId(rid));
    await _notif.cancel(_dueId(rid));
    await _notif.cancel(_kmId(rid));
  }

  String _text(String key, Reminder r, {int? current}) {
    final v = vehicleById(r.vehicleId);
    return trLang(_lang, key)
        .replaceAll('%s', trLang(_lang, 'type_${r.type}'))
        .replaceAll('%v', v?.name ?? '')
        .replaceAll('%k', '${r.dueMileage ?? ''}')
        .replaceAll('%c', '${current ?? v?.mileage ?? ''}');
  }

  Future<void> _schedule(Reminder r) async {
    if (r.id == null) return;
    await _notif.cancel(_earlyId(r.id!));
    await _notif.cancel(_dueId(r.id!));
    if (r.done || r.dueDate == null) return;
    final title = trLang(_lang, 'reminder_due_title');
    final due = DateTime(r.dueDate!.year, r.dueDate!.month, r.dueDate!.day,
        NotificationService.deliveryHour);
    if (r.notifyDaysBefore > 0) {
      await _notif.schedule(
        _earlyId(r.id!),
        due.subtract(Duration(days: r.notifyDaysBefore)),
        title,
        _text('reminder_soon_body', r),
      );
    }
    await _notif.schedule(_dueId(r.id!), due, title, _text('reminder_now_body', r));
  }

  Future<void> _rescheduleAll() async {
    for (final r in reminders) {
      await _schedule(r);
    }
  }

  Future<void> _checkMileage(int vehicleId) async {
    final v = vehicleById(vehicleId);
    if (v == null) return;
    for (final r in reminders.toList()) {
      if (r.vehicleId != vehicleId || r.done || r.id == null) continue;
      if (r.mileageThresholdReached(v.mileage) && !r.mileageNotified) {
        await _notif.showNow(
          _kmId(r.id!),
          trLang(_lang, 'reminder_due_title'),
          _text('reminder_mileage_body', r, current: v.mileage),
        );
        final updated = r.copyWith(mileageNotified: true);
        await _db.updateReminder(updated);
        final i = reminders.indexWhere((x) => x.id == r.id);
        if (i >= 0) reminders[i] = updated;
      } else if (!r.mileageThresholdReached(v.mileage) && r.mileageNotified) {
        // Odometer corrected downwards: allow the alert to fire again later.
        final updated = r.copyWith(mileageNotified: false);
        await _db.updateReminder(updated);
        final i = reminders.indexWhere((x) => x.id == r.id);
        if (i >= 0) reminders[i] = updated;
      }
    }
    notifyListeners();
  }

  Future<void> testNotification() => _notif.showNow(
        999999,
        trLang(_lang, 'app_name'),
        trLang(_lang, 'test_notification_body'),
      );
}
