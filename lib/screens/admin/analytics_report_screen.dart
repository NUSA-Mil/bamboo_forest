import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/order.dart';
import '../../state/admin_notifier.dart';
import '../../widgets/async_state_view.dart';

class AnalyticsReportScreen extends StatefulWidget {
  const AnalyticsReportScreen({super.key});

  @override
  State<AnalyticsReportScreen> createState() => _AnalyticsReportScreenState();
}

class _AnalyticsReportScreenState extends State<AnalyticsReportScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<AdminNotifier>().loadAnalytics();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<AdminNotifier>();
    final report = notifier.analytics;
    final theme = Theme.of(context);

    final sortedDishes = report?.topDishesByQuantity.entries.toList() ?? [];
    sortedDishes.sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Сводный отчёт и аналитика ресторана'),
        actions: [
          IconButton(
            tooltip: 'Пересчитать отчёт',
            onPressed: notifier.loadAnalytics,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: notifier.isLoading,
        errorMessage: notifier.errorMessage,
        isEmpty: report == null,
        emptyTitle: 'Нет данных для отчёта',
        onRetry: notifier.loadAnalytics,
        child: report == null
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Ключевые метрики
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _KpiCard(
                              title: 'Общая выручка',
                              value: '${report.totalRevenue} ₽',
                              icon: Icons.payments_outlined,
                            ),
                            _KpiCard(
                              title: 'Средний чек',
                              value:
                                  '${report.averageCheck.toStringAsFixed(0)} ₽',
                              icon: Icons.receipt_outlined,
                            ),
                            _KpiCard(
                              title: 'Всего заказов',
                              value:
                                  '${report.totalOrdersCount} (выполн. ${report.completedOrdersCount})',
                              icon: Icons.shopping_cart_checkout,
                            ),
                            _KpiCard(
                              title: 'Скидки по картам и акциям',
                              value: '${report.totalDiscountsGiven} ₽',
                              icon: Icons.discount_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Выручка по каналам продаж
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Выручка по каналам обслуживания',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Divider(height: 20),
                                ...OrderType.values.map((type) {
                                  final sum =
                                      report.revenueByOrderType[type] ?? 0;
                                  final share = report.totalRevenue > 0
                                      ? sum / report.totalRevenue
                                      : 0.0;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(type.label),
                                            Text(
                                              '$sum ₽ (${(share * 100).toStringAsFixed(1)}%)',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        LinearProgressIndicator(value: share),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Рейтинг популярных блюд
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Популярные блюда по количеству порций',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Divider(height: 20),
                                if (sortedDishes.isEmpty)
                                  const Text(
                                    'Позиции заказов ещё не накоплены.',
                                  )
                                else
                                  ...sortedDishes
                                      .take(10)
                                      .map(
                                        (entry) => ListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(entry.key),
                                          trailing: Chip(
                                            label: Text('${entry.value} порц.'),
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 215,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 10),
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
