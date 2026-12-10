import 'package:dio/dio.dart';
import '../core/api_exceptions.dart';
import '../core/pricing_calculator.dart';
import '../models/reservation.dart';
import '../models/restaurant_table.dart';
import 'pb_repository.dart';

class ReservationRepository {
  final PbRepository<RestaurantTable> tables;
  final PbRepository<Reservation> reservations;

  ReservationRepository({required Dio dio})
    : tables = PbRepository<RestaurantTable>(
        dio: dio,
        collection: 'tables',
        fromJson: RestaurantTable.fromJson,
      ),
      reservations = PbRepository<Reservation>(
        dio: dio,
        collection: 'reservations',
        fromJson: Reservation.fromJson,
        defaultExpand: 'table,client,promoCode',
      );

  /// Получить все активные брони конкретного столика (для проверки пересечения времени)
  Future<List<Reservation>> getActiveForTable(String tableId) async {
    return reservations.getAll(
      filter:
          'table = "$tableId" && (status = "pending" || status = "confirmed")',
      sort: 'startTime',
    );
  }

  /// Создание брони с серверной проверкой пересечения интервалов
  Future<Reservation> createWithOverlapCheck({
    required RestaurantTable table,
    required String clientId,
    String? promoCodeId,
    required DateTime startTime,
    required DateTime endTime,
    required int guestsCount,
    required int appliedDiscountPercent,
    String comment = '',
  }) async {
    final existing = await getActiveForTable(table.id);
    final slots = existing
        .map((r) => TimeSlot(start: r.startTime, end: r.endTime))
        .toList();

    final validationError = RestaurantDomainLogic.validateTableBooking(
      startTime: startTime,
      endTime: endTime,
      guestsCount: guestsCount,
      tableCapacity: table.capacity,
      existingActiveSlots: slots,
    );

    if (validationError != null) {
      throw ConflictException(validationError);
    }

    return reservations.create({
      'table': table.id,
      'client': clientId,
      'promoCode': promoCodeId,
      'startTime': startTime.toUtc().toIso8601String(),
      'endTime': endTime.toUtc().toIso8601String(),
      'guestsCount': guestsCount,
      'appliedDiscountPercent': appliedDiscountPercent,
      'status': 'confirmed',
      'comment': comment.trim(),
    });
  }
}
