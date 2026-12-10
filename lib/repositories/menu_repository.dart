import 'package:dio/dio.dart';
import '../models/chef.dart';
import '../models/cuisine_region.dart';
import '../models/dish.dart';
import '../models/ingredient.dart';
import 'pb_repository.dart';

class MenuRepository {
  final PbRepository<Dish> dishes;
  final PbRepository<CuisineRegion> regions;
  final PbRepository<Chef> chefs;
  final PbRepository<Ingredient> ingredients;

  MenuRepository({required Dio dio})
    : dishes = PbRepository<Dish>(
        dio: dio,
        collection: 'dishes',
        fromJson: Dish.fromJson,
        defaultExpand: 'region,chef,ingredients',
      ),
      regions = PbRepository<CuisineRegion>(
        dio: dio,
        collection: 'cuisine_regions',
        fromJson: CuisineRegion.fromJson,
      ),
      chefs = PbRepository<Chef>(
        dio: dio,
        collection: 'chefs',
        fromJson: Chef.fromJson,
        defaultExpand: 'specialtyRegion',
      ),
      ingredients = PbRepository<Ingredient>(
        dio: dio,
        collection: 'ingredients',
        fromJson: Ingredient.fromJson,
      );

  /// Серверный поиск, фильтрация по 5 критериям, сортировка и постраничный вывод блюд
  Future<PaginatedResult<Dish>> searchDishes({
    int page = 1,
    int perPage = 6,
    String searchQuery = '',
    String? categoryCode,
    String? regionId,
    int? maxSpiciness,
    bool onlyVegetarian = false,
    String? excludeIngredientId,
    String sort = '-created',
  }) async {
    final parts = <String>[];

    final escapedSearch = searchQuery.trim().replaceAll('"', '\\"');
    if (escapedSearch.isNotEmpty) {
      parts.add(
        '(title ~ "$escapedSearch" || articleCode ~ "$escapedSearch" || description ~ "$escapedSearch")',
      );
    }
    if (categoryCode != null && categoryCode.isNotEmpty) {
      parts.add('category = "$categoryCode"');
    }
    if (regionId != null && regionId.isNotEmpty) {
      parts.add('region = "$regionId"');
    }
    if (maxSpiciness != null && maxSpiciness < 5) {
      parts.add('spicinessLevel <= $maxSpiciness');
    }
    if (onlyVegetarian) {
      parts.add('isVegetarian = true');
    }
    if (excludeIngredientId != null && excludeIngredientId.isNotEmpty) {
      parts.add('ingredients ?!~ "$excludeIngredientId"');
    }

    return dishes.getList(
      page: page,
      perPage: perPage,
      filter: parts.join(' && '),
      sort: sort,
    );
  }
}
