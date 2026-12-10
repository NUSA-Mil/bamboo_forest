import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../core/validators.dart';
import '../../models/order.dart';
import '../../state/auth_notifier.dart';
import '../../state/cart_notifier.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _promoController = TextEditingController();
  bool _addressPrefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_addressPrefilled) {
      _addressPrefilled = true;
      final auth = context.read<AuthNotifier>();
      final cart = context.read<CartNotifier>();
      final saved = auth.clubProfile?.savedAddress ?? '';
      cart.initAddressIfEmpty(saved);
      _addressController.text = cart.deliveryAddress;
      if (cart.appliedPromo != null) {
        _promoController.text = cart.appliedPromo!.code;
      }
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    final auth = context.read<AuthNotifier>();
    final cart = context.read<CartNotifier>();
    final user = auth.user;
    if (user == null) return;

    if (cart.orderType == OrderType.delivery) {
      if (!(_formKey.currentState?.validate() ?? false)) return;
      cart.setDeliveryAddress(_addressController.text);
    }

    try {
      final created = await cart.submitOrder(
        clientId: user.id,
        clubProfile: auth.clubProfile,
        onSaveAddress: (addr) => auth.updateSavedAddress(addr),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Заказ #${created.id.substring(0, 6)} оформлен на сумму ${created.totalAmount} ₽!',
            ),
          ),
        );
        context.go('/my-orders');
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final cart = context.watch<CartNotifier>();
    final theme = Theme.of(context);
    final priceCalc = cart.calculatePrice(auth.clubProfile);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Корзина и оформление заказа'),
        actions: [
          if (!cart.isEmpty)
            TextButton.icon(
              onPressed: () {
                cart.clearCart();
                _promoController.clear();
              },
              icon: const Icon(Icons.remove_shopping_cart_outlined),
              label: const Text('Очистить'),
            ),
        ],
      ),
      body: cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 64,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Ваша корзина пока пуста',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Выберите блюда в меню ресторана для доставки или самовывоза.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => context.go('/menu'),
                      icon: const Icon(Icons.restaurant_menu),
                      label: const Text('Перейти в меню'),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Состав корзины
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Выбранные блюда (${cart.totalItemsCount} шт.)',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Divider(height: 20),
                                ...cart.lines.map((line) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                line.dish.title,
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                              Text(
                                                '${line.dish.price} ₽ × ${line.quantity} =${line.lineTotal} ₽',
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Уменьшить',
                                          onPressed: () => cart.updateQuantity(
                                            line.dish.id,
                                            line.quantity - 1,
                                          ),
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                        ),
                                        Text(
                                          '${line.quantity}',
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        IconButton(
                                          tooltip: 'Увеличить',
                                          onPressed: () => cart.updateQuantity(
                                            line.dish.id,
                                            line.quantity + 1,
                                          ),
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 2. Способ получения и адрес доставки
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Способ получения заказа',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SegmentedButton<OrderType>(
                                  segments: const [
                                    ButtonSegment<OrderType>(
                                      value: OrderType.delivery,
                                      icon: Icon(Icons.delivery_dining),
                                      label: Text('Доставка курьером'),
                                    ),
                                    ButtonSegment<OrderType>(
                                      value: OrderType.pickup,
                                      icon: Icon(Icons.storefront_outlined),
                                      label: Text('Самовывоз'),
                                    ),
                                  ],
                                  selected: {cart.orderType},
                                  onSelectionChanged: (set) {
                                    cart.setOrderType(set.first);
                                  },
                                ),
                                const SizedBox(height: 16),
                                if (cart.orderType == OrderType.delivery) ...[
                                  TextFormField(
                                    controller: _addressController,
                                    decoration: const InputDecoration(
                                      labelText: 'Адрес доставки *',
                                      hintText:
                                          'ул. Тверская, д. 12, кв. 45, подъезд 2',
                                      prefixIcon: Icon(
                                        Icons.location_on_outlined,
                                      ),
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) => AppValidators.lengthRange(
                                      v,
                                      min: 6,
                                      max: 250,
                                      fieldName: 'Адрес доставки',
                                    ),
                                    onChanged: cart.setDeliveryAddress,
                                  ),
                                  const SizedBox(height: 6),
                                  CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: const Text(
                                      'Сохранить этот адрес в профиле клиента',
                                    ),
                                    value: cart.saveAddressToProfile,
                                    onChanged: (v) =>
                                        cart.setSaveAddressToProfile(v ?? true),
                                  ),
                                ] else
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.info_outline),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Самовывоз из ресторана «Бамбуковый лес» (ул. Арбат, д. 24). Заказ будет готов через 25–35 минут.',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 3. Промокод и расчёт итоговой стоимости (п. 20)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Скидки и оплата',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _promoController,
                                        textCapitalization:
                                            TextCapitalization.characters,
                                        decoration: const InputDecoration(
                                          labelText: 'Промокод',
                                          hintText: 'Например, BAMBOO10',
                                          border: OutlineInputBorder(),
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    FilledButton.tonal(
                                      onPressed: cart.isCheckingPromo
                                          ? null
                                          : () => cart.applyPromoCode(
                                              _promoController.text,
                                            ),
                                      child: cart.isCheckingPromo
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text('Применить'),
                                    ),
                                  ],
                                ),
                                if (cart.promoStatusMessage != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    cart.promoStatusMessage!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: cart.appliedPromo != null
                                          ? Colors.green.shade700
                                          : theme.colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (priceCalc.promoError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    priceCalc.promoError!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ],
                                const Divider(height: 24),
                                _PriceRow(
                                  label: 'Сумма без скидок:',
                                  value: '${priceCalc.subtotal} ₽',
                                ),
                                if (priceCalc.loyaltyDiscountAmount > 0)
                                  _PriceRow(
                                    label:
                                        'Скидка по клубной карте (${priceCalc.loyaltyDiscountPercent}%):',
                                    value:
                                        '-${priceCalc.loyaltyDiscountAmount} ₽',
                                    valueColor: Colors.green.shade700,
                                  ),
                                if (priceCalc.promoDiscountAmount > 0)
                                  _PriceRow(
                                    label: 'Скидка по промокоду:',
                                    value:
                                        '-${priceCalc.promoDiscountAmount} ₽',
                                    valueColor: Colors.green.shade700,
                                  ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Итого к оплате:',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      '${priceCalc.finalTotal} ₽',
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.primary,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: cart.isSubmitting
                                        ? null
                                        : _submitOrder,
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                    ),
                                    icon: cart.isSubmitting
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.check_circle_outline,
                                          ),
                                    label: const Text('Подтвердить заказ'),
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

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _PriceRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w600, color: valueColor),
          ),
        ],
      ),
    );
  }
}
