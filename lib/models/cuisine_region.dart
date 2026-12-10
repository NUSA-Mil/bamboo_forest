class CuisineRegion {
  final String id;
  final String code;
  final String name;
  final String description;
  final DateTime? deletedAt;

  const CuisineRegion({
    required this.id,
    required this.code,
    required this.name,
    this.description = '',
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  CuisineRegion copyWith({
    String? id,
    String? code,
    String? name,
    String? description,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return CuisineRegion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      description: description ?? this.description,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'description': description,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory CuisineRegion.fromJson(Map<String, dynamic> json) {
    final rawDeleted = json['deletedAt'] as String?;
    return CuisineRegion(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CuisineRegion &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
