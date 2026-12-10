import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../core/validators.dart';
import '../../models/chef.dart';
import '../../models/club_member.dart';
import '../../models/cuisine_region.dart';
import '../../models/ingredient.dart';
import '../../models/promo_code.dart';
import '../../models/restaurant_table.dart';
import '../../state/admin_notifier.dart';
import '../../widgets/async_state_view.dart';

class ReferencesScreen extends StatefulWidget {
  const ReferencesScreen({super.key});

  @override
  State<ReferencesScreen> createState() => _ReferencesScreenState();
}

class _ReferencesScreenState extends State<ReferencesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<AdminNotifier>().loadAllReferences();
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openRegionDialog([CuisineRegion? existing]) async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null ? 'Новый регион кухни' : 'Редактировать регион',
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Код региона *',
                    hintText: 'SICHUAN',
                    border: OutlineInputBorder(),
                  ),
                  validator: AppValidators.promoCode,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Название региона *',
                    hintText: 'Сычуаньская кухня',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => AppValidators.lengthRange(
                    v,
                    min: 2,
                    max: 80,
                    fieldName: 'Название',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Краткое описание',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      try {
        await context.read<AdminNotifier>().saveRegion(
          id: existing?.id,
          data: {
            'code': codeCtrl.text.trim().toUpperCase(),
            'name': nameCtrl.text.trim(),
            'description': descCtrl.text.trim(),
          },
        );
        _showSnack('Регион сохранён');
      } on ApiException catch (e) {
        _showSnack(e.message);
      }
    }
    codeCtrl.dispose();
    nameCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _openChefDialog([Chef? existing]) async {
    final notifier = context.read<AdminNotifier>();
    if (notifier.regions.isEmpty) {
      _showSnack('Сначала добавьте хотя бы один регион кухни');
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final rankCtrl = TextEditingController(text: existing?.rank ?? 'Шеф-повар');
    final expCtrl = TextEditingController(
      text: (existing?.experienceYears ?? 5).toString(),
    );
    final bioCtrl = TextEditingController(text: existing?.bio ?? '');
    String regionId = existing?.specialtyRegionId ?? notifier.regions.first.id;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Новый повар' : 'Редактировать повара',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ФИО повара *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => AppValidators.lengthRange(
                      v,
                      min: 3,
                      max: 100,
                      fieldName: 'ФИО',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: notifier.regions.any((r) => r.id == regionId)
                        ? regionId
                        : notifier.regions.first.id,
                    decoration: const InputDecoration(
                      labelText: 'Профильный регион кухни *',
                      border: OutlineInputBorder(),
                    ),
                    items: notifier.regions
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(r.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => regionId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: rankCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Должность / ранг *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => AppValidators.requiredField(v, 'Ранг'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: expCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Стаж работы (лет) *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => AppValidators.intRange(
                      v,
                      min: 0,
                      max: 60,
                      fieldName: 'Стаж',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bioCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'О поваре',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        await notifier.saveChef(
          id: existing?.id,
          data: {
            'fullName': nameCtrl.text.trim(),
            'specialtyRegion': regionId,
            'rank': rankCtrl.text.trim(),
            'experienceYears': int.parse(expCtrl.text.trim()),
            'bio': bioCtrl.text.trim(),
          },
        );
        _showSnack('Данные повара сохранены');
      } on ApiException catch (e) {
        _showSnack(e.message);
      }
    }
    nameCtrl.dispose();
    rankCtrl.dispose();
    expCtrl.dispose();
    bioCtrl.dispose();
  }

  Future<void> _openIngredientDialog([Ingredient? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(
      text: existing?.category ?? 'Специи и соусы',
    );
    bool isAllergen = existing?.isAllergen ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Новый ингредиент' : 'Редактировать ингредиент',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Название ингредиента *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => AppValidators.lengthRange(
                    v,
                    min: 2,
                    max: 80,
                    fieldName: 'Название',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: catCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Категория *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => AppValidators.requiredField(v, 'Категория'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Является аллергеном'),
                  value: isAllergen,
                  onChanged: (v) => setDialogState(() => isAllergen = v),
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
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        await context.read<AdminNotifier>().saveIngredient(
          id: existing?.id,
          data: {
            'name': nameCtrl.text.trim(),
            'category': catCtrl.text.trim(),
            'isAllergen': isAllergen,
          },
        );
        _showSnack('Ингредиент сохранён');
      } on ApiException catch (e) {
        _showSnack(e.message);
      }
    }
    nameCtrl.dispose();
    catCtrl.dispose();
  }

  Future<void> _openTableDialog([RestaurantTable? existing]) async {
    final formKey = GlobalKey<FormState>();
    final numCtrl = TextEditingController(
      text: (existing?.number ?? 1).toString(),
    );
    final capCtrl = TextEditingController(
      text: (existing?.capacity ?? 4).toString(),
    );
    TableZone zone = existing?.zone ?? TableZone.mainHall;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Новый столик зала' : 'Редактировать столик',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: numCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Номер столика *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => AppValidators.intRange(
                    v,
                    min: 1,
                    max: 200,
                    fieldName: 'Номер столика',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TableZone>(
                  initialValue: zone,
                  decoration: const InputDecoration(
                    labelText: 'Зона зала *',
                    border: OutlineInputBorder(),
                  ),
                  items: TableZone.values
                      .map(
                        (z) => DropdownMenuItem(value: z, child: Text(z.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => zone = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: capCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Вместимость (чел.) *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => AppValidators.intRange(
                    v,
                    min: 1,
                    max: 20,
                    fieldName: 'Вместимость',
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
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        await context.read<AdminNotifier>().saveTable(
          id: existing?.id,
          data: {
            'number': int.parse(numCtrl.text.trim()),
            'zone': zone.code,
            'capacity': int.parse(capCtrl.text.trim()),
          },
        );
        _showSnack('Столик сохранён');
      } on ApiException catch (e) {
        _showSnack(e.message);
      }
    }
    numCtrl.dispose();
    capCtrl.dispose();
  }

  Future<void> _openPromoDialog([PromoCode? existing]) async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final valCtrl = TextEditingController(
      text: (existing?.discountValue ?? 10).toString(),
    );
    final minOrderCtrl = TextEditingController(
      text: (existing?.minOrderAmount ?? 1000).toString(),
    );
    PromoDiscountType type =
        existing?.discountType ?? PromoDiscountType.percent;
    bool isActive = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Новый промокод' : 'Редактировать промокод',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Код промокода *',
                      hintText: 'DRAGON15',
                      border: OutlineInputBorder(),
                    ),
                    validator: AppValidators.promoCode,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PromoDiscountType>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Тип скидки *',
                      border: OutlineInputBorder(),
                    ),
                    items: PromoDiscountType.values
                        .map(
                          (t) =>
                              DropdownMenuItem(value: t, child: Text(t.label)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => type = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: valCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: type == PromoDiscountType.percent
                          ? 'Размер скидки (%) *'
                          : 'Размер скидки (₽) *',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => AppValidators.intRange(
                      v,
                      min: 1,
                      max: type == PromoDiscountType.percent ? 90 : 20000,
                      fieldName: 'Размер скидки',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: minOrderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Минимальная сумма заказа (₽) *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => AppValidators.intRange(
                      v,
                      min: 0,
                      max: 100000,
                      fieldName: 'Мин. сумма',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Промокод активен'),
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        await context.read<AdminNotifier>().savePromo(
          id: existing?.id,
          data: {
            'code': codeCtrl.text.trim().toUpperCase(),
            'discountType': type.code,
            'discountValue': int.parse(valCtrl.text.trim()),
            'minOrderAmount': int.parse(minOrderCtrl.text.trim()),
            'validUntil':
                (existing?.validUntil ??
                        DateTime.now().add(const Duration(days: 180)))
                    .toUtc()
                    .toIso8601String(),
            'isActive': isActive,
          },
        );
        _showSnack('Промокод сохранён');
      } on ApiException catch (e) {
        _showSnack(e.message);
      }
    }
    codeCtrl.dispose();
    valCtrl.dispose();
    minOrderCtrl.dispose();
  }

  Future<void> _openClubCardDialog(ClubMember member) async {
    ClubTier tier = member.card.tier;
    bool isBlocked = member.card.isBlocked;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Клубная карта ${member.card.cardNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ClubTier>(
                initialValue: tier,
                decoration: const InputDecoration(
                  labelText: 'Уровень привилегий',
                  border: OutlineInputBorder(),
                ),
                items: ClubTier.values
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text('${t.label} (${t.discountPercent}%)'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => tier = v);
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Заблокировать карту'),
                value: isBlocked,
                onChanged: (v) => setDialogState(() => isBlocked = v),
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
              child: const Text('Применить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      await context.read<AdminNotifier>().updateClubMember(member.id, {
        'tier': tier.code,
        'isBlocked': isBlocked,
      });
      _showSnack('Параметры клубной карты обновлены');
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<AdminNotifier>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Справочники и настройки ресторана'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: notifier.loadAllReferences,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Регионы кухни'),
            Tab(text: 'Повара'),
            Tab(text: 'Ингредиенты'),
            Tab(text: 'Столики зала'),
            Tab(text: 'Промокоды'),
            Tab(text: 'Клубные карты'),
          ],
        ),
      ),
      body: AsyncStateView(
        isLoading: notifier.isLoading,
        errorMessage: notifier.errorMessage,
        isEmpty: false,
        onRetry: notifier.loadAllReferences,
        child: TabBarView(
          controller: _tabController,
          children: [
            // 1. Регионы
            _ReferenceTabScaffold(
              onAdd: () => _openRegionDialog(),
              addLabel: 'Добавить регион',
              children: notifier.regions
                  .map(
                    (r) => Card(
                      child: ListTile(
                        title: Text('${r.name} (${r.code})'),
                        subtitle: Text(r.description),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openRegionDialog(r),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => notifier.deleteRegion(r.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // 2. Повара
            _ReferenceTabScaffold(
              onAdd: () => _openChefDialog(),
              addLabel: 'Добавить повара',
              children: notifier.chefs
                  .map(
                    (c) => Card(
                      child: ListTile(
                        title: Text(c.fullName),
                        subtitle: Text(
                          '${c.rank} • Стаж ${c.experienceYears} лет • ${c.specialtyRegionName ?? ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openChefDialog(c),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => notifier.softDeleteChef(c.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // 3. Ингредиенты
            _ReferenceTabScaffold(
              onAdd: () => _openIngredientDialog(),
              addLabel: 'Добавить ингредиент',
              children: notifier.ingredients
                  .map(
                    (ing) => Card(
                      child: ListTile(
                        leading: Icon(
                          ing.isAllergen
                              ? Icons.warning_amber_rounded
                              : Icons.spa_outlined,
                          color: ing.isAllergen ? Colors.red : null,
                        ),
                        title: Text(ing.name),
                        subtitle: Text(
                          '${ing.category}${ing.isAllergen ? ' • Аллерген' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openIngredientDialog(ing),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () =>
                                  notifier.softDeleteIngredient(ing.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // 4. Столики
            _ReferenceTabScaffold(
              onAdd: () => _openTableDialog(),
              addLabel: 'Добавить столик',
              children: notifier.tables
                  .map(
                    (t) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.table_restaurant),
                        title: Text('Стол №${t.number}'),
                        subtitle: Text(
                          '${t.zone.label} • Вместимость до ${t.capacity} чел.',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openTableDialog(t),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => notifier.deleteTable(t.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // 5. Промокоды
            _ReferenceTabScaffold(
              onAdd: () => _openPromoDialog(),
              addLabel: 'Добавить промокод',
              children: notifier.promoCodes
                  .map(
                    (p) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.local_offer_outlined),
                        title: Text('${p.code} (${p.formattedBenefit})'),
                        subtitle: Text(
                          'От ${p.minOrderAmount} ₽ • ${p.isUsable ? 'Активен' : 'Неактивен'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openPromoDialog(p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => notifier.softDeletePromo(p.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            // 6. Клубные карты
            ListView(
              padding: const EdgeInsets.all(16),
              children: notifier.clubMembers
                  .map(
                    (m) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.card_membership),
                        title: Text(
                          '${m.card.cardNumber} • ${m.userName ?? m.userId}',
                        ),
                        subtitle: Text(
                          '${m.card.tier.label} (${m.card.effectiveDiscountPercent}%)'
                          '${m.card.isBlocked ? ' • ЗАБЛОКИРОВАНА' : ''}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Изменить уровень / статус',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openClubCardDialog(m),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferenceTabScaffold extends StatelessWidget {
  final VoidCallback onAdd;
  final String addLabel;
  final List<Widget> children;

  const _ReferenceTabScaffold({
    required this.onAdd,
    required this.addLabel,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(addLabel),
          ),
        ),
        const SizedBox(height: 12),
        if (children.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Записей пока нет.'),
            ),
          )
        else
          ...children,
      ],
    );
  }
}
