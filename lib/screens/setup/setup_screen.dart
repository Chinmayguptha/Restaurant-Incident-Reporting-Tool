import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.cloud_queue, size: 48, color: AppTheme.primary),
                      const SizedBox(height: 16),
                      Text(
                        '${AppConstants.appName} — Free Setup (Supabase)',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '100% free — no credit card required.',
                        style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 20),
                      const _Step(number: '1', text: 'Create free account at supabase.com'),
                      const _Step(number: '2', text: 'New Project → wait ~2 min'),
                      const _Step(number: '3', text: 'SQL Editor → paste supabase/schema.sql → Run'),
                      const _Step(number: '4', text: 'Authentication → Providers → enable Email (disable confirm email)'),
                      const _Step(number: '5', text: 'Storage → New bucket "incident-images" → Public'),
                      const _Step(number: '6', text: 'Project Settings → API → copy URL and anon key'),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const SelectableText(
                          'flutter run -d chrome ^\n'
                          '  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co ^\n'
                          '  --dart-define=SUPABASE_ANON_KEY=your_anon_key',
                          style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppTheme.primary,
            child: Text(number, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
