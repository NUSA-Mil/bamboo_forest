import 'ingredient.dart';

enum DishCategory {
  cold('cold', 'Холодные закуски'),
  hot('hot', 'Горячие блюда'),
  soups('soups', 'Супы'),
  dimsum('dimsum', 'Димсамы и выпечка'),
  noodles('noodles', 'Лапша и рис');

  final String code;
  final String label;

  const DishCategory(this.code, this.label);

  static DishCategory fromCode(String? code) {
    for (final value in DishCategory.values) {
      if (value.code == code) return value;
    }
    return DishCategory.hot;
  }
}

class Dish {
  final String id;
  final String articleCode;
  final String title;
  final String regionId;
  final String? regionName;
  final String chefId;
  final String? chefName;
  final DishCategory category;
  final int spicinessLevel; // 0..5
  final int price;
  final int weightGrams;
  final bool isVegetarian;
  final String description;
  final List<String> ingredientIds;
  final List<Ingredient> expandedIngredients;
  final DateTime? deletedAt;

  const Dish({
    required this.id,
    required this.articleCode,
    required this.title,
    required this.regionId,
    this.regionName,
    required this.chefId,
    this.chefName,
    required this.category,
    required this.spicinessLevel,
    required this.price,
    required this.weightGrams,
    this.isVegetarian = false,
    this.description = '',
    this.ingredientIds = const [],
    this.expandedIngredients = const [],
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  bool get hasAllergens => expandedIngredients.any((i) => i.isAllergen);

  Dish copyWith({
    String? id,
    String? articleCode,
    String? title,
    String? regionId,
    String? regionName,
    String? chefId,
    String? chefName,
    DishCategory? category,
    int? spicinessLevel,
    int? price,
    int? weightGrams,
    bool? isVegetarian,
    String? description,
    List<String>? ingredientIds,
    List<Ingredient>? expandedIngredients,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Dish(
      id: id ?? this.id,
      articleCode: articleCode ?? this.articleCode,
      title: title ?? this.title,
      regionId: regionId ?? this.regionId,
      regionName: regionName ?? this.regionName,
      chefId: chefId ?? this.chefId,
      chefName: chefName ?? this.chefName,
      category: category ?? this.category,
      spicinessLevel: spicinessLevel ?? this.spicinessLevel,
      price: price ?? this.price,
      weightGrams: weightGrams ?? this.weightGrams,
      isVegetarian: isVegetarian ?? this.isVegetarian,
      description: description ?? this.description,
      ingredientIds: ingredientIds ?? this.ingredientIds,
      expandedIngredients: expandedIngredients ?? this.expandedIngredients,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'articleCode': articleCode,
    'title': title,
    'region': regionId,
    'chef': chefId,
    'category': category.code,
    'spicinessLevel': spicinessLevel,
    'price': price,
    'weightGrams': weightGrams,
    'isVegetarian': isVegetarian,
    'description': description,
    'ingredients': ingredientIds,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory Dish.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    String? parsedRegionName;
    String? parsedChefName;
    List<Ingredient> parsedIngredients = const [];

    if (expand is Map<String, dynamic>) {
      final regObj = expand['region'];
      if (regObj is Map<String, dynamic>) {
        parsedRegionName = regObj['name'] as String?;
      }
      final chefObj = expand['chef'];
      if (chefObj is Map<String, dynamic>) {
        parsedChefName = chefObj['fullName'] as String?;
      }
      final ingList = expand['ingredients'];
      if (ingList is List) {
        final list = <Ingredient>[];
        for (final item in ingList) {
          if (item is Map<String, dynamic>) {
            list.add(Ingredient.fromJson(item));
          }
        }
        parsedIngredients = list;
      }
    }

    final rawIngIds = json['ingredients'];
    final ingIds = rawIngIds is List
        ? rawIngIds.map((e) => e.toString()).toList()
        : const <String>[];

    final rawDeleted = json['deletedAt'] as String?;

    return Dish(
      id: json['id'] as String? ?? '',
      articleCode: json['articleCode'] as String? ?? '',
      title: json['title'] as String? ?? '',
      regionId: json['region'] as String? ?? '',
      regionName: parsedRegionName,
      chefId: json['chef'] as String? ?? '',
      chefName: parsedChefName,
      category: DishCategory.fromCode(json['category'] as String?),
      spicinessLevel: (json['spicinessLevel'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      weightGrams: (json['weightGrams'] as num?)?.toInt() ?? 0,
      isVegetarian: json['isVegetarian'] as bool? ?? false,
      description: json['description'] as String? ?? '',
      ingredientIds: ingIds,
      expandedIngredients: parsedIngredients,
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Dish && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
