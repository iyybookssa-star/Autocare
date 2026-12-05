class ServiceRecord {
  final int? id;
  final int vehicleId;
  final String type; // key from serviceTypes
  final DateTime date;
  final int mileage;
  final double cost;
  final String notes;

  const ServiceRecord({
    this.id,
    required this.vehicleId,
    required this.type,
    required this.date,
    required this.mileage,
    this.cost = 0,
    this.notes = '',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'vehicle_id': vehicleId,
        'type': type,
        'date': date.millisecondsSinceEpoch,
        'mileage': mileage,
        'cost': cost,
        'notes': notes,
      };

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
