class Ingredient {
  final String id;
  final String name;
  final String
  category; // 'Мясо и птица', 'Специи и соусы', 'Овощи и грибы', 'Бакалея', 'Морепродукты'
  final bool isAllergen;
  final DateTime? deletedAt;

  const Ingredient({
    required this.id,
    required this.name,
    required this.category,
    this.isAllergen = false,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  Ingredient copyWith({
    String? id,
    String? name,
    String? category,
    bool? isAllergen,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      isAllergen: isAllergen ?? this.isAllergen,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'isAllergen': isAllergen,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    final rawDeleted = json['deletedAt'] as String?;
    return Ingredient(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'Прочее',
      isAllergen: json['isAllergen'] as bool? ?? false,
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ingredient && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
