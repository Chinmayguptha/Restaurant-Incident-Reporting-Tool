import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_provider.dart';
import '../models/app_user.dart';
import '../models/incident.dart';
import 'auth_service.dart';

class IncidentFilters {
  const IncidentFilters({
    this.category,
    this.severity,
    this.status,
    this.storeId,
    this.searchQuery = '',
  });

  final String? category;
  final String? severity;
  final String? status;
  final String? storeId;
  final String searchQuery;

  IncidentFilters copyWith({
    String? category,
    String? severity,
    String? status,
    String? storeId,
    String? searchQuery,
    bool clearCategory = false,
    bool clearSeverity = false,
    bool clearStatus = false,
    bool clearStore = false,
  }) {
    return IncidentFilters(
      category: clearCategory ? null : (category ?? this.category),
      severity: clearSeverity ? null : (severity ?? this.severity),
      status: clearStatus ? null : (status ?? this.status),
      storeId: clearStore ? null : (storeId ?? this.storeId),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class IncidentService {
  IncidentService(this._client);

  final SupabaseClient _client;

  String _buildSearchTerms(Incident incident) {
    return '${incident.title} ${incident.description} ${incident.storeName} ${incident.category}'
        .toLowerCase();
  }

  List<Incident> _applyFilters(
    List<Incident> incidents,
    AppUser? user,
    IncidentFilters filters,
  ) {
    var result = incidents;

    if (user != null && !user.isAdmin && user.storeIds.isNotEmpty) {
      result = result.where((i) => user.canAccessStore(i.storeId)).toList();
    }
    if (filters.category != null) {
      result = result.where((i) => i.category == filters.category).toList();
    }
    if (filters.severity != null) {
      result = result.where((i) => i.severity == filters.severity).toList();
    }
    if (filters.status != null) {
      result = result.where((i) => i.status == filters.status).toList();
    }
    if (filters.storeId != null) {
      result = result.where((i) => i.storeId == filters.storeId).toList();
    }

    final search = filters.searchQuery.trim().toLowerCase();
    if (search.isNotEmpty) {
      result = result
          .where((i) =>
              i.searchTerms.contains(search) ||
              i.title.toLowerCase().contains(search) ||
              i.description.toLowerCase().contains(search))
          .toList();
    }

    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<String> createIncident(Incident incident) async {
    final data = incident.toJson()
      ..['search_terms'] = _buildSearchTerms(incident);

    final row = await _client
        .from('incidents')
        .insert(data)
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> updateImageUrls(String id, List<String> urls) async {
    await _client.from('incidents').update({
      'image_urls': urls,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> updateStatus(String id, String status) async {
    await _client.from('incidents').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> deleteIncident(String id) async {
    await _client.from('incidents').delete().eq('id', id);
  }

  Future<Incident?> getIncident(String id) async {
    final data = await _client
        .from('incidents')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return Incident.fromJson(data);
  }

  Stream<List<Incident>> watchIncidents({
    required AppUser? user,
    IncidentFilters filters = const IncidentFilters(),
  }) {
    return _client.from('incidents').stream(primaryKey: ['id']).map((rows) {
      final incidents = rows.map(Incident.fromJson).toList();
      return _applyFilters(incidents, user, filters);
    });
  }

  Future<List<Incident>> getAllForAnalytics({required AppUser? user}) async {
    final rows = await _client
        .from('incidents')
        .select()
        .order('created_at', ascending: true);
    var incidents = (rows as List).map((r) => Incident.fromJson(r)).toList();
    if (user != null && !user.isAdmin && user.storeIds.isNotEmpty) {
      incidents =
          incidents.where((i) => user.canAccessStore(i.storeId)).toList();
    }
    return incidents;
  }
}

final incidentServiceProvider = Provider<IncidentService>((ref) {
  return IncidentService(ref.watch(supabaseClientProvider));
});

final incidentFiltersProvider =
    StateProvider<IncidentFilters>((ref) => const IncidentFilters());

final incidentsStreamProvider = StreamProvider<List<Incident>>((ref) {
  final user = ref.watch(currentAppUserProvider).valueOrNull;
  final filters = ref.watch(incidentFiltersProvider);
  return ref.watch(incidentServiceProvider).watchIncidents(
        user: user,
        filters: filters,
      );
});
