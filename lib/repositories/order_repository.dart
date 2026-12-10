import 'package:dio/dio.dart';
import '../models/order.dart';
import '../models/promo_code.dart';
import 'pb_repository.dart';

class NewOrderLine {
  final String dishId;
  final int quantity;
  final int unitPrice;
  final String notes;

  const NewOrderLine({
    required this.dishId,
    required this.quantity,
    required this.unitPrice,
    this.notes = '',
  });
}

class RestaurantAnalyticsSummary {
  final int totalOrdersCount;
  final int completedOrdersCount;
  final int cancelledOrdersCount;
  final int totalRevenue;
  final int totalDiscountsGiven;
  final double averageCheck;
  final Map<OrderType, int> revenueByOrderType;
  final Map<String, int> topDishesByQuantity;

  const RestaurantAnalyticsSummary({
    required this.totalOrdersCount,
    required this.completedOrdersCount,
    required this.cancelledOrdersCount,
    required this.totalRevenue,
    required this.totalDiscountsGiven,
    required this.averageCheck,
    required this.revenueByOrderType,
    required this.topDishesByQuantity,
  });
}

class OrderRepository {
  final PbRepository<Order> orders;
  final PbRepository<OrderItem> orderItems;
  final PbRepository<PromoCode> promoCodes;

  OrderRepository({required Dio dio})
    : orders = PbRepository<Order>(
        dio: dio,
        collection: 'orders',
        fromJson: Order.fromJson,
        defaultExpand:
            'client,waiter,table,promoCode,order_items_via_order.dish',
      ),
      orderItems = PbRepository<OrderItem>(
        dio: dio,
        collection: 'order_items',
        fromJson: OrderItem.fromJson,
        defaultExpand: 'dish',
      ),
      promoCodes = PbRepository<PromoCode>(
        dio: dio,
        collection: 'promo_codes',
        fromJson: PromoCode.fromJson,
      );

  /// Поиск действующего промокода по коду (например, BAMBOO10)
  Future<PromoCode?> findPromoByCode(String rawCode) async {
    final cleaned = rawCode.trim().toUpperCase().replaceAll('"', '');
    if (cleaned.isEmpty) return null;

    final list = await promoCodes.getAll(filter: 'code = "$cleaned"');
    if (list.isEmpty) return null;
    return list.first;
  }

  /// Создание заказа вместе со всеми его позициями (order_items)
  Future<Order> createFullOrder({
    required OrderType orderType,
    String? clientId,
    String? waiterId,
    String? tableId,
    String deliveryAddress = '',
    String? promoCodeId,
    required int subtotal,
    required int discountAmount,
    required int totalAmount,
    required List<NewOrderLine> lines,
  }) async {
    final createdOrder = await orders.create({
      'orderType': orderType.code,
      'client': clientId,
      'waiter': waiterId,
      'table': tableId,
      'deliveryAddress': deliveryAddress.trim(),
      'promoCode': promoCodeId,
      'status': OrderStatus.newOrder.code,
      'subtotal': subtotal,
      'discountAmount': discountAmount,
      'totalAmount': totalAmount,
    });

    for (final line in lines) {
      await orderItems.create({
        'order': createdOrder.id,
        'dish': line.dishId,
        'quantity': line.quantity,
        'unitPrice': line.unitPrice,
        'notes': line.notes.trim(),
      });
    }

    return orders.getById(createdOrder.id);
  }

  /// Добавление новой позиции к уже открытому заказу в зале (для терминала официанта)
  Future<Order> addItemToOrder({
    required Order order,
    required String dishId,
    required int quantity,
    required int unitPrice,
    String notes = '',
  }) async {
    await orderItems.create({
      'order': order.id,
      'dish': dishId,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'notes': notes.trim(),
    });

    final addedSum = quantity * unitPrice;
    final newSubtotal = order.subtotal + addedSum;
    final newTotal = (newSubtotal - order.discountAmount).clamp(0, newSubtotal);

    return orders.update(order.id, {
      'subtotal': newSubtotal,
      'totalAmount': newTotal,
    });
  }

  /// Сводная аналитика по всем заказам для отчёта администратора (пункт 20 ТЗ)
  Future<RestaurantAnalyticsSummary> buildAnalyticsSummary() async {
    final allOrders = await orders.getAll(sort: '-created');

    int completedCount = 0;
    int cancelledCount = 0;
    int revenue = 0;
    int discounts = 0;
    final byType = <OrderType, int>{
      OrderType.delivery: 0,
      OrderType.pickup: 0,
      OrderType.dineIn: 0,
    };
    final dishCounts = <String, int>{};

    for (final ord in allOrders) {
      if (ord.status == OrderStatus.cancelled) {
        cancelledCount++;
        continue;
      }
      if (ord.status == OrderStatus.completed ||
          ord.status == OrderStatus.served) {
        completedCount++;
      }
      revenue += ord.totalAmount;
      discounts += ord.discountAmount;
      byType[ord.orderType] = (byType[ord.orderType] ?? 0) + ord.totalAmount;

      for (final item in ord.items) {
        final name = item.dishTitle ?? 'Блюдо #${item.dishId}';
        dishCounts[name] = (dishCounts[name] ?? 0) + item.quantity;
      }
    }

    final activeOrdersCount = allOrders.length - cancelledCount;
    final avgCheck = activeOrdersCount > 0 ? revenue / activeOrdersCount : 0.0;

    return RestaurantAnalyticsSummary(
      totalOrdersCount: allOrders.length,
      completedOrdersCount: completedCount,
      cancelledOrdersCount: cancelledCount,
      totalRevenue: revenue,
      totalDiscountsGiven: discounts,
      averageCheck: avgCheck,
      revenueByOrderType: byType,
      topDishesByQuantity: dishCounts,
    );
  }
}
