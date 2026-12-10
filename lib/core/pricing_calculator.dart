class PriceCalculationResult {
  final int subtotal;
  final int loyaltyDiscountPercent;
  final int loyaltyDiscountAmount;
  final int promoDiscountAmount;
  final int totalDiscountAmount;
  final int finalTotal;
  final String? promoError;

  const PriceCalculationResult({
    required this.subtotal,
    required this.loyaltyDiscountPercent,
    required this.loyaltyDiscountAmount,
    required this.promoDiscountAmount,
    required this.totalDiscountAmount,
    required this.finalTotal,
    this.promoError,
  });
}

class TimeSlot {
  final DateTime start;
  final DateTime end;

  const TimeSlot({required this.start, required this.end});
}

class RestaurantDomainLogic {
  const RestaurantDomainLogic._();

  /// Расчёт стоимости заказа с учётом клубной карты и промокода
  static PriceCalculationResult calculateOrderPrice({
    required int subtotal,
    required int cardDiscountPercent,
    required bool isCardActive,
    String? promoDiscountType, // 'percent' | 'fixed'
    int? promoDiscountValue,
    int? promoMinOrderAmount,
    bool isPromoValid = false,
    String? customPromoError,
  }) {
    if (subtotal <= 0) {
      return const PriceCalculationResult(
        subtotal: 0,
        loyaltyDiscountPercent: 0,
        loyaltyDiscountAmount: 0,
        promoDiscountAmount: 0,
        totalDiscountAmount: 0,
        finalTotal: 0,
      );
    }

    final effectiveCardPercent = isCardActive ? cardDiscountPercent : 0;
    final loyaltyDiscount = (subtotal * effectiveCardPercent / 100).round();
    final afterLoyalty = (subtotal - loyaltyDiscount).clamp(0, subtotal);

    int promoDiscount = 0;
    String? promoError = customPromoError;

    if (promoDiscountType != null && promoDiscountValue != null) {
      if (!isPromoValid) {
        promoError ??= 'Промокод недействителен или просрочен';
      } else if (promoMinOrderAmount != null &&
          subtotal < promoMinOrderAmount) {
        promoError =
            'Минимальная сумма заказа для промокода: $promoMinOrderAmount ₽';
      } else if (promoDiscountType == 'percent') {
        promoDiscount = (afterLoyalty * promoDiscountValue / 100).round();
      } else if (promoDiscountType == 'fixed') {
        promoDiscount = promoDiscountValue;
      }
    }

    if (promoDiscount > afterLoyalty) {
      promoDiscount = afterLoyalty;
    }

    final totalDiscount = loyaltyDiscount + promoDiscount;
    final finalTotal = (subtotal - totalDiscount).clamp(0, subtotal);

    return PriceCalculationResult(
      subtotal: subtotal,
      loyaltyDiscountPercent: effectiveCardPercent,
      loyaltyDiscountAmount: loyaltyDiscount,
      promoDiscountAmount: promoDiscount,
      totalDiscountAmount: totalDiscount,
      finalTotal: finalTotal,
      promoError: promoError,
    );
  }

  /// Расчёт процента скидки при бронировании столика (карта лояльности + процентный промокод)
  static int calculateReservationDiscountPercent({
    required int cardDiscountPercent,
    required bool isCardActive,
    String? promoDiscountType,
    int? promoDiscountValue,
    bool isPromoValid = false,
  }) {
    int totalPercent = isCardActive ? cardDiscountPercent : 0;
    if (isPromoValid &&
        promoDiscountType == 'percent' &&
        promoDiscountValue != null) {
      totalPercent += promoDiscountValue;
    }
    return totalPercent.clamp(0, 50);
  }

  /// Проверка пересечения двух временных интервалов: [startA, endA) и [startB, endB)
  static bool hasIntervalOverlap(TimeSlot a, TimeSlot b) {
    return a.start.isBefore(b.end) && a.end.isAfter(b.start);
  }

  /// Проверка возможности забронировать столик на указанное время и число гостей
  static String? validateTableBooking({
    required DateTime startTime,
    required DateTime endTime,
    required int guestsCount,
    required int tableCapacity,
    required List<TimeSlot> existingActiveSlots,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    if (!endTime.isAfter(startTime)) {
      return 'Время окончания брони должно быть позже времени начала';
    }
    if (startTime.isBefore(currentTime)) {
      return 'Нельзя оформить бронь на прошедшее время';
    }
    final durationMinutes = endTime.difference(startTime).inMinutes;
    if (durationMinutes < 60 || durationMinutes > 360) {
      return 'Длительность брони должна составлять от 1 до 6 часов';
    }
    if (guestsCount < 1 || guestsCount > tableCapacity) {
      return 'Выбранный столик вмещает до $tableCapacity чел.';
    }

    final requested = TimeSlot(start: startTime, end: endTime);
    for (final slot in existingActiveSlots) {
      if (hasIntervalOverlap(requested, slot)) {
        return 'Столик уже забронирован на пересекающееся время';
      }
    }
    return null;
  }
}
