import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/app_user.dart';
import '../state/auth_notifier.dart';
import '../state/cart_notifier.dart';

class _NavDestination {
  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;

  const _NavDestination({
    required this.route,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });
}

class AppShell extends StatelessWidget {
  final String currentLocation;
  final Widget child;

  const AppShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  List<_NavDestination> _buildDestinations(AppUser user, int cartCount) {
    final items = <_NavDestination>[
      const _NavDestination(
        route: '/menu',
        label: 'Меню ресторана',
        icon: Icons.restaurant_menu_outlined,
        selectedIcon: Icons.restaurant_menu,
      ),
    ];

    if (user.isClient) {
      items.addAll([
        _NavDestination(
          route: '/checkout',
          label: 'Корзина заказа',
          icon: Icons.shopping_bag_outlined,
          selectedIcon: Icons.shopping_bag,
          badgeCount: cartCount,
        ),
        const _NavDestination(
          route: '/my-orders',
          label: 'Мои заказы',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
        ),
        const _NavDestination(
          route: '/booking',
          label: 'Бронь столика',
          icon: Icons.table_restaurant_outlined,
          selectedIcon: Icons.table_restaurant,
        ),
        const _NavDestination(
          route: '/loyalty',
          label: 'Клубная карта',
          icon: Icons.card_membership_outlined,
          selectedIcon: Icons.card_membership,
        ),
      ]);
    } else if (user.isWaiter) {
      items.addAll([
        const _NavDestination(
          route: '/waiter',
          label: 'Терминал зала',
          icon: Icons.point_of_sale_outlined,
          selectedIcon: Icons.point_of_sale,
        ),
        const _NavDestination(
          route: '/booking',
          label: 'Брони зала',
          icon: Icons.table_restaurant_outlined,
          selectedIcon: Icons.table_restaurant,
        ),
      ]);
    } else if (user.isAdmin) {
      items.addAll([
        const _NavDestination(
          route: '/admin/references',
          label: 'Справочники',
          icon: Icons.category_outlined,
          selectedIcon: Icons.category,
        ),
        const _NavDestination(
          route: '/admin/analytics',
          label: 'Отчёт и аналитика',
          icon: Icons.analytics_outlined,
          selectedIcon: Icons.analytics,
        ),
        const _NavDestination(
          route: '/admin/trash',
          label: 'Корзина удалённых',
          icon: Icons.delete_sweep_outlined,
          selectedIcon: Icons.delete_sweep,
        ),
        const _NavDestination(
          route: '/waiter',
          label: 'Заказы зала',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
        ),
        const _NavDestination(
          route: '/booking',
          label: 'Бронирования',
          icon: Icons.table_restaurant_outlined,
          selectedIcon: Icons.table_restaurant,
        ),
      ]);
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final cartCount = context.watch<CartNotifier>().totalItemsCount;
    final user = auth.user;

    if (user == null) {
      return Scaffold(body: child);
    }

    final destinations = _buildDestinations(user, cartCount);
    int selectedIndex = destinations.indexWhere(
      (d) => currentLocation.startsWith(d.route),
    );
    if (selectedIndex < 0) selectedIndex = 0;

    final isDesktop = MediaQuery.sizeOf(context).width >= 840;
    final theme = Theme.of(context);

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: MediaQuery.sizeOf(context).width >= 1120,
              selectedIndex: selectedIndex,
              onDestinationSelected: (idx) =>
                  context.go(destinations[idx].route),
              leading: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 8,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.ramen_dining,
                      size: 32,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Бамбуковый лес',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Chip(
                      label: Text(
                        user.role.label,
                        style: theme.textTheme.labelSmall,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: IconButton(
                      tooltip: 'Выйти из аккаунта (${user.name})',
                      onPressed: () async {
                        await auth.logout();
                        if (context.mounted) context.go('/login');
                      },
                      icon: const Icon(Icons.logout),
                    ),
                  ),
                ),
              ),
              destinations: destinations.map((d) {
                return NavigationRailDestination(
                  icon: d.badgeCount > 0
                      ? Badge(
                          label: Text('${d.badgeCount}'),
                          child: Icon(d.icon),
                        )
                      : Icon(d.icon),
                  selectedIcon: d.badgeCount > 0
                      ? Badge(
                          label: Text('${d.badgeCount}'),
                          child: Icon(d.selectedIcon),
                        )
                      : Icon(d.selectedIcon),
                  label: Text(d.label),
                );
              }).toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Мобильный вид (360px+)
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бамбуковый лес'),
        actions: [
          if (user.isClient)
            IconButton(
              tooltip: 'Корзина заказа',
              onPressed: () => context.go('/checkout'),
              icon: cartCount > 0
                  ? Badge(
                      label: Text('$cartCount'),
                      child: const Icon(Icons.shopping_bag_outlined),
                    )
                  : const Icon(Icons.shopping_bag_outlined),
            ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                ),
                accountName: Text(
                  user.name,
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                accountEmail: Text(
                  '${user.email} •${user.role.label}',
                  style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  child: const Icon(Icons.ramen_dining),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: destinations.length,
                  itemBuilder: (context, index) {
                    final dest = destinations[index];
                    return ListTile(
                      selected: index == selectedIndex,
                      leading: Icon(
                        index == selectedIndex ? dest.selectedIcon : dest.icon,
                      ),
                      title: Text(dest.label),
                      trailing: dest.badgeCount > 0
                          ? CircleAvatar(
                              radius: 11,
                              child: Text(
                                '${dest.badgeCount}',
                                style: const TextStyle(fontSize: 11),
                              ),
                            )
                          : null,
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(dest.route);
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Выйти из системы'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await auth.logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          ),
        ),
      ),
      body: child,
    );
  }
}
