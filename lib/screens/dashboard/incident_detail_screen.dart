import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/incident.dart';
import '../../services/auth_service.dart';
import '../../services/incident_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_chip.dart';

final incidentDetailProvider =
    FutureProvider.family<Incident?, String>((ref, id) {
  return ref.read(incidentServiceProvider).getIncident(id);
});

class IncidentDetailScreen extends ConsumerWidget {
  const IncidentDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incidentAsync = ref.watch(incidentDetailProvider(id));
    final user = ref.watch(currentAppUserProvider).valueOrNull;
    final dateFormat = DateFormat('EEEE, MMM d, yyyy • h:mm a');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
        ),
        title: const Text('Incident Details'),
        actions: [
          if (user?.isAdmin == true)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref),
            ),
        ],
      ),
      body: incidentAsync.when(
        data: (incident) {
          if (incident == null) {
            return const Center(child: Text('Incident not found'));
          }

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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            incident.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        SeverityBadge(severity: incident.severity),
                      ],
                    ),
                    const SizedBox(height: 12),
                    StatusChip(status: incident.status),
                    const SizedBox(height: 24),
                    _DetailSection(
                      title: 'Description',
                      child: Text(incident.description),
                    ),
                    const SizedBox(height: 16),
                    _InfoGrid(incident: incident, dateFormat: dateFormat),
                    if (incident.aiSummary != null) ...[
                      const SizedBox(height: 16),
                      _DetailSection(
                        title: 'AI Summary',
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.auto_awesome,
                                  size: 20, color: AppTheme.primary),
                              const SizedBox(width: 12),
                              Expanded(child: Text(incident.aiSummary!)),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (incident.imageUrls.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _DetailSection(
                        title: 'Attachments',
                        child: SizedBox(
                          height: 120,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: incident.imageUrls.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (context, i) => ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: incident.imageUrls[i],
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  color: Colors.grey.shade200,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (user?.canUpdateStatus() == true) ...[
                      const SizedBox(height: 24),
                      _DetailSection(
                        title: 'Update Status',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppConstants.statuses.map((status) {
                            final selected = incident.status == status;
                            return FilterChip(
                              label: Text(status),
                              selected: selected,
                              onSelected: selected
                                  ? null
                                  : (_) => _updateStatus(
                                        context,
                                        ref,
                                        incident,
                                        status,
                                      ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    Incident incident,
    String status,
  ) async {
    try {
      await ref.read(incidentServiceProvider).updateStatus(incident.id, status);
      await ref.read(notificationServiceProvider).notifyStatusChange(
            incidentId: incident.id,
            reporterId: incident.reportedBy,
            title: incident.title,
            newStatus: status,
          );
      ref.invalidate(incidentDetailProvider(id));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status updated to $status')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete incident?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(incidentServiceProvider).deleteIncident(id);
    if (context.mounted) context.go('/dashboard');
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.incident, required this.dateFormat});

  final Incident incident;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final items = [
      _InfoItem('Category', incident.category, Icons.category_outlined),
      _InfoItem('Store', incident.storeName, Icons.store_outlined),
      _InfoItem('Occurred', dateFormat.format(incident.occurredAt), Icons.schedule),
      _InfoItem('Reported by', incident.reportedByName, Icons.person_outline),
      _InfoItem('Created', dateFormat.format(incident.createdAt), Icons.add_circle_outline),
      _InfoItem('Last updated', dateFormat.format(incident.updatedAt), Icons.update),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth > 500 ? 2 : 1;
            return GridView.count(
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: crossAxisCount == 1 ? 4 : 3,
              children: items
                  .map((item) => Row(
                        children: [
                          Icon(item.icon, size: 20, color: Colors.grey.shade600),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                Text(
                                  item.value,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ))
                  .toList(),
            );
          },
        ),
      ),
    );
  }
}

class _InfoItem {
  _InfoItem(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;
}
