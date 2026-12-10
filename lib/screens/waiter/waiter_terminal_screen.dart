import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../models/dish.dart';
import '../../models/order.dart';
import '../../state/auth_notifier.dart';
import '../../state/waiter_orders_notifier.dart';
import '../../widgets/async_state_view.dart';

class WaiterTerminalScreen extends StatefulWidget {
  const WaiterTerminalScreen({super.key});

  @override
  State<WaiterTerminalScreen> createState() => _WaiterTerminalScreenState();
}

class _WaiterTerminalScreenState extends State<WaiterTerminalScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<WaiterOrdersNotifier>().loadDashboard();
        }
      });
    }
  }

  Future<void> _openNewHallOrderDialog(WaiterOrdersNotifier notifier) async {
    final waiterId = context.read<AuthNotifier>().user?.id ?? '';
    if (notifier.tables.isEmpty || notifier.availableDishes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала добавьте столики и блюда в систему'),
        ),
      );
      return;
    }

    String selectedTableId = notifier.tables.first.id;
    Dish selectedDish = notifier.availableDishes.first;
    int quantity = 1;
    final notesController = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Новый заказ в зале'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedTableId,
                  decoration: const InputDecoration(
                    labelText: 'Столик зала',
                    border: OutlineInputBorder(),
                  ),
                  items: notifier.tables
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(t.displayTitle),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedTableId = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Dish>(
                  initialValue: selectedDish,
                  decoration: const InputDecoration(
                    labelText: 'Первое блюдо заказа',
                    border: OutlineInputBorder(),
                  ),
                  items: notifier.availableDishes
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text('${d.title} (${d.price} ₽)'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedDish = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Количество порций:'),
                    const Spacer(),
                    IconButton(
                      onPressed: quantity > 1
                          ? () => setDialogState(() => quantity--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$quantity'),
                    IconButton(
                      onPressed: () => setDialogState(() => quantity++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий кухне (необязательно)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Открыть заказ'),
            ),
          ],
        ),
      ),
    );

    if (created == true && mounted) {
      try {
        await notifier.createHallOrder(
          waiterId: waiterId,
          tableId: selectedTableId,
          initialDish: selectedDish,
          quantity: quantity,
          notes: notesController.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Заказ в зале создан')));
        }
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
    notesController.dispose();
  }

  Future<void> _openAppendDishDialog(
    Order order,
    WaiterOrdersNotifier notifier,
  ) async {
    if (notifier.availableDishes.isEmpty) return;

    Dish selectedDish = notifier.availableDishes.first;
    int quantity = 1;
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            'Дозаказ к столу ${order.tableNumber != null ? '№${order.tableNumber}' : ''}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Dish>(
                initialValue: selectedDish,
                decoration: const InputDecoration(
                  labelText: 'Выберите блюдо',
                  border: OutlineInputBorder(),
                ),
                items: notifier.availableDishes
                    .map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text('${d.title} (${d.price} ₽)'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedDish = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Порций:'),
                  const Spacer(),
                  IconButton(
                    onPressed: quantity > 1
                        ? () => setDialogState(() => quantity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$quantity'),
                  IconButton(
                    onPressed: () => setDialogState(() => quantity++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Примечание кухне',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Добавить'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      await notifier.appendDishToOrder(
        order: order,
        dish: selectedDish,
        quantity: quantity,
        notes: notesController.text,
      );
    }
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<WaiterOrdersNotifier>();
    final theme = Theme.of(context);

    // Активные заказы по столикам
    final busyTableIds = notifier.allOrders
        .where(
          (o) =>
              o.orderType == OrderType.dineIn &&
              o.tableId != null &&
              o.status != OrderStatus.completed &&
              o.status != OrderStatus.cancelled,
        )
        .map((o) => o.tableId!)
        .toSet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Терминал официанта и заказы'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: notifier.loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openNewHallOrderDialog(notifier),
              icon: const Icon(Icons.add),
              label: const Text('Заказ в зале'),
            ),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: notifier.isLoading,
        errorMessage: notifier.errorMessage,
        isEmpty: false,
        onRetry: notifier.loadDashboard,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Карта столиков зала
            Text(
              'Состояние столиков зала',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: notifier.tables.map((table) {
                final isBusy = busyTableIds.contains(table.id);
                return Container(
                  width: 165,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isBusy
                        ? theme.colorScheme.tertiaryContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isBusy
                          ? theme.colorScheme.tertiary
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Стол №${table.number}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${table.zone.label} • ${table.capacity} мест',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isBusy ? '● Открыт заказ' : '○ Свободен',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isBusy
                              ? theme.colorScheme.onTertiaryContainer
                              : Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const Divider(height: 28),

            // Фильтры заказов
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Лента заказов (${notifier.orders.length}):',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<OrderType?>(
                    initialValue: notifier.typeFilter,
                    decoration: const InputDecoration(
                      labelText: 'Тип заказа',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<OrderType?>(
                        value: null,
                        child: Text('Все типы'),
                      ),
                      ...OrderType.values.map(
                        (t) => DropdownMenuItem<OrderType?>(
                          value: t,
                          child: Text(t.label),
                        ),
                      ),
                    ],
                    onChanged: notifier.setTypeFilter,
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<OrderStatus?>(
                    initialValue: notifier.statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Статус',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<OrderStatus?>(
                        value: null,
                        child: Text('Все статусы'),
                      ),
                      ...OrderStatus.values.map(
                        (s) => DropdownMenuItem<OrderStatus?>(
                          value: s,
                          child: Text(s.label),
                        ),
                      ),
                    ],
                    onChanged: notifier.setStatusFilter,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (notifier.orders.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Заказов по выбранным фильтрам нет.'),
                ),
              )
            else
              ...notifier.orders.map((order) {
                final isClosed =
                    order.status == OrderStatus.completed ||
                    order.status == OrderStatus.cancelled;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${order.orderType.label}'
                                '${order.tableNumber != null ? ' • Стол №${order.tableNumber}' : ''}'
                                '${order.clientName != null ? ' • ${order.clientName}' : ''}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(order.status.label),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        if (order.deliveryAddress.isNotEmpty)
                          Text(
                            'Адрес: ${order.deliveryAddress}',
                            style: theme.textTheme.bodySmall,
                          ),
                        if (order.items.isNotEmpty) ...[
                          const Divider(height: 16),
                          ...order.items.map(
                            (it) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${it.dishTitle ?? 'Блюдо'} × ${it.quantity}'
                                      '${it.notes.isNotEmpty ? ' (${it.notes})' : ''}',
                                    ),
                                  ),
                                  Text('${it.lineTotal} ₽'),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const Divider(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Сумма: ${order.totalAmount} ₽',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            if (!isClosed) ...[
                              if (order.orderType == OrderType.dineIn)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _openAppendDishDialog(order, notifier),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('Дозаказать'),
                                ),
                              if (order.status == OrderStatus.newOrder)
                                FilledButton.tonal(
                                  onPressed: () => notifier.changeOrderStatus(
                                    order.id,
                                    OrderStatus.cooking,
                                  ),
                                  child: const Text('На кухню'),
                                ),
                              if (order.status == OrderStatus.cooking)
                                FilledButton.tonal(
                                  onPressed: () => notifier.changeOrderStatus(
                                    order.id,
                                    order.orderType == OrderType.delivery
                                        ? OrderStatus.delivering
                                        : OrderStatus.served,
                                  ),
                                  child: Text(
                                    order.orderType == OrderType.delivery
                                        ? 'Передать курьеру'
                                        : 'Подать гостю',
                                  ),
                                ),
                              if (order.status == OrderStatus.served ||
                                  order.status == OrderStatus.delivering)
                                FilledButton(
                                  onPressed: () => notifier.changeOrderStatus(
                                    order.id,
                                    OrderStatus.completed,
                                  ),
                                  child: const Text('Закрыть и оплатить'),
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
