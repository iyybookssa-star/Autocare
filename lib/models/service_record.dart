/// Immutable maintenance service record model with SQLite serialization.
library;

/// Represents a completed maintenance entry logged for a specific vehicle.
class ServiceRecord {
  /// Database primary key (`null` before initial insert).
  final int? id;

  /// Foreign key referencing the parent [Vehicle.id].
  final int vehicleId;

  /// Service category key from `serviceTypes`.
  final String type;

  /// Date on which the maintenance was performed.
  final DateTime date;

  /// Odometer reading in kilometres at the time of service.
  final int mileage;

  /// Total cost paid in SAR.
  final double cost;

  /// Optional notes (workshop name, parts used, observations).
  final String notes;

  /// Creates an immutable [ServiceRecord] instance.
  const ServiceRecord({
    this.id,
    required this.vehicleId,
    required this.type,
    required this.date,
    required this.mileage,
    this.cost = 0,
    this.notes = '',
  });

  /// Serializes this record into a SQLite column map for `services`.
  Map<String, Object?> toMap() => {
        'id': id,
        'vehicle_id': vehicleId,
        'type': type,
        'date': date.millisecondsSinceEpoch,
        'mileage': mileage,
        'cost': cost,
        'notes': notes,
      };

  /// Reconstructs a [ServiceRecord] from a SQLite row map [m].
  factory ServiceRecord.fromMap(Map<String, Object?> m) => ServiceRecord(
        id: m['id'] as int?,
        vehicleId: m['vehicle_id'] as int,
        type: m['type'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        mileage: (m['mileage'] as int?) ?? 0,
        cost: ((m['cost'] as num?) ?? 0).toDouble(),
        notes: (m['notes'] as String?) ?? '',
      );
}
