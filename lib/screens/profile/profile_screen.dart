import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_scope.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = Supabase.instance.client.auth.currentUser;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Личный кабинет')),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Профиль',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _InfoCard(
              icon: Icons.mail,
              title: 'Email',
              value: user?.email ?? '—',
            ),
            const SizedBox(height: 16),
            _InfoCard(
              icon: Icons.light_mode,
              title: 'Тема',
              value: switch (appState.themeMode) {
                ThemeMode.light => 'Светлая',
                ThemeMode.dark => 'Тёмная',
                _ => 'Системная',
              },
              trailing: FilledButton.tonalIcon(
                onPressed: appState.toggleTheme,
                icon: const Icon(Icons.autorenew),
                label: const Text('Сменить тему'),
              ),
            ),
            const SizedBox(height: 16),
            _InfoCard(
              icon: Icons.credit_card,
              title: 'Подписка',
              value: appState.hasSubscription ? 'Активна' : 'Неактивна',
              trailing: FilledButton.icon(
                onPressed: appState.hasSubscription
                    ? null
                    : () {
                        appState.grantSubscription();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Подписка активирована.')),
                        );
                      },
                icon: const Icon(Icons.workspace_premium),
                label: Text(appState.hasSubscription
                    ? 'Уже активна'
                    : 'Получить подписку'),
              ),
            ),
            const SizedBox(height: 16),
            _InfoCard(
              icon: Icons.timelapse,
              title: 'Лимит запросов',
              value: appState.hasSubscription
                  ? 'Без ограничений'
                  : 'Осталось ${appState.remainingRequests}',
              trailing: OutlinedButton.icon(
                onPressed: appState.hasSubscription ? null : appState.resetRequests,
                icon: const Icon(Icons.refresh),
                label: const Text('Обновить лимит'),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Выйти'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.surface,
            theme.colorScheme.surfaceContainerHighest
                .withAlpha((0.6 * 255).round()),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  theme.colorScheme.primary.withAlpha((0.12 * 255).round()),
            ),
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface
                        .withAlpha((0.6 * 255).round()),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          if (trailing != null) const SizedBox(width: 12),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
