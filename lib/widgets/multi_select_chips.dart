import 'package:flutter/material.dart';
import '../models/ingredient.dart';

class IngredientMultiSelect extends StatelessWidget {
  final List<Ingredient> allIngredients;
  final List<String> selectedIds;
  final ValueChanged<List<String>> onChanged;
  final String? errorText;

  const IngredientMultiSelect({
    super.key,
    required this.allIngredients,
    required this.selectedIds,
    required this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Состав и аллергены (множественный выбор M:N)',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Отметьте ингредиенты блюда. Красным значком отмечены аллергены.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        if (allIngredients.isEmpty)
          const Text('Список ингредиентов пуст')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allIngredients.map((ing) {
              final isSelected = selectedIds.contains(ing.id);
              return FilterChip(
                selected: isSelected,
                avatar: ing.isAllergen
                    ? Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: theme.colorScheme.error,
                      )
                    : null,
                label: Text(ing.name),
                onSelected: (checked) {
                  final updated = List<String>.from(selectedIds);
                  if (checked) {
                    if (!updated.contains(ing.id)) updated.add(ing.id);
                  } else {
                    updated.remove(ing.id);
                  }
                  onChanged(updated);
                },
              );
            }).toList(),
          ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
