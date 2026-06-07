import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../core/constants/app_constants.dart';

class AiAnalysisResult {
  const AiAnalysisResult({
    required this.summary,
    required this.suggestedCategory,
    required this.suggestedSeverity,
    required this.reasoning,
  });

  final String summary;
  final String suggestedCategory;
  final String suggestedSeverity;
  final String reasoning;
}

class AiService {
  AiService();

  String? get _apiKey {
    const key = String.fromEnvironment(AppConstants.geminiApiKeyDefine);
    if (key.isNotEmpty) return key;
    return null;
  }

  bool get isAvailable => _apiKey != null && _apiKey!.isNotEmpty;

  Future<AiAnalysisResult?> analyzeIncident({
    required String title,
    required String description,
    String? currentCategory,
    String? currentSeverity,
  }) async {
    final apiKey = _apiKey;
    if (apiKey == null) return null;

    final model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
    );

    final prompt = '''
You are an assistant for a restaurant incident reporting system.
Analyze this incident and respond ONLY with valid JSON (no markdown):
{
  "summary": "2-3 sentence professional summary",
  "suggestedCategory": one of ${AppConstants.categories},
  "suggestedSeverity": one of ${AppConstants.severities},
  "reasoning": "brief explanation for severity/category"
}

Incident Title: $title
Description: $description
Current Category: ${currentCategory ?? 'not set'}
Current Severity: ${currentSeverity ?? 'not set'}
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim();
      if (text == null || text.isEmpty) return null;

      var jsonStr = text;
      if (jsonStr.startsWith('```')) {
        jsonStr = jsonStr.replaceAll(RegExp(r'^```json?\n?'), '');
        jsonStr = jsonStr.replaceAll('```', '').trim();
      }

      final parsed = json.decode(jsonStr) as Map<String, dynamic>;
      return AiAnalysisResult(
        summary: parsed['summary'] as String? ?? '',
        suggestedCategory: parsed['suggestedCategory'] as String? ?? 'Other',
        suggestedSeverity: parsed['suggestedSeverity'] as String? ?? 'Medium',
        reasoning: parsed['reasoning'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

final aiServiceProvider = Provider<AiService>((ref) => AiService());
