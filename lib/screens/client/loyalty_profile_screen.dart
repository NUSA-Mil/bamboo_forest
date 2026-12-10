import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../core/validators.dart';
import '../../models/club_member.dart';
import '../../state/auth_notifier.dart';
import '../../state/dish_list_notifier.dart';

class LoyaltyProfileScreen extends StatefulWidget {
  const LoyaltyProfileScreen({super.key});

  @override
  State<LoyaltyProfileScreen> createState() => _LoyaltyProfileScreenState();
}

class _LoyaltyProfileScreenState extends State<LoyaltyProfileScreen> {
  final _addressController = TextEditingController();
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final auth = context.read<AuthNotifier>();
      final dishNotifier = context.read<DishListNotifier>();
      _addressController.text = auth.clubProfile?.savedAddress ?? '';
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await auth.loadClientProfile();
        if (mounted) {
          _addressController.text = auth.clubProfile?.savedAddress ?? '';
        }
        if (dishNotifier.regions.isEmpty) {
          await dishNotifier.loadReferences();
        }
      });
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    final err = AppValidators.lengthRange(
      _addressController.text,
      min: 0,
      max: 250,
      fieldName: 'Адрес доставки',
      required: false,
    );
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await context.read<AuthNotifier>().updateSavedAddress(
        _addressController.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Адрес доставки сохранён в профиле')),
        );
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

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final regions = context.watch<DishListNotifier>().regions;
    final user = auth.user;
    final profile = auth.clubProfile;
    final card = profile?.card;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Клубная карта и профиль')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Визуальная клубная карта 1:1
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.tertiary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.card_membership,
                            color: theme.colorScheme.onPrimary,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Клубная карта «Бамбуковый лес»',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              card != null
                                  ? 'Скидка ${card.effectiveDiscountPercent}%'
                                  : '5%',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        card?.cardNumber ?? 'BF-0000',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Уровень: ${card?.tier.label ?? ClubTier.bamboo.label}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            user?.name ?? '',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (card != null)
                            Text(
                              card.isBlocked
                                  ? 'ЗАБЛОКИРОВАНА'
                                  : 'Действует до ${_formatDate(card.expiresAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Настройки профиля и сохранённый адрес
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Персональные настройки доставки и вкусов',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (regions.isNotEmpty) ...[
                          DropdownButtonFormField<String?>(
                            initialValue:
                                regions.any(
                                  (r) => r.id == profile?.favoriteRegionId,
                                )
                                ? profile?.favoriteRegionId
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Любимый регион китайской кухни',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Не выбран'),
                              ),
                              ...regions.map(
                                (r) => DropdownMenuItem<String?>(
                                  value: r.id,
                                  child: Text(r.name),
                                ),
                              ),
                            ],
                            onChanged: (val) => auth.updateFavoriteRegion(val),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _addressController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText:
                                'Сохранённый адрес доставки по умолчанию',
                            hintText: 'Город, улица, дом, квартира',
                            prefixIcon: Icon(Icons.home_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : _saveAddress,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Сохранить адрес'),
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
    );
  }
}
