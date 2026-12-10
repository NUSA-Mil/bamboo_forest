import 'package:flutter/foundation.dart';
import '../core/api_exceptions.dart';
import '../core/pricing_calculator.dart';
import '../models/club_member.dart';
import '../models/promo_code.dart';
import '../models/reservation.dart';
import '../models/restaurant_table.dart';
import '../repositories/order_repository.dart';
import '../repositories/reservation_repository.dart';

class ReservationNotifier extends ChangeNotifier {
  final ReservationRepository _reservationRepository;
  final OrderRepository _orderRepository;

  ReservationNotifier({
    required this._reservationRepository,
    required this._orderRepository,
  });

  List<RestaurantTable> _tables = const [];
  List<Reservation> _reservations = const [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  PromoCode? _appliedPromo;
  String? _promoMessage;

  List<RestaurantTable> get tables => _tables;
  List<Reservation> get reservations => _reservations;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  PromoCode? get appliedPromo => _appliedPromo;
  String? get promoMessage => _promoMessage;

  Future<void> loadTablesAndReservations({String? onlyClientId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _reservationRepository.tables.getAll(sort: 'number'),
        _reservationRepository.reservations.getAll(
          filter: onlyClientId != null && onlyClientId.isNotEmpty
              ? 'client = "$onlyClientId"'
              : null,
          sort: '-startTime',
        ),
      ]);

      _tables = results[0] as List<RestaurantTable>;
      _reservations = results[1] as List<Reservation>;
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Ошибка загрузки бронирований: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> applyPromoCode(String rawCode) async {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      _appliedPromo = null;
      _promoMessage = null;
      notifyListeners();
      return;
    }

    try {
      final found = await _orderRepository.findPromoByCode(trimmed);
      if (found == null) {
        _appliedPromo = null;
        _promoMessage = 'Промокод не найден';
      } else if (!found.isUsable) {
        _appliedPromo = null;
        _promoMessage = 'Промокод недействителен или просрочен';
      } else if (found.discountType != PromoDiscountType.percent) {
        _appliedPromo = null;
        _promoMessage = 'Для бронирования подходят только процентные промокоды';
      } else {
        _appliedPromo = found;
        _promoMessage =
            'Применён промокод ${found.code} (-${found.discountValue}%)';
      }
    } on ApiException catch (e) {
      _appliedPromo = null;
      _promoMessage = e.message;
    }
    notifyListeners();
  }

  void clearPromo() {
    _appliedPromo = null;
    _promoMessage = null;
    notifyListeners();
  }

  int previewDiscountPercent(ClubMember? clubProfile) {
    final card = clubProfile?.card;
    return RestaurantDomainLogic.calculateReservationDiscountPercent(
      cardDiscountPercent: card?.effectiveDiscountPercent ?? 0,
      isCardActive: card?.isUsable ?? false,
      promoDiscountType: _appliedPromo?.discountType.code,
      promoDiscountValue: _appliedPromo?.discountValue,
      isPromoValid: _appliedPromo?.isUsable ?? false,
    );
  }

  Future<void> createReservation({
    required RestaurantTable table,
    required String clientId,
    required ClubMember? clubProfile,
    required DateTime startTime,
    required int durationHours,
    required int guestsCount,
    String comment = '',
    bool reloadOnlyForClient = true,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final endTime = startTime.add(Duration(hours: durationHours));
      final discountPercent = previewDiscountPercent(clubProfile);

      await _reservationRepository.createWithOverlapCheck(
        table: table,
        clientId: clientId,
        promoCodeId: _appliedPromo?.id,
        startTime: startTime,
        endTime: endTime,
        guestsCount: guestsCount,
        appliedDiscountPercent: discountPercent,
        comment: comment,
      );

      clearPromo();
      await loadTablesAndReservations(
        onlyClientId: reloadOnlyForClient ? clientId : null,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> updateReservationStatus({
    required String reservationId,
    required ReservationStatus status,
    String? reloadOnlyClientId,
  }) async {
    await _reservationRepository.reservations.update(reservationId, {
      'status': status.code,
    });
    await loadTablesAndReservations(onlyClientId: reloadOnlyClientId);
  }
}
