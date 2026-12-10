import 'package:go_router/go_router.dart';
import '../screens/admin/analytics_report_screen.dart';
import '../screens/admin/references_screen.dart';
import '../screens/admin/trash_bin_screen.dart';
import '../screens/auth/forbidden_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/client/booking_screen.dart';
import '../screens/client/checkout_screen.dart';
import '../screens/client/loyalty_profile_screen.dart';
import '../screens/client/my_orders_screen.dart';
import '../screens/menu/dish_form_screen.dart';
import '../screens/menu/dish_list_screen.dart';
import '../screens/waiter/waiter_terminal_screen.dart';
import '../state/auth_notifier.dart';
import '../widgets/app_shell.dart';

GoRouter buildAppRouter(AuthNotifier authNotifier) {
  return GoRouter(
    initialLocation: '/menu',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isAuth = authNotifier.isAuthenticated;
      final user = authNotifier.user;
      final path = state.uri.path;

      final isPublicAuthRoute = path == '/login' || path == '/register';

      if (!isAuth && !isPublicAuthRoute) {
        return '/login';
      }

      if (isAuth && isPublicAuthRoute) {
        return '/menu';
      }

      if (isAuth && user != null) {
        // Маршруты только для клиента
        final clientOnly =
            path == '/checkout' || path == '/my-orders' || path == '/loyalty';
        if (clientOnly && !user.isClient) {
          return '/forbidden?from=${Uri.encodeComponent(path)}';
        }

        // Маршруты только для администратора
        final adminOnly =
            path.startsWith('/admin') ||
            path == '/menu/new' ||
            path.startsWith('/menu/edit/');
        if (adminOnly && !user.isAdmin) {
          return '/forbidden?from=${Uri.encodeComponent(path)}';
        }

        // Терминал официанта (доступен официанту и администратору)
        if (path == '/waiter' && !(user.isWaiter || user.isAdmin)) {
          return '/forbidden?from=${Uri.encodeComponent(path)}';
        }
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forbidden',
        builder: (context, state) =>
            ForbiddenScreen(attemptedPath: state.uri.queryParameters['from']),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentLocation: state.uri.toString(), child: child),
        routes: [
          GoRoute(
            path: '/menu',
            builder: (context, state) =>
                DishListScreen(initialQueryParams: state.uri.queryParameters),
          ),
          GoRoute(
            path: '/menu/new',
            builder: (context, state) => const DishFormScreen(),
          ),
          GoRoute(
            path: '/menu/edit/:id',
            builder: (context, state) =>
                DishFormScreen(dishId: state.pathParameters['id']),
          ),
          GoRoute(
            path: '/checkout',
            builder: (context, state) => const CheckoutScreen(),
          ),
          GoRoute(
            path: '/my-orders',
            builder: (context, state) => const MyOrdersScreen(),
          ),
          GoRoute(
            path: '/booking',
            builder: (context, state) => const BookingScreen(),
          ),
          GoRoute(
            path: '/loyalty',
            builder: (context, state) => const LoyaltyProfileScreen(),
          ),
          GoRoute(
            path: '/waiter',
            builder: (context, state) => const WaiterTerminalScreen(),
          ),
          GoRoute(
            path: '/admin/references',
            builder: (context, state) => const ReferencesScreen(),
          ),
          GoRoute(
            path: '/admin/trash',
            builder: (context, state) => const TrashBinScreen(),
          ),
          GoRoute(
            path: '/admin/analytics',
            builder: (context, state) => const AnalyticsReportScreen(),
          ),
        ],
      ),
    ],
  );
}
