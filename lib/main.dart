import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api_client.dart';
import 'core/router.dart';
import 'repositories/auth_repository.dart';
import 'repositories/club_repository.dart';
import 'repositories/menu_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/reservation_repository.dart';
import 'state/admin_notifier.dart';
import 'state/auth_notifier.dart';
import 'state/cart_notifier.dart';
import 'state/dish_list_notifier.dart';
import 'state/reservation_notifier.dart';
import 'state/waiter_orders_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  final prefs = await SharedPreferences.getInstance();
  final authNotifier = AuthNotifier(prefs: prefs);

  final apiClient = ApiClient(
    getToken: () => authNotifier.token,
    refreshToken: () => authNotifier.tryRefreshToken(),
    onSessionExpired: () => authNotifier.logout(),
  );

  final authRepository = AuthRepository(dio: apiClient.dio);
  final clubRepository = ClubRepository(dio: apiClient.dio);
  final menuRepository = MenuRepository(dio: apiClient.dio);
  final reservationRepository = ReservationRepository(dio: apiClient.dio);
  final orderRepository = OrderRepository(dio: apiClient.dio);

  authNotifier.attachRepositories(
    authRepository: authRepository,
    clubRepository: clubRepository,
  );

  await authNotifier.restoreSession();

  final router = buildAppRouter(authNotifier);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthNotifier>.value(value: authNotifier),
        ChangeNotifierProvider<DishListNotifier>(
          create: (_) => DishListNotifier(menuRepository: menuRepository),
        ),
        ChangeNotifierProvider<CartNotifier>(
          create: (_) => CartNotifier(orderRepository: orderRepository),
        ),
        ChangeNotifierProvider<ReservationNotifier>(
          create: (_) => ReservationNotifier(
            reservationRepository: reservationRepository,
            orderRepository: orderRepository,
          ),
        ),
        ChangeNotifierProvider<WaiterOrdersNotifier>(
          create: (_) => WaiterOrdersNotifier(
            orderRepository: orderRepository,
            reservationRepository: reservationRepository,
            menuRepository: menuRepository,
          ),
        ),
        ChangeNotifierProvider<AdminNotifier>(
          create: (_) => AdminNotifier(
            menuRepository: menuRepository,
            reservationRepository: reservationRepository,
            orderRepository: orderRepository,
            clubRepository: clubRepository,
          ),
        ),
      ],
      child: BambooForestApp(routerConfig: router),
    ),
  );
}

class BambooForestApp extends StatelessWidget {
  final RouterConfig<Object> routerConfig;

  const BambooForestApp({super.key, required this.routerConfig});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Бамбуковый лес — ИС ресторана',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E6F40),
        brightness: Brightness.light,
      ),
      routerConfig: routerConfig,
    );
  }
}
