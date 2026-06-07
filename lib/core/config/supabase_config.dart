class SupabaseConfig {
  static const urlDefine = 'SUPABASE_URL';
  static const anonKeyDefine = 'SUPABASE_ANON_KEY';

  static String get url =>
      const String.fromEnvironment(urlDefine, defaultValue: '');

  static String get anonKey =>
      const String.fromEnvironment(anonKeyDefine, defaultValue: '');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
