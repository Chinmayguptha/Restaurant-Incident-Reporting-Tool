import 'package:supabase_flutter/supabase_flutter.dart';

String friendlyErrorMessage(Object error) {
  if (error is PostgrestException) {
    final code = error.code;
    final message = error.message.toLowerCase();

    if (code == '42501' || message.contains('row-level security')) {
      return 'Permission denied. Make sure you are signed in and assigned to this store.';
    }
    if (code == '23503' || message.contains('foreign key')) {
      return 'Invalid store or user reference. Please refresh and try again.';
    }
    if (code == '23505') {
      return 'This record already exists.';
    }
    if (message.contains('jwt') || message.contains('auth')) {
      return 'Session expired. Please sign in again.';
    }
    return error.message;
  }

  if (error is AuthException) {
    return error.message;
  }

  if (error is StorageException) {
    return 'Image upload failed: ${error.message}. The incident may still be saved without photos.';
  }

  final text = error.toString();
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'Cannot reach the server. Check your internet connection and Supabase URL.';
  }

  return text.replaceFirst('Exception: ', '');
}
