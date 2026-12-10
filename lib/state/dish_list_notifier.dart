import 'package:flutter/foundation.dart';
import '../core/api_exceptions.dart';
import '../models/chef.dart';
import '../models/cuisine_region.dart';
import '../models/dish.dart';
import '../models/ingredient.dart';
import '../repositories/menu_repository.dart';

class DishListNotifier extends ChangeNotifier {
  final MenuRepository _menuRepository;

  DishListNotifier({required this._menuRepository});

  List<Dish> _dishes = const [];
  List<CuisineRegion> _regions = const [];
  List<Chef> _chefs = const [];
  List<Ingredient> _ingredients = const [];

  bool _isLoading = false;
  String? _errorMessage;

  // Параметры фильтрации, поиска, сортировки и пагинации
  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedRegionId;
  int _maxSpiciness = 5;
  bool _onlyVegetarian = false;
  String? _excludeIngredientId;
  String _sort = '-created';
  int _page = 1;
  final int _perPage = 6;
  int _totalItems = 0;
  int _totalPages = 1;

  // Множественный выбор для массового удаления (п. 16)
  final Set<String> _selectedIds = <String>{};

  List<Dish> get dishes => _dishes;
  List<CuisineRegion> get regions => _regions;
  List<Chef> get chefs => _chefs;
  List<Ingredient> get ingredients => _ingredients;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;
  String? get selectedRegionId => _selectedRegionId;
  int get maxSpiciness => _maxSpiciness;
  bool get onlyVegetarian => _onlyVegetarian;
  String? get excludeIngredientId => _excludeIngredientId;
  String get sort => _sort;
  int get page => _page;
  int get perPage => _perPage;
  int get totalItems => _totalItems;
  int get totalPages => _totalPages;
  Set<String> get selectedIds => Set.unmodifiable(_selectedIds);

  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      (_selectedCategory != null && _selectedCategory!.isNotEmpty) ||
      (_selectedRegionId != null && _selectedRegionId!.isNotEmpty) ||
      _maxSpiciness < 5 ||
      _onlyVegetarian ||
      (_excludeIngredientId != null && _excludeIngredientId!.isNotEmpty);

  /// Применение параметров из URL при открытии / обновлении страницы (п. 14)
  void applyUrlParams(Map<String, String> params) {
    _searchQuery = params['q'] ?? '';
    _selectedCategory = (params['cat']?.isNotEmpty ?? false)
        ? params['cat']
        : null;
    _selectedRegionId = (params['reg']?.isNotEmpty ?? false)
        ? params['reg']
        : null;
    _maxSpiciness = int.tryParse(params['spice'] ?? '') ?? 5;
    _onlyVegetarian = params['veg'] == '1';
    _excludeIngredientId = (params['noIng']?.isNotEmpty ?? false)
        ? params['noIng']
        : null;
    _sort = (params['sort']?.isNotEmpty ?? false)
        ? params['sort']!
        : '-created';
    _page = int.tryParse(params['page'] ?? '') ?? 1;
  }

  /// Формирование query-параметров для синхронизации с URL (п. 14)
  Map<String, String> buildUrlParams() {
    final map = <String, String>{};
    if (_searchQuery.isNotEmpty) map['q'] = _searchQuery;
    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      map['cat'] = _selectedCategory!;
    }
    if (_selectedRegionId != null && _selectedRegionId!.isNotEmpty) {
      map['reg'] = _selectedRegionId!;
    }
    if (_maxSpiciness < 5) map['spice'] = _maxSpiciness.toString();
    if (_onlyVegetarian) map['veg'] = '1';
    if (_excludeIngredientId != null && _excludeIngredientId!.isNotEmpty) {
      map['noIng'] = _excludeIngredientId!;
    }
    if (_sort != '-created') map['sort'] = _sort;
    if (_page > 1) map['page'] = _page.toString();
    return map;
  }

  Future<void> loadReferences() async {
    try {
      final results = await Future.wait<dynamic>([
        _menuRepository.regions.getAll(sort: 'name'),
        _menuRepository.chefs.getAll(sort: 'fullName'),
        _menuRepository.ingredients.getAll(sort: 'name'),
      ]);
      _regions = results[0] as List<CuisineRegion>;
      _chefs = results[1] as List<Chef>;
      _ingredients = results[2] as List<Ingredient>;
      notifyListeners();
    } catch (_) {
      // Справочники догружаются в фоне
    }
  }

  Future<void> loadDishes({bool alsoLoadReferences = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (alsoLoadReferences && _regions.isEmpty) {
        await loadReferences();
      }

      final result = await _menuRepository.searchDishes(
        page: _page,
        perPage: _perPage,
        searchQuery: _searchQuery,
        categoryCode: _selectedCategory,
        regionId: _selectedRegionId,
        maxSpiciness: _maxSpiciness,
        onlyVegetarian: _onlyVegetarian,
        excludeIngredientId: _excludeIngredientId,
        sort: _sort,
      );

      _dishes = result.items;
      _page = result.page;
      _totalItems = result.totalItems;
      _totalPages = result.totalPages < 1 ? 1 : result.totalPages;
      _selectedIds.removeWhere((id) => !_dishes.any((d) => d.id == id));
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка загрузки меню: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setSearchQuery(String value) async {
    _searchQuery = value;
    _page = 1;
    await loadDishes();
  }

  Future<void> setCategory(String? categoryCode) async {
    _selectedCategory = categoryCode;
    _page = 1;
    await loadDishes();
  }

  Future<void> setRegion(String? regionId) async {
    _selectedRegionId = regionId;
    _page = 1;
    await loadDishes();
  }

  Future<void> setMaxSpiciness(int level) async {
    _maxSpiciness = level;
    _page = 1;
    await loadDishes();
  }

  Future<void> setOnlyVegetarian(bool value) async {
    _onlyVegetarian = value;
    _page = 1;
    await loadDishes();
  }

  Future<void> setExcludeIngredient(String? ingredientId) async {
    _excludeIngredientId = ingredientId;
    _page = 1;
    await loadDishes();
  }

  Future<void> setSort(String sortValue) async {
    _sort = sortValue;
    _page = 1;
    await loadDishes();
  }

  Future<void> setPage(int newPage) async {
    if (newPage < 1 || newPage > _totalPages || newPage == _page) return;
    _page = newPage;
    await loadDishes();
  }

  Future<void> resetFilters() async {
    _searchQuery = '';
    _selectedCategory = null;
    _selectedRegionId = null;
    _maxSpiciness = 5;
    _onlyVegetarian = false;
    _excludeIngredientId = null;
    _sort = '-created';
    _page = 1;
    await loadDishes();
  }

  void toggleSelection(String dishId) {
    if (_selectedIds.contains(dishId)) {
      _selectedIds.remove(dishId);
    } else {
      _selectedIds.add(dishId);
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    notifyListeners();
  }

  Future<Dish> createDish(Map<String, dynamic> payload) async {
    final created = await _menuRepository.dishes.create(payload);
    await loadDishes();
    return created;
  }

  Future<Dish> updateDish(String id, Map<String, dynamic> payload) async {
    final updated = await _menuRepository.dishes.update(id, payload);
    await loadDishes();
    return updated;
  }

  /// Мягкое удаление (в корзину)
  Future<void> softDeleteDish(String id) async {
    await _menuRepository.dishes.softDelete(id);
    _selectedIds.remove(id);
    await loadDishes();
  }

  /// Физическое удаление
  Future<void> hardDeleteDish(String id) async {
    await _menuRepository.dishes.hardDelete(id);
    _selectedIds.remove(id);
    await loadDishes();
  }

  /// Массовое удаление выбранных блюд
  Future<void> bulkSoftDeleteSelected() async {
    if (_selectedIds.isEmpty) return;
    await _menuRepository.dishes.bulkSoftDelete(_selectedIds.toList());
    _selectedIds.clear();
    await loadDishes();
  }
}
