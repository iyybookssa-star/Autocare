class Vehicle {
  final int? id;
  final String name;
  final String make;
  final String model;
  final int? year;
  final String plate;
  final int mileage;

  const Vehicle({
    this.id,
    required this.name,
    this.make = '',
    this.model = '',
    this.year,
    this.plate = '',
    this.mileage = 0,
  });

  String get subtitle =>
      [make, model, if (year != null) '$year'].where((s) => s.isNotEmpty).join(' ');

  Vehicle copyWith({int? id, int? mileage}) => Vehicle(
        id: id ?? this.id,
        name: name,
        make: make,
        model: model,
        year: year,
        plate: plate,
        mileage: mileage ?? this.mileage,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'make': make,
        'model': model,
        'year': year,
        'plate': plate,
        'mileage': mileage,
      };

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
