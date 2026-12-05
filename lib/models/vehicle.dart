/// Immutable vehicle data model with SQLite serialization helpers.
library;

/// Represents a user-owned vehicle tracked in AutoCare.
class Vehicle {
  /// Database primary key (`null` before initial insert).
  final int? id;

  /// Required user-assigned nickname (e.g. `Daily Commuter`).
  final String name;

  /// Optional vehicle manufacturer (e.g. `Toyota`).
  final String make;

  /// Optional vehicle model name (e.g. `Camry`).
  final String model;

  /// Optional model year.
  final int? year;

  /// Optional license plate number.
  final String plate;

  /// Current odometer reading in kilometres.
  final int mileage;

  /// Creates an immutable [Vehicle] instance.
  const Vehicle({
    this.id,
    required this.name,
    this.make = '',
    this.model = '',
    this.year,
    this.plate = '',
    this.mileage = 0,
  });

  /// Formats non-empty [make], [model], and [year] into a single display line.
  String get subtitle =>
      [make, model, if (year != null) '$year'].where((s) => s.isNotEmpty).join(' ');

  /// Returns a copy of this vehicle with an updated [id] and/or [mileage].
  Vehicle copyWith({int? id, int? mileage}) => Vehicle(
        id: id ?? this.id,
        name: name,
        make: make,
        model: model,
        year: year,
        plate: plate,
        mileage: mileage ?? this.mileage,
      );

  /// Serializes this vehicle into a SQLite column map for `vehicles`.
  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'make': make,
        'model': model,
        'year': year,
        'plate': plate,
        'mileage': mileage,
      };

  /// Reconstructs a [Vehicle] from a SQLite row map [m].
  factory Vehicle.fromMap(Map<String, Object?> m) => Vehicle(
        id: m['id'] as int?,
        name: m['name'] as String,
        make: (m['make'] as String?) ?? '',
        model: (m['model'] as String?) ?? '',
        year: m['year'] as int?,
        plate: (m['plate'] as String?) ?? '',
        mileage: (m['mileage'] as int?) ?? 0,
      );
}
