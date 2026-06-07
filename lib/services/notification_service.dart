import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_provider.dart';
import '../models/app_user.dart';
import '../models/notification_model.dart';

class NotificationService {
  NotificationService(this._client);

  final SupabaseClient _client;

  Future<void> notifyManagersOfNewIncident({
    required String incidentId,
    required String incidentTitle,
    required String storeName,
    required String severity,
    String? excludeUserId,
  }) async {
    final managers = await _client
        .from('profiles')
        .select('id')
        .inFilter('role', ['manager', 'admin']);

    final notifications = (managers as List)
        .where((m) => m['id'] != excludeUserId)
        .map((m) => {
              'user_id': m['id'],
              'title': 'New $severity incident',
              'body': '$incidentTitle at $storeName',
              'incident_id': incidentId,
              'is_read': false,
            })
        .toList();

    if (notifications.isNotEmpty) {
      await _client.from('notifications').insert(notifications);
    }
  }

  Future<void> notifyStatusChange({
    required String incidentId,
    required String reporterId,
    required String title,
    required String newStatus,
  }) async {
    await _client.from('notifications').insert({
      'user_id': reporterId,
      'title': 'Incident status updated',
      'body': '"$title" is now $newStatus',
      'incident_id': incidentId,
      'is_read': false,
    });
  }

  Stream<List<AppNotification>> watchForUser(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((rows) {
          final list = rows.map(AppNotification.fromJson).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list.take(50).toList();
        });
  }

  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  Future<void> markAllAsRead(String userId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(supabaseClientProvider));
});

final notificationsStreamProvider =
    StreamProvider.family<List<AppNotification>, AppUser?>((ref, user) {
  if (user == null) return Stream.value([]);
  return ref.watch(notificationServiceProvider).watchForUser(user.uid);
});

final unreadCountProvider = Provider.family<int, AppUser?>((ref, user) {
  final notifications = ref.watch(notificationsStreamProvider(user));
  return notifications.when(
    data: (list) => list.where((n) => !n.isRead).length,
    loading: () => 0,
    error: (_, __) => 0,
  );
});
