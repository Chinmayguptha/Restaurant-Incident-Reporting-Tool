import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_provider.dart';
import '../models/store.dart';

class StoreService {
  StoreService(this._client);

  final SupabaseClient _client;

  Future<List<Store>> fetchStores() async {
    try {
      final rows = await _client
          .from('stores')
          .select()
          .eq('is_active', true)
          .order('name');
      return (rows as List).map((r) => Store.fromJson(r)).toList();
    } catch (e) {
      debugPrint('Stores fetch failed: $e');
      return [];
    }
  }

  Future<String?> getDefaultStoreId() async {
    try {
      final row = await _client
          .from('stores')
          .select('id')
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();
      return row?['id'] as String?;
    } catch (e) {
      debugPrint('Default store fetch failed: $e');
      return null;
    }
  }

  Future<String> createStore({
    required String name,
    required String address,
    required String city,
  }) async {
    final row = await _client
        .from('stores')
        .insert({
          'name': name,
          'address': address,
          'city': city,
          'is_active': true,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> deactivateStore(String id) async {
    await _client.from('stores').update({'is_active': false}).eq('id', id);
  }
}

final storeServiceProvider = Provider<StoreService>((ref) {
  return StoreService(ref.watch(supabaseClientProvider));
});

final storesProvider = FutureProvider<List<Store>>((ref) {
  return ref.watch(storeServiceProvider).fetchStores();
});
