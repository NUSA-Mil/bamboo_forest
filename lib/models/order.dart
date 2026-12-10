enum OrderType {
  delivery('delivery', 'Доставка'),
  pickup('pickup', 'Самовывоз'),
  dineIn('dine_in', 'В зале');

  final String code;
  final String label;

  const OrderType(this.code, this.label);

  static OrderType fromCode(String? code) {
    for (final type in OrderType.values) {
      if (type.code == code) return type;
    }
    return OrderType.delivery;
  }
}

enum OrderStatus {
  newOrder('new', 'Новый'),
  cooking('cooking', 'Готовится'),
  delivering('delivering', 'В доставке'),
  served('served', 'Подан / Готов'),
  completed('completed', 'Завершён'),
  cancelled('cancelled', 'Отменён');

  final String code;
  final String label;

  const OrderStatus(this.code, this.label);

  static OrderStatus fromCode(String? code) {
    for (final status in OrderStatus.values) {
      if (status.code == code) return status;
    }
    return OrderStatus.newOrder;
  }
}

class OrderItem {
  final String id;
  final String orderId;
  final String dishId;
  final String? dishTitle;
  final int quantity;
  final int unitPrice;
  final String notes;

  const OrderItem({
    required this.id,
    required this.orderId,
    required this.dishId,
    this.dishTitle,
    required this.quantity,
    required this.unitPrice,
    this.notes = '',
  });

  int get lineTotal => quantity * unitPrice;

  OrderItem copyWith({
    String? id,
    String? orderId,
    String? dishId,
    String? dishTitle,
    int? quantity,
    int? unitPrice,
    String? notes,
  }) {
    return OrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      dishId: dishId ?? this.dishId,
      dishTitle: dishTitle ?? this.dishTitle,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'order': orderId,
    'dish': dishId,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'notes': notes,
  };

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    String? parsedDishTitle;
    if (expand is Map<String, dynamic>) {
      final dishObj = expand['dish'];
      if (dishObj is Map<String, dynamic>) {
        parsedDishTitle = dishObj['title'] as String?;
      }
    }

    return OrderItem(
      id: json['id'] as String? ?? '',
      orderId: json['order'] as String? ?? '',
      dishId: json['dish'] as String? ?? '',
      dishTitle: parsedDishTitle,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
    );
  }
}

class Order {
  final String id;
  final OrderType orderType;
  final String? clientId;
  final String? clientName;
  final String? waiterId;
  final String? waiterName;
  final String? tableId;
  final int? tableNumber;
  final String deliveryAddress;
  final String? promoCodeId;
  final String? promoCodeText;
  final OrderStatus status;
  final int subtotal;
  final int discountAmount;
  final int totalAmount;
  final DateTime? created;
  final DateTime? deletedAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.orderType,
    this.clientId,
    this.clientName,
    this.waiterId,
    this.waiterName,
    this.tableId,
    this.tableNumber,
    this.deliveryAddress = '',
    this.promoCodeId,
    this.promoCodeText,
    required this.status,
    required this.subtotal,
    required this.discountAmount,
    required this.totalAmount,
    this.created,
    this.deletedAt,
    this.items = const [],
  });

  bool get isDeleted => deletedAt != null;

  Order copyWith({
    String? id,
    OrderType? orderType,
    String? clientId,
    String? clientName,
    String? waiterId,
    String? waiterName,
    String? tableId,
    int? tableNumber,
    String? deliveryAddress,
    String? promoCodeId,
    String? promoCodeText,
    OrderStatus? status,
    int? subtotal,
    int? discountAmount,
    int? totalAmount,
    DateTime? created,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    List<OrderItem>? items,
  }) {
    return Order(
      id: id ?? this.id,
      orderType: orderType ?? this.orderType,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      waiterId: waiterId ?? this.waiterId,
      waiterName: waiterName ?? this.waiterName,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      promoCodeId: promoCodeId ?? this.promoCodeId,
      promoCodeText: promoCodeText ?? this.promoCodeText,
      status: status ?? this.status,
      subtotal: subtotal ?? this.subtotal,
      discountAmount: discountAmount ?? this.discountAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      created: created ?? this.created,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
    'orderType': orderType.code,
    'client': clientId,
    'waiter': waiterId,
    'table': tableId,
    'deliveryAddress': deliveryAddress,
    'promoCode': promoCodeId,
    'status': status.code,
    'subtotal': subtotal,
    'discountAmount': discountAmount,
    'totalAmount': totalAmount,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory Order.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    String? parsedClientName;
    String? parsedWaiterName;
    int? parsedTableNum;
    String? parsedPromoText;
    List<OrderItem> parsedItems = const [];

    if (expand is Map<String, dynamic>) {
      final cliObj = expand['client'];
      if (cliObj is Map<String, dynamic>) {
        parsedClientName = cliObj['name'] as String?;
      }
      final wtrObj = expand['waiter'];
      if (wtrObj is Map<String, dynamic>) {
        parsedWaiterName = wtrObj['name'] as String?;
      }
      final tblObj = expand['table'];
      if (tblObj is Map<String, dynamic>) {
        parsedTableNum = (tblObj['number'] as num?)?.toInt();
      }
      final prmObj = expand['promoCode'];
      if (prmObj is Map<String, dynamic>) {
        parsedPromoText = prmObj['code'] as String?;
      }
      // PocketBase back-relation: order_items_via_order
      final viaItems = expand['order_items_via_order'];
      if (viaItems is List) {
        final list = <OrderItem>[];
        for (final item in viaItems) {
          if (item is Map<String, dynamic>) {
            list.add(OrderItem.fromJson(item));
          }
        }
        parsedItems = list;
      }
    }

    String? nonEmpty(dynamic v) => (v is String && v.isNotEmpty) ? v : null;

    final rawDeleted = json['deletedAt'] as String?;

    return Order(
      id: json['id'] as String? ?? '',
      orderType: OrderType.fromCode(json['orderType'] as String?),
      clientId: nonEmpty(json['client']),
      clientName: parsedClientName,
      waiterId: nonEmpty(json['waiter']),
      waiterName: parsedWaiterName,
      tableId: nonEmpty(json['table']),
      tableNumber: parsedTableNum,
      deliveryAddress: json['deliveryAddress'] as String? ?? '',
      promoCodeId: nonEmpty(json['promoCode']),
      promoCodeText: parsedPromoText,
      status: OrderStatus.fromCode(json['status'] as String?),
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      created: DateTime.tryParse(json['created'] as String? ?? '')?.toLocal(),
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
      items: parsedItems,
    );
  }
}
