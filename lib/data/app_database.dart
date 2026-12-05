/// Local SQLite database schema and CRUD persistence layer (`autocare.db`).
library;

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/reminder.dart';
import '../models/service_record.dart';
import '../models/vehicle.dart';

/// Thin CRUD wrapper over the offline SQLite database (`autocare.db`).
class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  /// Opens (or creates) `autocare.db` and enables foreign-key cascading.
  ///
  /// Returns an initialized [AppDatabase] ready for queries.
  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      join(dir, 'autocare.db'),
      version: 1,
      // SQLite disables foreign-key cascades by default per connection.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE vehicles (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            make TEXT,
            model TEXT,
            year INTEGER,
            plate TEXT,
            mileage INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE services (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
            type TEXT NOT NULL,
            date INTEGER NOT NULL,
            mileage INTEGER NOT NULL DEFAULT 0,
            cost REAL NOT NULL DEFAULT 0,
            notes TEXT
          )''');
        await db.execute('''
          CREATE TABLE reminders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
            type TEXT NOT NULL,
            due_date INTEGER,
            due_mileage INTEGER,
            notify_days_before INTEGER NOT NULL DEFAULT 3,
            notify_km_before INTEGER NOT NULL DEFAULT 500,
            repeat_months INTEGER,
            repeat_km INTEGER,
            done INTEGER NOT NULL DEFAULT 0,
            mileage_notified INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute(
            'CREATE INDEX idx_services_vehicle ON services(vehicle_id)');
        await db.execute(
            'CREATE INDEX idx_reminders_vehicle ON reminders(vehicle_id)');
      },
    );
    return AppDatabase._(db);
  }

  // ---------- Vehicles ----------

  /// Returns all stored vehicles ordered alphabetically (case-insensitive).
  Future<List<Vehicle>> vehicles() async =>
      (await _db.query('vehicles', orderBy: 'name COLLATE NOCASE'))
          .map(Vehicle.fromMap)
          .toList();

  /// Inserts [v] into `vehicles` and returns the auto-generated row ID.
  Future<int> insertVehicle(Vehicle v) =>
      _db.insert('vehicles', v.toMap()..remove('id'));

  /// Updates an existing vehicle row matching `v.id`.
  Future<void> updateVehicle(Vehicle v) =>
      _db.update('vehicles', v.toMap(), where: 'id = ?', whereArgs: [v.id]);

  /// Deletes the vehicle with [id] and cascades to its services and reminders.
  Future<void> deleteVehicle(int id) =>
      _db.delete('vehicles', where: 'id = ?', whereArgs: [id]);

  // ---------- Services ----------

  /// Returns all service records ordered newest-first.
  Future<List<ServiceRecord>> services() async =>
      (await _db.query('services', orderBy: 'date DESC, id DESC'))
          .map(ServiceRecord.fromMap)
          .toList();

  /// Inserts [s] into `services` and returns the auto-generated row ID.
  Future<int> insertService(ServiceRecord s) =>
      _db.insert('services', s.toMap()..remove('id'));

  /// Updates an existing service row matching `s.id`.
  Future<void> updateService(ServiceRecord s) =>
      _db.update('services', s.toMap(), where: 'id = ?', whereArgs: [s.id]);

  /// Deletes the service record with [id].
  Future<void> deleteService(int id) =>
      _db.delete('services', where: 'id = ?', whereArgs: [id]);

  // ---------- Reminders ----------

  /// Returns all reminders (both active and completed).
  Future<List<Reminder>> reminders() async =>
      (await _db.query('reminders')).map(Reminder.fromMap).toList();

  /// Inserts [r] into `reminders` and returns the auto-generated row ID.
  Future<int> insertReminder(Reminder r) =>
      _db.insert('reminders', r.toMap()..remove('id'));

  /// Updates an existing reminder row matching `r.id`.
  Future<void> updateReminder(Reminder r) =>
      _db.update('reminders', r.toMap(), where: 'id = ?', whereArgs: [r.id]);

  /// Deletes the reminder with [id].
  Future<void> deleteReminder(int id) =>
      _db.delete('reminders', where: 'id = ?', whereArgs: [id]);
}
