enum TableZone {
  mainHall('main_hall', 'Основной зал'),
  terrace('terrace', 'Терраса'),
  vip('vip', 'VIP-комната');

  final String code;
  final String label;

  const TableZone(this.code, this.label);

  static TableZone fromCode(String? code) {
    for (final zone in TableZone.values) {
      if (zone.code == code) return zone;
    }
    return TableZone.mainHall;
  }
}

class RestaurantTable {
  final String id;
  final int number;
  final TableZone zone;
  final int capacity;
  final DateTime? deletedAt;

  const RestaurantTable({
    required this.id,
    required this.number,
    required this.zone,
    required this.capacity,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  String get displayTitle => 'Стол №$number (${zone.label}, до $capacity чел.)';

  RestaurantTable copyWith({
    String? id,
    int? number,
    TableZone? zone,
    int? capacity,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return RestaurantTable(
      id: id ?? this.id,
      number: number ?? this.number,
      zone: zone ?? this.zone,
      capacity: capacity ?? this.capacity,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'number': number,
    'zone': zone.code,
    'capacity': capacity,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory RestaurantTable.fromJson(Map<String, dynamic> json) {
    final rawDeleted = json['deletedAt'] as String?;
    return RestaurantTable(
      id: json['id'] as String? ?? '',
      number: (json['number'] as num?)?.toInt() ?? 1,
      zone: TableZone.fromCode(json['zone'] as String?),
      capacity: (json['capacity'] as num?)?.toInt() ?? 2,
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RestaurantTable &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
