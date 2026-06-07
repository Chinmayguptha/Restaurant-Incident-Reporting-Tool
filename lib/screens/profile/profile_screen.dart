import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/responsive.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider).valueOrNull;
    final storesAsync = ref.watch(storesProvider);

    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: Responsive.contentMaxWidth(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        child: Text(
                          (user?.displayName.isNotEmpty == true
                                  ? user!.displayName[0]
                                  : '?')
                              .toUpperCase(),
                          style: const TextStyle(fontSize: 32),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        user?.displayName ?? '—',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(user?.email ?? '', style: TextStyle(color: Colors.grey.shade600)),
                      const SizedBox(height: 8),
                      Chip(label: Text(user?.role.toUpperCase() ?? 'STAFF')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assigned Stores',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 12),
                      storesAsync.when(
                        data: (stores) {
                          final assigned = user?.isAdmin == true
                              ? stores
                              : stores
                                  .where((s) => user?.canAccessStore(s.id) ?? false)
                                  .toList();
                          if (assigned.isEmpty) {
                            return const Text('No stores assigned');
                          }
                          return Column(
                            children: assigned
                                .map((s) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(Icons.store),
                                      title: Text(s.name),
                                      subtitle: Text('${s.address}, ${s.city}'),
                                    ))
                                .toList(),
                          );
                        },
                        loading: () => const CircularProgressIndicator(),
                        error: (e, _) => Text('Error: $e'),
                      ),
                    ],
                  ),
                ),
              ),
              if (user?.isAdmin == true) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.store),
                    title: const Text('Manage Stores'),
                    subtitle: const Text('Add or deactivate store locations'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/stores'),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
