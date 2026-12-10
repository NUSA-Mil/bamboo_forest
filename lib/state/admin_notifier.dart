import 'package:flutter/foundation.dart';
import '../core/api_exceptions.dart';
import '../models/chef.dart';
import '../models/club_member.dart';
import '../models/cuisine_region.dart';
import '../models/dish.dart';
import '../models/ingredient.dart';
import '../models/promo_code.dart';
import '../models/restaurant_table.dart';
import '../repositories/club_repository.dart';
import '../repositories/menu_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/reservation_repository.dart';

class AdminNotifier extends ChangeNotifier {
  final MenuRepository _menuRepository;
  final ReservationRepository _reservationRepository;
  final OrderRepository _orderRepository;
  final ClubRepository _clubRepository;

  AdminNotifier({
    required this._menuRepository,
    required this._reservationRepository,
    required this._orderRepository,
    required this._clubRepository,
  });

  // Активные справочники
  List<CuisineRegion> _regions = const [];
  List<Chef> _chefs = const [];
  List<Ingredient> _ingredients = const [];
  List<RestaurantTable> _tables = const [];
  List<PromoCode> _promoCodes = const [];
  List<ClubMember> _clubMembers = const [];

  // Корзина логически удалённых записей (Soft Delete)
  List<Dish> _deletedDishes = const [];
  List<Chef> _deletedChefs = const [];
  List<Ingredient> _deletedIngredients = const [];
  List<PromoCode> _deletedPromos = const [];

  // Аналитический отчёт (п. 20)
  RestaurantAnalyticsSummary? _analytics;

  bool _isLoading = false;
  String? _errorMessage;

  List<CuisineRegion> get regions => _regions;
  List<Chef> get chefs => _chefs;
  List<Ingredient> get ingredients => _ingredients;
  List<RestaurantTable> get tables => _tables;
  List<PromoCode> get promoCodes => _promoCodes;
  List<ClubMember> get clubMembers => _clubMembers;

  List<Dish> get deletedDishes => _deletedDishes;
  List<Chef> get deletedChefs => _deletedChefs;
  List<Ingredient> get deletedIngredients => _deletedIngredients;
  List<PromoCode> get deletedPromos => _deletedPromos;

  RestaurantAnalyticsSummary? get analytics => _analytics;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalDeletedCount =>
      _deletedDishes.length +
      _deletedChefs.length +
      _deletedIngredients.length +
      _deletedPromos.length;

  /// Загрузка всех справочников администратора
  Future<void> loadAllReferences() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _menuRepository.regions.getAll(sort: 'name'),
        _menuRepository.chefs.getAll(sort: 'fullName'),
        _menuRepository.ingredients.getAll(sort: 'name'),
        _reservationRepository.tables.getAll(sort: 'number'),
        _orderRepository.promoCodes.getAll(sort: '-created'),
        _clubRepository.members.getAll(sort: 'cardNumber'),
      ]);

      _regions = results[0] as List<CuisineRegion>;
      _chefs = results[1] as List<Chef>;
      _ingredients = results[2] as List<Ingredient>;
      _tables = results[3] as List<RestaurantTable>;
      _promoCodes = results[4] as List<PromoCode>;
      _clubMembers = results[5] as List<ClubMember>;

      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка загрузки справочников: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- CRUD Регионы ---
  Future<void> saveRegion({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    if (id == null) {
      await _menuRepository.regions.create(data);
    } else {
      await _menuRepository.regions.update(id, data);
    }
    await loadAllReferences();
  }

  Future<void> deleteRegion(String id) async {
    await _menuRepository.regions.softDelete(id);
    await loadAllReferences();
  }

  // --- CRUD Повара ---
  Future<void> saveChef({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    if (id == null) {
      await _menuRepository.chefs.create(data);
    } else {
      await _menuRepository.chefs.update(id, data);
    }
    await loadAllReferences();
  }

  Future<void> softDeleteChef(String id) async {
    await _menuRepository.chefs.softDelete(id);
    await loadAllReferences();
  }

  // --- CRUD Ингредиенты ---
  Future<void> saveIngredient({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    if (id == null) {
      await _menuRepository.ingredients.create(data);
    } else {
      await _menuRepository.ingredients.update(id, data);
    }
    await loadAllReferences();
  }

  Future<void> softDeleteIngredient(String id) async {
    await _menuRepository.ingredients.softDelete(id);
    await loadAllReferences();
  }

  // --- CRUD Столики ---
  Future<void> saveTable({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    if (id == null) {
      await _reservationRepository.tables.create(data);
    } else {
      await _reservationRepository.tables.update(id, data);
    }
    await loadAllReferences();
  }

  Future<void> deleteTable(String id) async {
    await _reservationRepository.tables.softDelete(id);
    await loadAllReferences();
  }

  // --- CRUD Промокоды ---
  Future<void> savePromo({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    if (id == null) {
      await _orderRepository.promoCodes.create(data);
    } else {
      await _orderRepository.promoCodes.update(id, data);
    }
    await loadAllReferences();
  }

  Future<void> softDeletePromo(String id) async {
    await _orderRepository.promoCodes.softDelete(id);
    await loadAllReferences();
  }

  // --- Управление клубными картами ---
  Future<void> updateClubMember(String id, Map<String, dynamic> data) async {
    await _clubRepository.members.update(id, data);
    await loadAllReferences();
  }

  // --- Корзина удалённых записей (п. 16) ---
  Future<void> loadTrashBin() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _menuRepository.dishes.getDeleted(),
        _menuRepository.chefs.getDeleted(),
        _menuRepository.ingredients.getDeleted(),
        _orderRepository.promoCodes.getDeleted(),
      ]);

      _deletedDishes = results[0] as List<Dish>;
      _deletedChefs = results[1] as List<Chef>;
      _deletedIngredients = results[2] as List<Ingredient>;
      _deletedPromos = results[3] as List<PromoCode>;

      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка загрузки корзины: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> restoreDish(String id) async {
    await _menuRepository.dishes.restore(id);
    await loadTrashBin();
  }

  Future<void> hardDeleteDish(String id) async {
    await _menuRepository.dishes.hardDelete(id);
    await loadTrashBin();
  }

  Future<void> bulkHardDeleteDishes(List<String> ids) async {
    await _menuRepository.dishes.bulkHardDelete(ids);
    await loadTrashBin();
  }

  Future<void> restoreChef(String id) async {
    await _menuRepository.chefs.restore(id);
    await loadTrashBin();
  }

  Future<void> hardDeleteChef(String id) async {
    await _menuRepository.chefs.hardDelete(id);
    await loadTrashBin();
  }

  Future<void> restoreIngredient(String id) async {
    await _menuRepository.ingredients.restore(id);
    await loadTrashBin();
  }

  Future<void> hardDeleteIngredient(String id) async {
    await _menuRepository.ingredients.hardDelete(id);
    await loadTrashBin();
  }

  Future<void> restorePromo(String id) async {
    await _orderRepository.promoCodes.restore(id);
    await loadTrashBin();
  }

  Future<void> hardDeletePromo(String id) async {
    await _orderRepository.promoCodes.hardDelete(id);
    await loadTrashBin();
  }

  // --- Сводный отчёт (п. 20) ---
  Future<void> loadAnalytics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _analytics = await _orderRepository.buildAnalyticsSummary();
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка расчёта отчёта: $e';
      _isLoading = false;
      notifyListeners();
    }
  }
}
