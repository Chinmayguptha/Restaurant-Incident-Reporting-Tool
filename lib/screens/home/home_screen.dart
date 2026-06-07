import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../services/auth_service.dart';
import '../../services/incident_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/stat_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider).valueOrNull;
    final incidentsAsync = ref.watch(incidentsStreamProvider);
    final padding = Responsive.pagePadding(context);
    final columns = Responsive.gridColumns(context);

    return incidentsAsync.when(
      data: (incidents) {
        final recent = incidents.take(6).toList();
        final open = incidents.where((i) => i.status == 'Open').length;
        final critical =
            incidents.where((i) => i.severity == 'Critical').length;

        return SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: Responsive.contentMaxWidth(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, ${user?.displayName ?? 'User'}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ).animate().fadeIn(),
                  const SizedBox(height: 4),
                  Text(
                    'Monitor and report operational incidents across your stores.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final statColumns = columns == 1 ? 1 : (columns == 2 ? 2 : 4);
                      return GridView.count(
                        crossAxisCount: statColumns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: statColumns == 1 ? 2.8 : 2.2,
                        children: [
                          StatCard(
                            title: 'Total Incidents',
                            value: '${incidents.length}',
                            icon: Icons.report_outlined,
                            color: AppTheme.primary,
                          ),
                          StatCard(
                            title: 'Open',
                            value: '$open',
                            icon: Icons.pending_actions,
                            color: AppTheme.statusColor('Open'),
                          ),
                          StatCard(
                            title: 'Critical',
                            value: '$critical',
                            icon: Icons.warning_amber_rounded,
                            color: AppTheme.danger,
                          ),
                          StatCard(
                            title: 'Your Role',
                            value: user?.role.toUpperCase() ?? '—',
                            icon: Icons.badge_outlined,
                            color: AppTheme.secondary,
                            subtitle: '${user?.storeIds.length ?? 0} stores',
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recent Incidents',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go('/dashboard'),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (recent.isEmpty)
                    EmptyState(
                      icon: Icons.check_circle_outline,
                      title: 'No incidents yet',
                      message: 'Report your first operational incident to get started.',
                      action: ElevatedButton.icon(
                        onPressed: () => context.go('/report'),
                        icon: const Icon(Icons.add),
                        label: const Text('Report Incident'),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: columns == 1 ? 1.4 : 1.1,
                      ),
                      itemCount: recent.length,
                      itemBuilder: (context, index) =>
                          IncidentCard(incident: recent[index]),
                    ),
                  const SizedBox(height: 24),
                  _QuickActions(onReport: () => context.go('/report')),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.report_problem, size: 18),
                  label: const Text('Report Incident'),
                  onPressed: onReport,
                ),
                ActionChip(
                  avatar: const Icon(Icons.dashboard, size: 18),
                  label: const Text('Dashboard'),
                  onPressed: () => context.go('/dashboard'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.bar_chart, size: 18),
                  label: const Text('Analytics'),
                  onPressed: () => context.go('/analytics'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Categories: ${AppConstants.categories.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
