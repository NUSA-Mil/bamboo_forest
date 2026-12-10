import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../core/validators.dart';
import '../../models/dish.dart';
import '../../state/dish_list_notifier.dart';
import '../../widgets/multi_select_chips.dart';

class DishFormScreen extends StatefulWidget {
  final String? dishId;

  const DishFormScreen({super.key, this.dishId});

  bool get isEditing => dishId != null && dishId!.isNotEmpty;

  @override
  State<DishFormScreen> createState() => _DishFormScreenState();
}

class _DishFormScreenState extends State<DishFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _articleController = TextEditingController();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _weightController = TextEditingController();
  final _descriptionController = TextEditingController();

  DishCategory _category = DishCategory.hot;
  String? _regionId;
  String? _chefId;
  int _spicinessLevel = 1;
  bool _isVegetarian = false;
  List<String> _selectedIngredientIds = [];

  bool _isSaving = false;
  bool _initialized = false;
  Map<String, String> _serverFieldErrors = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final notifier = context.read<DishListNotifier>();
      if (notifier.regions.isEmpty ||
          notifier.chefs.isEmpty ||
          notifier.ingredients.isEmpty) {
        notifier.loadReferences().then((_) {
          if (mounted) _prefillFromExisting(notifier);
        });
      } else {
        _prefillFromExisting(notifier);
      }
    }
  }

  void _prefillFromExisting(DishListNotifier notifier) {
    if (widget.isEditing) {
      final existing = notifier.dishes.where((d) => d.id == widget.dishId);
      if (existing.isNotEmpty) {
        final d = existing.first;
        _articleController.text = d.articleCode;
        _titleController.text = d.title;
        _priceController.text = d.price.toString();
        _weightController.text = d.weightGrams.toString();
        _descriptionController.text = d.description;
        setState(() {
          _category = d.category;
          _regionId = d.regionId.isNotEmpty ? d.regionId : null;
          _chefId = d.chefId.isNotEmpty ? d.chefId : null;
          _spicinessLevel = d.spicinessLevel;
          _isVegetarian = d.isVegetarian;
          _selectedIngredientIds = List<String>.from(d.ingredientIds);
        });
        return;
      }
    }

    setState(() {
      _regionId ??= notifier.regions.isNotEmpty
          ? notifier.regions.first.id
          : null;
      _chefId ??= notifier.chefs.isNotEmpty ? notifier.chefs.first.id : null;
    });
  }

  @override
  void dispose() {
    _articleController.dispose();
    _titleController.dispose();
    _priceController.dispose();
    _weightController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _serverFieldErrors = {};
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_regionId == null || _chefId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите регион кухни и шеф-повара')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final payload = <String, dynamic>{
      'articleCode': _articleController.text.trim().toUpperCase(),
      'title': _titleController.text.trim(),
      'region': _regionId,
      'chef': _chefId,
      'category': _category.code,
      'spicinessLevel': _spicinessLevel,
      'price': int.parse(_priceController.text.trim()),
      'weightGrams': int.parse(_weightController.text.trim()),
      'isVegetarian': _isVegetarian,
      'description': _descriptionController.text.trim(),
      'ingredients': _selectedIngredientIds,
    };

    try {
      final notifier = context.read<DishListNotifier>();
      if (widget.isEditing) {
        await notifier.updateDish(widget.dishId!, payload);
      } else {
        await notifier.createDish(payload);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEditing
                  ? 'Изменения в блюде сохранены'
                  : 'Новое блюдо добавлено в меню',
            ),
          ),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/menu');
        }
      }
    } on ValidationApiException catch (e) {
      setState(() {
        _serverFieldErrors = e.fieldErrors;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<DishListNotifier>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Редактирование блюда' : 'Новое блюдо меню',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/menu');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Артикул и Название
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 560;
                          final articleField = TextFormField(
                            controller: _articleController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Артикул (уникальный) *',
                              hintText: 'D-105',
                              border: const OutlineInputBorder(),
                              errorText: _serverFieldErrors['articleCode'],
                            ),
                            validator: AppValidators.articleCode,
                          );
                          final titleField = TextFormField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: 'Название блюда *',
                              hintText: 'Утка по-пекински с блинчиками',
                              border: const OutlineInputBorder(),
                              errorText: _serverFieldErrors['title'],
                            ),
                            validator: (v) => AppValidators.lengthRange(
                              v,
                              min: 2,
                              max: 120,
                              fieldName: 'Название блюда',
                            ),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 2, child: articleField),
                                const SizedBox(width: 14),
                                Expanded(flex: 4, child: titleField),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              articleField,
                              const SizedBox(height: 14),
                              titleField,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Категория, Регион (N:1), Повар (N:1)
                      DropdownButtonFormField<DishCategory>(
                        initialValue: _category,
                        decoration: InputDecoration(
                          labelText: 'Категория блюда *',
                          border: const OutlineInputBorder(),
                          errorText: _serverFieldErrors['category'],
                        ),
                        items: DishCategory.values
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue:
                            notifier.regions.any((r) => r.id == _regionId)
                            ? _regionId
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Кулинарный регион (связь N:1) *',
                          border: const OutlineInputBorder(),
                          errorText: _serverFieldErrors['region'],
                        ),
                        items: notifier.regions
                            .map(
                              (r) => DropdownMenuItem(
                                value: r.id,
                                child: Text('${r.name} (${r.code})'),
                              ),
                            )
                            .toList(),
                        validator: (v) => v == null || v.isEmpty
                            ? 'Выберите регион кухни'
                            : null,
                        onChanged: (v) => setState(() => _regionId = v),
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: notifier.chefs.any((c) => c.id == _chefId)
                            ? _chefId
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Ответственный повар (связь N:1) *',
                          border: const OutlineInputBorder(),
                          errorText: _serverFieldErrors['chef'],
                        ),
                        items: notifier.chefs
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.fullName} (${c.rank})'),
                              ),
                            )
                            .toList(),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Выберите повара' : null,
                        onChanged: (v) => setState(() => _chefId = v),
                      ),
                      const SizedBox(height: 16),

                      // Цена и Вес
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Цена (₽) *',
                                hintText: '650',
                                border: const OutlineInputBorder(),
                                errorText: _serverFieldErrors['price'],
                              ),
                              validator: (v) => AppValidators.intRange(
                                v,
                                min: 50,
                                max: 50000,
                                fieldName: 'Цена',
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextFormField(
                              controller: _weightController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Вес порции (г) *',
                                hintText: '320',
                                border: const OutlineInputBorder(),
                                errorText: _serverFieldErrors['weightGrams'],
                              ),
                              validator: (v) => AppValidators.intRange(
                                v,
                                min: 20,
                                max: 5000,
                                fieldName: 'Вес порции',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Уровень остроты (0..5)
                      Text(
                        'Уровень остроты: $_spicinessLevel из 5',
                        style: theme.textTheme.titleSmall,
                      ),
                      Slider(
                        value: _spicinessLevel.toDouble(),
                        min: 0,
                        max: 5,
                        divisions: 5,
                        label: '$_spicinessLevel',
                        onChanged: (val) {
                          setState(() => _spicinessLevel = val.round());
                        },
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Вегетарианское блюдо'),
                        subtitle: const Text(
                          'Не содержит мяса, птицы и морепродуктов',
                        ),
                        value: _isVegetarian,
                        onChanged: (val) => setState(() => _isVegetarian = val),
                      ),
                      const SizedBox(height: 8),

                      // Описание
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Описание и способ подачи',
                          border: const OutlineInputBorder(),
                          errorText: _serverFieldErrors['description'],
                        ),
                        validator: (v) => AppValidators.lengthRange(
                          v,
                          min: 0,
                          max: 1000,
                          fieldName: 'Описание',
                          required: false,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Множественный выбор ингредиентов (M:N)
                      IngredientMultiSelect(
                        allIngredients: notifier.ingredients,
                        selectedIds: _selectedIngredientIds,
                        errorText: _serverFieldErrors['ingredients'],
                        onChanged: (ids) {
                          setState(() => _selectedIngredientIds = ids);
                        },
                      ),
                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/menu');
                                    }
                                  },
                            child: const Text('Отмена'),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _submit,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: Text(
                              widget.isEditing
                                  ? 'Сохранить изменения'
                                  : 'Создать блюдо',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
