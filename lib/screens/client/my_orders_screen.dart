import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/order.dart';
import '../../state/auth_notifier.dart';
import '../../state/cart_notifier.dart';
import '../../widgets/async_state_view.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final user = context.read<AuthNotifier>().user;
      if (user != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.read<CartNotifier>().loadMyOrders(user.id);
          }
        });
      }
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} в $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final cart = context.watch<CartNotifier>();
    final user = auth.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заказы'),
        actions: [
          IconButton(
            tooltip: 'Обновить список',
            onPressed: user == null ? null : () => cart.loadMyOrders(user.id),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: cart.isLoadingOrders,
        errorMessage: cart.ordersError,
        isEmpty: cart.myOrders.isEmpty,
        emptyTitle: 'У вас пока нет заказов',
        emptySubtitle:
            'Оформите первый заказ с доставкой или самовывозом в меню ресторана.',
        emptyIcon: Icons.receipt_long_outlined,
        onRetry: user == null ? null : () => cart.loadMyOrders(user.id),
        onEmptyAction: () => context.go('/menu'),
        emptyActionLabel: 'Открыть меню',
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cart.myOrders.length,
          itemBuilder: (context, index) {
            final order = cart.myOrders[index];
            final canCancel = order.status == OrderStatus.newOrder;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Заказ #${order.id.substring(0, 6).toUpperCase()} • ${order.orderType.label}',
                                style: theme.textTheme.titleMedium?.copyWith(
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
                        if (order.created != null)
                          Text(
                            'Оформлен: ${_formatDate(order.created)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if (order.orderType == OrderType.delivery &&
                            order.deliveryAddress.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Адрес доставки: ${order.deliveryAddress}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if (order.items.isNotEmpty) ...[
                          const Divider(height: 18),
                          ...order.items.map(
                            (it) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${it.dishTitle ?? 'Блюдо'} × ${it.quantity}',
                                    ),
                                  ),
                                  Text('${it.lineTotal} ₽'),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const Divider(height: 18),
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (order.discountAmount > 0)
                                  Text(
                                    'Скидка: -${order.discountAmount} ₽',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                Text(
                                  'Итого: ${order.totalAmount} ₽',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            if (canCancel && user != null)
                              OutlinedButton(
                                onPressed: () =>
                                    cart.cancelMyOrder(order.id, user.id),
                                child: const Text('Отменить заказ'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
