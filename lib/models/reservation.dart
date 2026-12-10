enum ReservationStatus {
  pending('pending', 'Ожидает подтверждения'),
  confirmed('confirmed', 'Подтверждена'),
  cancelled('cancelled', 'Отменена'),
  completed('completed', 'Завершена');

  final String code;
  final String label;

  const ReservationStatus(this.code, this.label);

  static ReservationStatus fromCode(String? code) {
    for (final status in ReservationStatus.values) {
      if (status.code == code) return status;
    }
    return ReservationStatus.pending;
  }
}

class Reservation {
  final String id;
  final String tableId;
  final int? tableNumber;
  final String? tableZone;
  final String clientId;
  final String? clientName;
  final String? promoCodeId;
  final String? promoCodeText;
  final DateTime startTime;
  final DateTime endTime;
  final int guestsCount;
  final int appliedDiscountPercent;
  final ReservationStatus status;
  final String comment;
  final DateTime? deletedAt;

  const Reservation({
    required this.id,
    required this.tableId,
    this.tableNumber,
    this.tableZone,
    required this.clientId,
    this.clientName,
    this.promoCodeId,
    this.promoCodeText,
    required this.startTime,
    required this.endTime,
    required this.guestsCount,
    this.appliedDiscountPercent = 0,
    required this.status,
    this.comment = '',
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;
  bool get isActiveSlot =>
      !isDeleted &&
      (status == ReservationStatus.pending ||
          status == ReservationStatus.confirmed);

  Reservation copyWith({
    String? id,
    String? tableId,
    int? tableNumber,
    String? tableZone,
    String? clientId,
    String? clientName,
    String? promoCodeId,
    String? promoCodeText,
    bool clearPromoCode = false,
    DateTime? startTime,
    DateTime? endTime,
    int? guestsCount,
    int? appliedDiscountPercent,
    ReservationStatus? status,
    String? comment,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Reservation(
      id: id ?? this.id,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      tableZone: tableZone ?? this.tableZone,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      promoCodeId: clearPromoCode ? null : (promoCodeId ?? this.promoCodeId),
      promoCodeText: clearPromoCode
          ? null
          : (promoCodeText ?? this.promoCodeText),
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      guestsCount: guestsCount ?? this.guestsCount,
      appliedDiscountPercent:
          appliedDiscountPercent ?? this.appliedDiscountPercent,
      status: status ?? this.status,
      comment: comment ?? this.comment,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'table': tableId,
    'client': clientId,
    'promoCode': promoCodeId,
    'startTime': startTime.toUtc().toIso8601String(),
    'endTime': endTime.toUtc().toIso8601String(),
    'guestsCount': guestsCount,
    'appliedDiscountPercent': appliedDiscountPercent,
    'status': status.code,
    'comment': comment,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    int? parsedTableNum;
    String? parsedTableZone;
    String? parsedClientName;
    String? parsedPromoText;

    if (expand is Map<String, dynamic>) {
      final tblObj = expand['table'];
      if (tblObj is Map<String, dynamic>) {
        parsedTableNum = (tblObj['number'] as num?)?.toInt();
        parsedTableZone = tblObj['zone'] as String?;
      }
      final cliObj = expand['client'];
      if (cliObj is Map<String, dynamic>) {
        parsedClientName = cliObj['name'] as String?;
      }
      final prmObj = expand['promoCode'];
      if (prmObj is Map<String, dynamic>) {
        parsedPromoText = prmObj['code'] as String?;
      }
    }

    final rawPromo = json['promoCode'] as String?;
    final rawDeleted = json['deletedAt'] as String?;

    return Reservation(
      id: json['id'] as String? ?? '',
      tableId: json['table'] as String? ?? '',
      tableNumber: parsedTableNum,
      tableZone: parsedTableZone,
      clientId: json['client'] as String? ?? '',
      clientName: parsedClientName,
      promoCodeId: (rawPromo == null || rawPromo.isEmpty) ? null : rawPromo,
      promoCodeText: parsedPromoText,
      startTime:
          (DateTime.tryParse(json['startTime'] as String? ?? '') ??
                  DateTime.now())
              .toLocal(),
      endTime:
          (DateTime.tryParse(json['endTime'] as String? ?? '') ??
                  DateTime.now().add(const Duration(hours: 2)))
              .toLocal(),
      guestsCount: (json['guestsCount'] as num?)?.toInt() ?? 2,
      appliedDiscountPercent:
          (json['appliedDiscountPercent'] as num?)?.toInt() ?? 0,
      status: ReservationStatus.fromCode(json['status'] as String?),
      comment: json['comment'] as String? ?? '',
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }
}
