import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_provider.dart';
import '../models/app_user.dart';

class AuthService {
  AuthService(this._client);

  final SupabaseClient _client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Future<AppUser?> getCurrentAppUser() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (data == null) return _buildFallbackUser(user);
      return AppUser.fromJson(data);
    } on PostgrestException catch (error) {
      debugPrint('Profile fetch failed: $error');
      return _buildFallbackUser(user);
    }
  }

  AppUser _buildFallbackUser(User user) {
    final metadata = user.userMetadata ?? <String, dynamic>{};
    final rawStoreIds = metadata['store_ids'];
    final List<String> storeIds = [];
    if (rawStoreIds is List) {
      storeIds.addAll(rawStoreIds.map((e) => e.toString()));
    } else if (rawStoreIds != null) {
      storeIds.add(rawStoreIds.toString());
    }

    final displayName = metadata['display_name']?.toString().trim() ??
        user.email?.split('@').first ??
        '';
    final role = metadata['role']?.toString() ?? 'staff';

    return AppUser(
      uid: user.id,
      email: user.email ?? '',
      displayName: displayName,
      role: role,
      storeIds: storeIds,
      createdAt: DateTime.now(),
    );
  }

  Stream<AppUser?> watchCurrentAppUser() {
    final user = currentUser;
    if (user == null) return Stream.value(null);

    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', user.id)
        .handleError((error, stackTrace) {
          debugPrint('Profile stream error: $error');
        }, test: (error) => error is PostgrestException)
        .map((rows) =>
            rows.isEmpty ? _buildFallbackUser(user) : AppUser.fromJson(rows.first));
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign in failed');
    }

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (data == null) {
        return _buildFallbackUser(user);
      }
      return AppUser.fromJson(data);
    } on PostgrestException catch (error) {
      debugPrint('Profile load failed at sign in: $error');
      return _buildFallbackUser(user);
    }
  }

  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
    required List<String> storeIds,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'display_name': displayName.trim(),
        'role': role,
        'store_ids': storeIds,
      },
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Registration failed');
    }

    final profile = {
      'id': user.id,
      'email': email.trim(),
      'display_name': displayName.trim(),
      'role': role,
      'store_ids': storeIds,
    };

    try {
      await _client.from('profiles').upsert(profile);
    } on PostgrestException catch (error) {
      debugPrint('Profile creation failed: $error');
    }

    return AppUser(
      uid: user.id,
      email: email.trim(),
      displayName: displayName.trim(),
      role: role,
      storeIds: storeIds,
      createdAt: DateTime.now(),
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> updateProfile({
    required String uid,
    String? displayName,
    List<String>? storeIds,
  }) async {
    final updates = <String, dynamic>{};
    if (displayName != null) updates['display_name'] = displayName;
    if (storeIds != null) updates['store_ids'] = storeIds;
    if (updates.isNotEmpty) {
      await _client.from('profiles').update(updates).eq('id', uid);
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(supabaseClientProvider));
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentAppUserProvider = StreamProvider<AppUser?>((ref) {
  final authState = ref.watch(authStateProvider);

  if (authState.isLoading) {
    return const Stream.empty();
  }

  if (authState.hasError) {
    return Stream.error(authState.error!, authState.stackTrace);
  }

  final session = authState.valueOrNull?.session;
  if (session == null) {
    return Stream.value(null);
  }

  return ref.watch(authServiceProvider).watchCurrentAppUser();
});
