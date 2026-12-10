import 'package:flutter/material.dart';
import '../models/dish.dart';

class DishCard extends StatelessWidget {
  final Dish dish;
  final bool isClient;
  final bool isAdmin;
  final bool isSelected;
  final int cartQuantity;
  final VoidCallback? onAddToCart;
  final VoidCallback? onEdit;
  final VoidCallback? onSoftDelete;
  final ValueChanged<bool>? onToggleSelect;

  const DishCard({
    super.key,
    required this.dish,
    this.isClient = false,
    this.isAdmin = false,
    this.isSelected = false,
    this.cartQuantity = 0,
    this.onAddToCart,
    this.onEdit,
    this.onSoftDelete,
    this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Верхняя строка: артикул, категория, чекбокс для админа
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    dish.articleCode,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dish.category.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isAdmin && onToggleSelect != null)
                  Checkbox(
                    value: isSelected,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => onToggleSelect!(v ?? false),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Название блюда
            Text(
              dish.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),

            // Регион и шеф-повар
            Text(
              '${dish.regionName ?? 'Регион не указан'} • Шеф: ${dish.chefName ?? '—'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),

            // Описание
            if (dish.description.isNotEmpty) ...[
              Text(
                dish.description,
                style: theme.textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
            ],

            // Бейджи: острота, веган, вес
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _InfoTag(
                  icon: Icons.local_fire_department,
                  label: dish.spicinessLevel == 0
                      ? 'Неострое'
                      : 'Острота ${dish.spicinessLevel}/5',
                  color: dish.spicinessLevel >= 4
                      ? theme.colorScheme.error
                      : theme.colorScheme.tertiary,
                ),
                _InfoTag(
                  icon: Icons.scale_outlined,
                  label: '${dish.weightGrams} г',
                  color: theme.colorScheme.outline,
                ),
                if (dish.isVegetarian)
                  const _InfoTag(
                    icon: Icons.eco_outlined,
                    label: 'Вегетарианское',
                    color: Colors.green,
                  ),
              ],
            ),

            // Ингредиенты (M:N)
            if (dish.expandedIngredients.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: dish.expandedIngredients.map((ing) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: ing.isAllergen
                          ? theme.colorScheme.errorContainer.withValues(
                              alpha: 0.5,
                            )
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      ing.isAllergen ? '⚠ ${ing.name}' : ing.name,
                      style: theme.textTheme.labelSmall,
                    ),
                  );
                }).toList(),
              ),
            ],

            const Spacer(),
            const Divider(height: 18),

            // Нижняя строка: цена и кнопки действий по ролям
            Row(
              children: [
                Text(
                  '${dish.price} ₽',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const Spacer(),
                if (isClient && onAddToCart != null)
                  FilledButton.icon(
                    onPressed: onAddToCart,
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: Text(
                      cartQuantity > 0
                          ? 'В корзине ($cartQuantity)'
                          : 'В корзину',
                    ),
                  ),
                if (isAdmin) ...[
                  if (onEdit != null)
                    IconButton(
                      tooltip: 'Редактировать',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (onSoftDelete != null)
                    IconButton(
                      tooltip: 'Удалить в корзину',
                      onPressed: onSoftDelete,
                      icon: Icon(
                        Icons.delete_outline,
                        color: theme.colorScheme.error,
                      ),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
