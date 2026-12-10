import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bamboo_forest/core/pricing_calculator.dart';
import 'package:bamboo_forest/core/validators.dart';
import 'package:bamboo_forest/models/app_user.dart';
import 'package:bamboo_forest/models/club_member.dart';
import 'package:bamboo_forest/models/dish.dart';
import 'package:bamboo_forest/models/order.dart';
import 'package:bamboo_forest/screens/auth/login_screen.dart';
import 'package:bamboo_forest/state/auth_notifier.dart';
import 'package:bamboo_forest/widgets/async_state_view.dart';
import 'package:bamboo_forest/widgets/dish_card.dart';

void main() {
  // =========================================================================
  // 1. МОДУЛЬНЫЕ ТЕСТЫ (9 проверок: валидаторы, модели, расчёты, права ролей)
  // =========================================================================
  group('Модульные тесты валидации и моделей', () {
    test(
      '1. Валидатор обязательного поля отклоняет пустую и пробельную строку',
      () {
        expect(AppValidators.requiredField('', 'Название'), isNotNull);
        expect(AppValidators.requiredField('   ', 'Название'), isNotNull);
        expect(
          AppValidators.requiredField('Утка по-пекински', 'Название'),
          isNull,
        );
      },
    );

    test(
      '2. Валидатор email и пароля проверяет формат и минимальную длину',
      () {
        expect(AppValidators.email('wrong-email'), isNotNull);
        expect(AppValidators.email('client@bamboo.ru'), isNull);
        expect(AppValidators.password('12345'), isNotNull);
        expect(AppValidators.password('12345678'), isNull);
      },
    );

    test(
      '3. Валидатор артикула и числового диапазона корректно фильтрует ввод',
      () {
        expect(AppValidators.articleCode('d 1'), isNotNull);
        expect(AppValidators.articleCode('D-105'), isNull);
        expect(
          AppValidators.intRange('10', min: 50, max: 5000, fieldName: 'Цена'),
          isNotNull,
        );
        expect(
          AppValidators.intRange('650', min: 50, max: 5000, fieldName: 'Цена'),
          isNull,
        );
      },
    );

    test('4. Разбор модели Dish из неполного JSON не вызывает исключений', () {
      final dish = Dish.fromJson({'id': 'dish_1', 'title': 'Мапо Тофу'});
      expect(dish.id, 'dish_1');
      expect(dish.title, 'Мапо Тофу');
      expect(dish.price, 0);
      expect(dish.ingredientIds, isEmpty);
      expect(dish.isVegetarian, isFalse);
    });

    test(
      '5. Разбор модели ClubMember (связь 1:1 с картой) и расчёт уровня скидки',
      () {
        final member = ClubMember.fromJson({
          'id': 'cm_1',
          'user': 'u_1',
          'cardNumber': 'BF-1001',
          'tier': 'gold',
          'expiresAt': DateTime.now()
              .add(const Duration(days: 30))
              .toIso8601String(),
          'isBlocked': false,
        });
        expect(member.card.cardNumber, 'BF-1001');
        expect(member.card.tier, ClubTier.gold);
        expect(member.card.effectiveDiscountPercent, 10);
      },
    );

    test(
      '6. Расчёт стоимости заказа с клубной картой (10%) и промокодом (200 ₽)',
      () {
        final calc = RestaurantDomainLogic.calculateOrderPrice(
          subtotal: 2000,
          cardDiscountPercent: 10,
          isCardActive: true,
          promoDiscountType: 'fixed',
          promoDiscountValue: 200,
          promoMinOrderAmount: 1000,
          isPromoValid: true,
        );
        expect(calc.loyaltyDiscountAmount, 200);
        expect(calc.promoDiscountAmount, 200);
        expect(calc.finalTotal, 1600);
      },
    );
  });

  group('Модульные тесты разграничения прав доступа по ролям (RBAC)', () {
    test(
      '7. Роль client имеет права клиента и не имеет прав официанта и админа',
      () {
        const user = AppUser(
          id: '1',
          email: 'c@bamboo.ru',
          name: 'Гость',
          phone: '',
          role: UserRole.client,
        );
        expect(user.isClient, isTrue);
        expect(user.isWaiter, isFalse);
        expect(user.isAdmin, isFalse);
      },
    );

    test(
      '8. Роль waiter имеет права официанта, но не имеет прав администратора',
      () {
        const user = AppUser(
          id: '2',
          email: 'w@bamboo.ru',
          name: 'Официант',
          phone: '',
          role: UserRole.waiter,
        );
        expect(user.isClient, isFalse);
        expect(user.isWaiter, isTrue);
        expect(user.isAdmin, isFalse);
      },
    );

    test(
      '9. Роль admin обладает правами администратора и не является клиентом',
      () {
        const user = AppUser(
          id: '3',
          email: 'a@bamboo.ru',
          name: 'Админ',
          phone: '',
          role: UserRole.admin,
        );
        expect(user.isAdmin, isTrue);
        expect(user.isClient, isFalse);
        expect(OrderStatus.fromCode('cooking'), OrderStatus.cooking);
      },
    );
  });

  // =========================================================================
  // 2. ТЕСТЫ ВИДЖЕТОВ (6 проверок состояний экрана, формы и скрытия по ролям)
  // =========================================================================
  group('Тесты виджетов интерфейса', () {
    testWidgets(
      '1. AsyncStateView отображает индикатор загрузки в состоянии isLoading',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: AsyncStateView(
                isLoading: true,
                errorMessage: null,
                isEmpty: false,
                child: Text('Контент'),
              ),
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Загрузка данных...'), findsOneWidget);
        expect(find.text('Контент'), findsNothing);
      },
    );

    testWidgets('2. AsyncStateView отображает экран пустого результата', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AsyncStateView(
              isLoading: false,
              errorMessage: null,
              isEmpty: true,
              emptyTitle: 'Блюда не найдены',
              child: Text('Контент'),
            ),
          ),
        ),
      );

      expect(find.text('Блюда не найдены'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      '3. AsyncStateView отображает ошибку и вызывает коллбэк повтора',
      (tester) async {
        bool retried = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AsyncStateView(
                isLoading: false,
                errorMessage: 'Нет соединения с сервером',
                isEmpty: false,
                onRetry: () => retried = true,
                child: const Text('Контент'),
              ),
            ),
          ),
        );

        expect(find.text('Нет соединения с сервером'), findsOneWidget);
        await tester.tap(find.text('Повторить запрос'));
        await tester.pump();
        expect(retried, isTrue);
      },
    );

    testWidgets(
      '4. Форма входа LoginScreen блокирует отправку при пустых полях',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final authNotifier = AuthNotifier(prefs: prefs);

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthNotifier>.value(
            value: authNotifier,
            child: const MaterialApp(home: LoginScreen()),
          ),
        );

        await tester.tap(find.text('Войти в систему'));
        await tester.pump();

        final expectedEmailError = AppValidators.email('')!;
        final expectedPasswordError = AppValidators.password('')!;

        expect(find.text(expectedEmailError), findsOneWidget);
        expect(find.text(expectedPasswordError), findsOneWidget);
      },
    );

    testWidgets(
      '5. Карточка блюда скрывает кнопки администрирования для роли клиента',
      (tester) async {
        final dish = Dish(
          id: 'd1',
          articleCode: 'SC-01',
          title: 'Курица Гунбао',
          regionId: 'r1',
          chefId: 'c1',
          category: DishCategory.hot,
          spicinessLevel: 3,
          price: 590,
          weightGrams: 320,
          isVegetarian: false,
          description: 'Классическое блюдо',
          ingredientIds: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 400,
                child: DishCard(
                  dish: dish,
                  isClient: true,
                  isAdmin: false,
                  onAddToCart: () {},
                  onEdit: () {},
                  onSoftDelete: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('В корзину'), findsOneWidget);
        expect(find.byTooltip('Редактировать'), findsNothing);
        expect(find.byTooltip('Удалить в корзину'), findsNothing);
      },
    );

    testWidgets(
      '6. Карточка блюда отображает кнопки редактирования и удаления для админа',
      (tester) async {
        final dish = Dish(
          id: 'd1',
          articleCode: 'SC-01',
          title: 'Курица Гунбао',
          regionId: 'r1',
          chefId: 'c1',
          category: DishCategory.hot,
          spicinessLevel: 3,
          price: 590,
          weightGrams: 320,
          isVegetarian: false,
          description: 'Классическое блюдо',
          ingredientIds: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 400,
                child: DishCard(
                  dish: dish,
                  isClient: false,
                  isAdmin: true,
                  onAddToCart: () {},
                  onEdit: () {},
                  onSoftDelete: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('В корзину'), findsNothing);
        expect(find.byTooltip('Редактировать'), findsOneWidget);
        expect(find.byTooltip('Удалить в корзину'), findsOneWidget);
      },
    );
  });
}
