import 'package:flutter/foundation.dart';
import '../core/api_exceptions.dart';
import '../models/dish.dart';
import '../models/order.dart';
import '../models/restaurant_table.dart';
import '../repositories/menu_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/reservation_repository.dart';

class WaiterOrdersNotifier extends ChangeNotifier {
  final OrderRepository _orderRepository;
  final ReservationRepository _reservationRepository;
  final MenuRepository _menuRepository;

  WaiterOrdersNotifier({
    required this._orderRepository,
    required this._reservationRepository,
    required this._menuRepository,
  });

  List<Order> _orders = const [];
  List<RestaurantTable> _tables = const [];
  List<Dish> _availableDishes = const [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  OrderStatus? _statusFilter;
  OrderType? _typeFilter;

  List<Order> get orders {
    return _orders.where((o) {
      if (_statusFilter != null && o.status != _statusFilter) return false;
      if (_typeFilter != null && o.orderType != _typeFilter) return false;
      return true;
    }).toList();
  }

  List<Order> get allOrders => _orders;
  List<RestaurantTable> get tables => _tables;
  List<Dish> get availableDishes => _availableDishes;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  OrderStatus? get statusFilter => _statusFilter;
  OrderType? get typeFilter => _typeFilter;

  void setStatusFilter(OrderStatus? status) {
    _statusFilter = status;
    notifyListeners();
  }

  void setTypeFilter(OrderType? type) {
    _typeFilter = type;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _orderRepository.orders.getAll(sort: '-created'),
        _reservationRepository.tables.getAll(sort: 'number'),
        _menuRepository.dishes.getAll(sort: 'title'),
      ]);

      _orders = results[0] as List<Order>;
      _tables = results[1] as List<RestaurantTable>;
      _availableDishes = results[2] as List<Dish>;
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка загрузки терминала: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Открыть новый заказ в зале для конкретного столика
  Future<void> createHallOrder({
    required String waiterId,
    required String tableId,
    required Dish initialDish,
    required int quantity,
    String notes = '',
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final subtotal = initialDish.price * quantity;
      await _orderRepository.createFullOrder(
        orderType: OrderType.dineIn,
        waiterId: waiterId,
        tableId: tableId,
        subtotal: subtotal,
        discountAmount: 0,
        totalAmount: subtotal,
        lines: [
          NewOrderLine(
            dishId: initialDish.id,
            quantity: quantity,
            unitPrice: initialDish.price,
            notes: notes,
          ),
        ],
      );
      await loadDashboard();
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Добавить блюдо в уже открытый заказ
  Future<void> appendDishToOrder({
    required Order order,
    required Dish dish,
    required int quantity,
    String notes = '',
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      await _orderRepository.addItemToOrder(
        order: order,
        dishId: dish.id,
        quantity: quantity,
        unitPrice: dish.price,
        notes: notes,
      );
      await loadDashboard();
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Смена статуса заказа (Новый -> Готовится -> Подан -> Завершён / Отменён)
  Future<void> changeOrderStatus(String orderId, OrderStatus nextStatus) async {
    await _orderRepository.orders.update(orderId, {'status': nextStatus.code});
    await loadDashboard();
  }
}
