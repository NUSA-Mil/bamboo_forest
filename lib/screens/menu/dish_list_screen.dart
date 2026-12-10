import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/dish.dart';
import '../../state/auth_notifier.dart';
import '../../state/cart_notifier.dart';
import '../../state/dish_list_notifier.dart';
import '../../widgets/async_state_view.dart';
import '../../widgets/dish_card.dart';
import '../../widgets/pagination_bar.dart';

class DishListScreen extends StatefulWidget {
  final Map<String, String> initialQueryParams;

  const DishListScreen({super.key, this.initialQueryParams = const {}});

  @override
  State<DishListScreen> createState() => _DishListScreenState();
}

class _DishListScreenState extends State<DishListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final notifier = context.read<DishListNotifier>();
      notifier.applyUrlParams(widget.initialQueryParams);
      _searchController.text = notifier.searchQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          notifier.loadDishes(alsoLoadReferences: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _syncUrl(DishListNotifier notifier) {
    final params = notifier.buildUrlParams();
    final uri = Uri(
      path: '/menu',
      queryParameters: params.isEmpty ? null : params,
    );
    context.go(uri.toString());
  }

  void _onSearchChanged(String value, DishListNotifier notifier) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      await notifier.setSearchQuery(value);
      if (mounted) _syncUrl(notifier);
    });
  }

  Future<void> _confirmSoftDelete(Dish dish, DishListNotifier notifier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить блюдо в корзину?'),
        content: Text(
          'Блюдо «${dish.title}» будет скрыто из меню. Администратор сможет восстановить его в разделе «Корзина удалённых».',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('В корзину'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await notifier.softDeleteDish(dish.id);
      if (mounted) {
        _syncUrl(notifier);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('«${dish.title}» перемещено в корзину')),
        );
      }
    }
  }

  Future<void> _confirmBulkDelete(DishListNotifier notifier) async {
    final count = notifier.selectedIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Массовое удаление блюд'),
        content: Text(
          'Переместить выбранные блюда ($count шт.) в корзину удалённых записей?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Удалить выбранные'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await notifier.bulkSoftDeleteSelected();
      if (mounted) {
        _syncUrl(notifier);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Удалено блюд: $count')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final dishNotifier = context.watch<DishListNotifier>();
    final cart = context.watch<CartNotifier>();
    final user = auth.user;
    final isAdmin = user?.isAdmin ?? false;
    final isClient = user?.isClient ?? false;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Меню китайской кухни'),
        actions: [
          if (isAdmin && dishNotifier.selectedIds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _confirmBulkDelete(dishNotifier),
                icon: const Icon(Icons.delete_sweep),
                label: Text('Удалить (${dishNotifier.selectedIds.length})'),
              ),
            ),
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: () => context.push('/menu/new'),
                icon: const Icon(Icons.add),
                label: const Text('Добавить блюдо'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Панель поиска, фильтров и сортировки
          Material(
            color: theme.colorScheme.surfaceContainerLowest,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Строка поиска + сортировка
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 680;
                      final searchField = TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText:
                              'Поиск по названию, артикулу или описанию...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Очистить поиск',
                                  icon: const Icon(Icons.clear),
                                  onPressed: () async {
                                    _searchController.clear();
                                    await dishNotifier.setSearchQuery('');
                                    if (mounted) _syncUrl(dishNotifier);
                                  },
                                )
                              : null,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => _onSearchChanged(v, dishNotifier),
                      );

                      final sortDropdown = DropdownButtonFormField<String>(
                        initialValue: dishNotifier.sort,
                        decoration: const InputDecoration(
                          labelText: 'Сортировка',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '-created',
                            child: Text('Сначала новинки'),
                          ),
                          DropdownMenuItem(
                            value: 'price',
                            child: Text('Цена: по возрастанию'),
                          ),
                          DropdownMenuItem(
                            value: '-price',
                            child: Text('Цена: по убыванию'),
                          ),
                          DropdownMenuItem(
                            value: 'title',
                            child: Text('По названию (А–Я)'),
                          ),
                          DropdownMenuItem(
                            value: 'spicinessLevel',
                            child: Text('Сначала неострые'),
                          ),
                        ],
                        onChanged: (val) async {
                          if (val != null) {
                            await dishNotifier.setSort(val);
                            if (mounted) _syncUrl(dishNotifier);
                          }
                        },
                      );

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(flex: 3, child: searchField),
                            const SizedBox(width: 12),
                            Expanded(flex: 2, child: sortDropdown),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          searchField,
                          const SizedBox(height: 10),
                          sortDropdown,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  // 5 фильтров: Категория, Регион, Острота, Без аллергена, Вегетарианское
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // 1. Категория
                      SizedBox(
                        width: 215,
                        child: DropdownButtonFormField<String?>(
                          initialValue: dishNotifier.selectedCategory,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Категория',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'Все категории',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...DishCategory.values.map(
                              (c) => DropdownMenuItem<String?>(
                                value: c.code,
                                child: Text(
                                  c.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) async {
                            await dishNotifier.setCategory(val);
                            if (mounted) _syncUrl(dishNotifier);
                          },
                        ),
                      ),

                      // 2. Регион кухни
                      SizedBox(
                        width: 215,
                        child: DropdownButtonFormField<String?>(
                          initialValue: dishNotifier.selectedRegionId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Регион кухни',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'Все регионы',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...dishNotifier.regions.map(
                              (r) => DropdownMenuItem<String?>(
                                value: r.id,
                                child: Text(
                                  r.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) async {
                            await dishNotifier.setRegion(val);
                            if (mounted) _syncUrl(dishNotifier);
                          },
                        ),
                      ),

                      // 3. Макс. острота
                      SizedBox(
                        width: 205,
                        child: DropdownButtonFormField<int>(
                          initialValue: dishNotifier.maxSpiciness,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Острота',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 5,
                              child: Text(
                                'Любая (0–5)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 0,
                              child: Text(
                                'Только неострое (0)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 2,
                              child: Text(
                                'Мягкая (до 2)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 3,
                              child: Text(
                                'Средняя (до 3)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (val) async {
                            if (val != null) {
                              await dishNotifier.setMaxSpiciness(val);
                              if (mounted) _syncUrl(dishNotifier);
                            }
                          },
                        ),
                      ),

                      // 4. Исключить ингредиент / аллерген
                      SizedBox(
                        width: 240,
                        child: DropdownButtonFormField<String?>(
                          initialValue: dishNotifier.excludeIngredientId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Исключить ингредиент',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'Без исключений',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...dishNotifier.ingredients.map(
                              (ing) => DropdownMenuItem<String?>(
                                value: ing.id,
                                child: Text(
                                  ing.isAllergen
                                      ? 'Без: ${ing.name} (аллерген)'
                                      : 'Без: ${ing.name}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) async {
                            await dishNotifier.setExcludeIngredient(val);
                            if (mounted) _syncUrl(dishNotifier);
                          },
                        ),
                      ),

                      // 5. Только вегетарианское
                      FilterChip(
                        selected: dishNotifier.onlyVegetarian,
                        avatar: const Icon(Icons.eco_outlined, size: 18),
                        label: const Text('Вегетарианское'),
                        onSelected: (selected) async {
                          await dishNotifier.setOnlyVegetarian(selected);
                          if (mounted) _syncUrl(dishNotifier);
                        },
                      ),

                      if (dishNotifier.hasActiveFilters)
                        TextButton.icon(
                          onPressed: () async {
                            _searchController.clear();
                            await dishNotifier.resetFilters();
                            if (mounted) _syncUrl(dishNotifier);
                          },
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: const Text('Сбросить фильтры'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),

          // Основная область: 4 состояния (загрузка, ошибка, пусто, сетка блюд)
          Expanded(
            child: AsyncStateView(
              isLoading: dishNotifier.isLoading,
              errorMessage: dishNotifier.errorMessage,
              isEmpty: dishNotifier.dishes.isEmpty,
              emptyTitle: 'Блюда по заданным условиям не найдены',
              emptySubtitle:
                  'Попробуйте ослабить фильтры или очистить строку поиска.',
              emptyIcon: Icons.no_food_outlined,
              onRetry: () => dishNotifier.loadDishes(alsoLoadReferences: true),
              onEmptyAction: dishNotifier.hasActiveFilters
                  ? () async {
                      _searchController.clear();
                      await dishNotifier.resetFilters();
                      if (mounted) _syncUrl(dishNotifier);
                    }
                  : null,
              emptyActionLabel: 'Сбросить все фильтры',
              child: LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = 1;
                  if (constraints.maxWidth >= 1060) {
                    crossAxisCount = 3;
                  } else if (constraints.maxWidth >= 660) {
                    crossAxisCount = 2;
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: 345,
                        ),
                        itemCount: dishNotifier.dishes.length,
                        itemBuilder: (context, index) {
                          final dish = dishNotifier.dishes[index];
                          final inCartQty = cart.lines
                              .where((l) => l.dish.id == dish.id)
                              .fold<int>(0, (sum, l) => sum + l.quantity);

                          return DishCard(
                            dish: dish,
                            isClient: isClient,
                            isAdmin: isAdmin,
                            isSelected: dishNotifier.selectedIds.contains(
                              dish.id,
                            ),
                            cartQuantity: inCartQty,
                            onAddToCart: isClient
                                ? () {
                                    cart.addDish(dish);
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '«${dish.title}» добавлено в корзину',
                                          ),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                  }
                                : null,
                            onEdit: isAdmin
                                ? () => context.push('/menu/edit/${dish.id}')
                                : null,
                            onSoftDelete: isAdmin
                                ? () => _confirmSoftDelete(dish, dishNotifier)
                                : null,
                            onToggleSelect: isAdmin
                                ? (_) => dishNotifier.toggleSelection(dish.id)
                                : null,
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      PaginationBar(
                        currentPage: dishNotifier.page,
                        totalPages: dishNotifier.totalPages,
                        totalItems: dishNotifier.totalItems,
                        onPageChanged: (newPage) async {
                          await dishNotifier.setPage(newPage);
                          if (mounted) _syncUrl(dishNotifier);
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
