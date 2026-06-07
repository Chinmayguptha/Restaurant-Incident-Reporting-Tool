import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/supabase/supabase_provider.dart';

class StorageService {
  StorageService(this._client);

  final SupabaseClient _client;
  final _uuid = const Uuid();
  static const _bucket = 'incident-images';

  Future<String> uploadIncidentImage({
    required Uint8List bytes,
    required String fileName,
    required String incidentId,
  }) async {
    final ext = fileName.contains('.') ? fileName.split('.').last : 'jpg';
    final path = '$incidentId/${_uuid.v4()}.$ext';

    await _client.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _contentType(ext)),
        );

    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  String _contentType(String ext) {
    return switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(ref.watch(supabaseClientProvider));
});
