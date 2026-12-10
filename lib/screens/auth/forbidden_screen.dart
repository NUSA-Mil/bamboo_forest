import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../state/auth_notifier.dart';

class ForbiddenScreen extends StatelessWidget {
  final String? attemptedPath;

  const ForbiddenScreen({super.key, this.attemptedPath});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthNotifier>().user;
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.gpp_bad_outlined,
                      size: 64,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Доступ запрещён (403)',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Ваша текущая роль (${user?.role.label ?? 'Гость'}) не имеет прав для просмотра раздела'
                      '${attemptedPath != null && attemptedPath!.isNotEmpty ? ' «$attemptedPath»' : ''}.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.go('/menu'),
                      icon: const Icon(Icons.restaurant_menu),
                      label: const Text('Вернуться в меню'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
