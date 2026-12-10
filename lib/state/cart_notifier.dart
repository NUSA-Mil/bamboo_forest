import 'package:flutter/foundation.dart';
import '../core/api_exceptions.dart';
import '../core/pricing_calculator.dart';
import '../models/club_member.dart';
import '../models/dish.dart';
import '../models/order.dart';
import '../models/promo_code.dart';
import '../repositories/order_repository.dart';

class CartLine {
  final Dish dish;
  int quantity;
  String notes;

  CartLine({required this.dish, this.quantity = 1, this.notes = ''});

  int get lineTotal => dish.price * quantity;
}

class CartNotifier extends ChangeNotifier {
  final OrderRepository _orderRepository;

  CartNotifier({required this._orderRepository});

  final List<CartLine> _lines = [];
  OrderType _orderType = OrderType.delivery;
  String _deliveryAddress = '';
  bool _saveAddressToProfile = true;

  PromoCode? _appliedPromo;
  String? _promoStatusMessage;
  bool _isCheckingPromo = false;
  bool _isSubmitting = false;

  List<Order> _myOrders = const [];
  bool _isLoadingOrders = false;
  String? _ordersError;

  List<CartLine> get lines => List.unmodifiable(_lines);
  int get totalItemsCount =>
      _lines.fold<int>(0, (sum, item) => sum + item.quantity);
  int get subtotal => _lines.fold<int>(0, (sum, item) => sum + item.lineTotal);
  bool get isEmpty => _lines.isEmpty;

  OrderType get orderType => _orderType;
  String get deliveryAddress => _deliveryAddress;
  bool get saveAddressToProfile => _saveAddressToProfile;

  PromoCode? get appliedPromo => _appliedPromo;
  String? get promoStatusMessage => _promoStatusMessage;
  bool get isCheckingPromo => _isCheckingPromo;
  bool get isSubmitting => _isSubmitting;

  List<Order> get myOrders => _myOrders;
  bool get isLoadingOrders => _isLoadingOrders;
  String? get ordersError => _ordersError;

  void initAddressIfEmpty(String savedAddress) {
    if (_deliveryAddress.isEmpty && savedAddress.isNotEmpty) {
      _deliveryAddress = savedAddress;
    }
  }

  void setOrderType(OrderType type) {
    _orderType = type;
    notifyListeners();
  }

  void setDeliveryAddress(String value) {
    _deliveryAddress = value;
  }

  void setSaveAddressToProfile(bool value) {
    _saveAddressToProfile = value;
    notifyListeners();
  }

  void addDish(Dish dish) {
    final index = _lines.indexWhere((l) => l.dish.id == dish.id);
    if (index >= 0) {
      _lines[index].quantity += 1;
    } else {
      _lines.add(CartLine(dish: dish, quantity: 1));
    }
    notifyListeners();
  }

  void updateQuantity(String dishId, int newQuantity) {
    final index = _lines.indexWhere((l) => l.dish.id == dishId);
    if (index < 0) return;

    if (newQuantity <= 0) {
      _lines.removeAt(index);
    } else {
      _lines[index].quantity = newQuantity;
    }
    notifyListeners();
  }

  void updateNotes(String dishId, String notes) {
    final index = _lines.indexWhere((l) => l.dish.id == dishId);
    if (index < 0) return;
    _lines[index].notes = notes;
  }

  void clearCart() {
    _lines.clear();
    _appliedPromo = null;
    _promoStatusMessage = null;
    notifyListeners();
  }

  Future<void> applyPromoCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      _appliedPromo = null;
      _promoStatusMessage = null;
      notifyListeners();
      return;
    }

    _isCheckingPromo = true;
    _promoStatusMessage = null;
    notifyListeners();

    try {
      final found = await _orderRepository.findPromoByCode(trimmed);
      if (found == null) {
        _appliedPromo = null;
        _promoStatusMessage = 'Промокод не найден';
      } else if (!found.isUsable) {
        _appliedPromo = null;
        _promoStatusMessage = 'Промокод неактивен или срок его действия истёк';
      } else {
        _appliedPromo = found;
        _promoStatusMessage =
            'Применён промокод ${found.code} (${found.formattedBenefit})';
      }
    } on ApiException catch (e) {
      _appliedPromo = null;
      _promoStatusMessage = e.message;
    } finally {
      _isCheckingPromo = false;
      notifyListeners();
    }
  }

  void removePromoCode() {
    _appliedPromo = null;
    _promoStatusMessage = null;
    notifyListeners();
  }

  PriceCalculationResult calculatePrice(ClubMember? clubProfile) {
    final card = clubProfile?.card;
    return RestaurantDomainLogic.calculateOrderPrice(
      subtotal: subtotal,
      cardDiscountPercent: card?.effectiveDiscountPercent ?? 0,
      isCardActive: card?.isUsable ?? false,
      promoDiscountType: _appliedPromo?.discountType.code,
      promoDiscountValue: _appliedPromo?.discountValue,
      promoMinOrderAmount: _appliedPromo?.minOrderAmount,
      isPromoValid: _appliedPromo?.isUsable ?? false,
    );
  }

  Future<Order> submitOrder({
    required String clientId,
    required ClubMember? clubProfile,
    Future<void> Function(String address)? onSaveAddress,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final calc = calculatePrice(clubProfile);
      final isValidPromoForSum =
          _appliedPromo != null && calc.promoDiscountAmount > 0;

      final orderLines = _lines
          .map(
            (l) => NewOrderLine(
              dishId: l.dish.id,
              quantity: l.quantity,
              unitPrice: l.dish.price,
              notes: l.notes,
            ),
          )
          .toList();

      final created = await _orderRepository.createFullOrder(
        orderType: _orderType,
        clientId: clientId,
        deliveryAddress: _orderType == OrderType.delivery
            ? _deliveryAddress
            : '',
        promoCodeId: isValidPromoForSum ? _appliedPromo!.id : null,
        subtotal: calc.subtotal,
        discountAmount: calc.totalDiscountAmount,
        totalAmount: calc.finalTotal,
        lines: orderLines,
      );

      if (_orderType == OrderType.delivery &&
          _saveAddressToProfile &&
          _deliveryAddress.trim().isNotEmpty &&
          onSaveAddress != null) {
        await onSaveAddress(_deliveryAddress.trim());
      }

      clearCart();
      await loadMyOrders(clientId);
      return created;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadMyOrders(String clientId) async {
    _isLoadingOrders = true;
    _ordersError = null;
    notifyListeners();

    try {
      _myOrders = await _orderRepository.orders.getAll(
        filter: 'client = "$clientId"',
        sort: '-created',
      );
      _isLoadingOrders = false;
      notifyListeners();
    } on ApiException catch (e) {
      _ordersError = e.message;
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  Future<void> cancelMyOrder(String orderId, String clientId) async {
    await _orderRepository.orders.update(orderId, {
      'status': OrderStatus.cancelled.code,
    });
    await loadMyOrders(clientId);
  }
}
