import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/admin_notifier.dart';
import '../../widgets/async_state_view.dart';

class TrashBinScreen extends StatefulWidget {
  const TrashBinScreen({super.key});

  @override
  State<TrashBinScreen> createState() => _TrashBinScreenState();
}

class _TrashBinScreenState extends State<TrashBinScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<AdminNotifier>().loadTrashBin();
        }
      });
    }
  }

  Future<void> _confirmHardDelete({
    required String title,
    required Future<void> Function() onConfirm,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить навсегда из базы данных?'),
        content: Text(
          'Запись «$title» будет удалена без возможности восстановления.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Удалить навсегда'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      await onConfirm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Запись окончательно удалена')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<AdminNotifier>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Корзина удалённых записей'),
        actions: [
          if (notifier.deletedDishes.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton.icon(
                onPressed: () => _confirmHardDelete(
                  title:
                      'Все удалённые блюда (${notifier.deletedDishes.length} шт.)',
                  onConfirm: () => notifier.bulkHardDeleteDishes(
                    notifier.deletedDishes.map((d) => d.id).toList(),
                  ),
                ),
                icon: const Icon(Icons.delete_forever),
                label: const Text('Очистить блюда'),
              ),
            ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: notifier.loadTrashBin,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: notifier.isLoading,
        errorMessage: notifier.errorMessage,
        isEmpty: notifier.totalDeletedCount == 0,
        emptyTitle: 'Корзина пуста',
        emptySubtitle:
            'Логически удалённых блюд, поваров, ингредиентов или промокодов нет.',
        emptyIcon: Icons.delete_outline,
        onRetry: notifier.loadTrashBin,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (notifier.deletedDishes.isNotEmpty) ...[
              Text(
                'Удалённые блюда (${notifier.deletedDishes.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...notifier.deletedDishes.map(
                (dish) => Card(
                  child: ListTile(
                    title: Text('${dish.articleCode} • ${dish.title}'),
                    subtitle: Text('Цена: ${dish.price} ₽'),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => notifier.restoreDish(dish.id),
                          icon: const Icon(Icons.restore, size: 18),
                          label: const Text('Восстановить'),
                        ),
                        IconButton(
                          tooltip: 'Удалить навсегда',
                          icon: Icon(
                            Icons.delete_forever,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _confirmHardDelete(
                            title: dish.title,
                            onConfirm: () => notifier.hardDeleteDish(dish.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (notifier.deletedChefs.isNotEmpty) ...[
              Text(
                'Удалённые повара (${notifier.deletedChefs.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...notifier.deletedChefs.map(
                (chef) => Card(
                  child: ListTile(
                    title: Text(chef.fullName),
                    subtitle: Text(chef.rank),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => notifier.restoreChef(chef.id),
                          icon: const Icon(Icons.restore, size: 18),
                          label: const Text('Восстановить'),
                        ),
                        IconButton(
                          tooltip: 'Удалить навсегда',
                          icon: Icon(
                            Icons.delete_forever,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _confirmHardDelete(
                            title: chef.fullName,
                            onConfirm: () => notifier.hardDeleteChef(chef.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (notifier.deletedIngredients.isNotEmpty) ...[
              Text(
                'Удалённые ингредиенты (${notifier.deletedIngredients.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...notifier.deletedIngredients.map(
                (ing) => Card(
                  child: ListTile(
                    title: Text(ing.name),
                    subtitle: Text(ing.category),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => notifier.restoreIngredient(ing.id),
                          icon: const Icon(Icons.restore, size: 18),
                          label: const Text('Восстановить'),
                        ),
                        IconButton(
                          tooltip: 'Удалить навсегда',
                          icon: Icon(
                            Icons.delete_forever,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _confirmHardDelete(
                            title: ing.name,
                            onConfirm: () =>
                                notifier.hardDeleteIngredient(ing.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (notifier.deletedPromos.isNotEmpty) ...[
              Text(
                'Удалённые промокоды (${notifier.deletedPromos.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...notifier.deletedPromos.map(
                (promo) => Card(
                  child: ListTile(
                    title: Text(promo.code),
                    subtitle: Text(promo.formattedBenefit),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => notifier.restorePromo(promo.id),
                          icon: const Icon(Icons.restore, size: 18),
                          label: const Text('Восстановить'),
                        ),
                        IconButton(
                          tooltip: 'Удалить навсегда',
                          icon: Icon(
                            Icons.delete_forever,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _confirmHardDelete(
                            title: promo.code,
                            onConfirm: () => notifier.hardDeletePromo(promo.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
