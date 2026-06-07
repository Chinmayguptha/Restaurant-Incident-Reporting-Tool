import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_provider.dart';

/// Keeps a Supabase session available so forms work without manual login.
class SessionService {
  SessionService(this._client);

  final SupabaseClient _client;

  bool get hasSession => _client.auth.currentSession != null;

  Future<void> ensureSession() async {
    if (hasSession) return;

    try {
      await _client.auth.signInAnonymously();
      debugPrint('Anonymous session started');
      return;
    } catch (e) {
      debugPrint('Anonymous sign-in unavailable: $e');
    }

    // Fallback demo account (create once in Supabase Auth if needed)
    try {
      await _client.auth.signInWithPassword(
        email: 'demo@incidenthub.local',
        password: 'demo123456',
      );
      debugPrint('Demo account session started');
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('invalid')) {
        try {
          await _client.auth.signUp(
            email: 'demo@incidenthub.local',
            password: 'demo123456',
            data: {'display_name': 'Demo User', 'role': 'staff'},
          );
          await _client.auth.signInWithPassword(
            email: 'demo@incidenthub.local',
            password: 'demo123456',
          );
          debugPrint('Demo account created and signed in');
        } catch (signUpError) {
          debugPrint('Demo account setup failed: $signUpError');
          rethrow;
        }
      } else {
        rethrow;
      }
    }
  }

  User? get currentUser => _client.auth.currentUser;
}

final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService(ref.watch(supabaseClientProvider));
});
