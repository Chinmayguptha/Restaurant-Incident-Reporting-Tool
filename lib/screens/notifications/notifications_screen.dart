import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../core/utils/responsive.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/empty_state.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider).valueOrNull;
    final notificationsAsync = ref.watch(notificationsStreamProvider(user));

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
                children: [
                  Expanded(
                    child: Text(
                      'Notifications',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (user != null)
                    TextButton(
                      onPressed: () => ref
                          .read(notificationServiceProvider)
                          .markAllAsRead(user.uid),
                      child: const Text('Mark all read'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'In-app alerts for new incidents and status updates.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              notificationsAsync.when(
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return const EmptyState(
                      icon: Icons.notifications_none,
                      title: 'No notifications',
                      message: 'You\'ll be notified when incidents are reported or updated.',
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: notifications.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final n = notifications[index];
                      return Card(
                        color: n.isRead ? null : Colors.blue.shade50,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: n.isRead
                                ? Colors.grey.shade200
                                : Colors.blue.shade100,
                            child: Icon(
                              n.title.contains('status')
                                  ? Icons.update
                                  : Icons.report,
                              color: n.isRead
                                  ? Colors.grey.shade600
                                  : Colors.blue.shade700,
                            ),
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.normal : FontWeight.w700,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.body),
                              const SizedBox(height: 4),
                              Text(
                                timeago.format(n.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          onTap: () async {
                            if (!n.isRead) {
                              await ref
                                  .read(notificationServiceProvider)
                                  .markAsRead(n.id);
                            }
                            if (n.incidentId.isNotEmpty && context.mounted) {
                              context.push('/incidents/${n.incidentId}');
                            }
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
