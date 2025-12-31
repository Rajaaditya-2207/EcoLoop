import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/scan_result.dart';

/// Gemini 2.5 Flash Vision Service for waste classification
class GeminiVisionService {
  late final GenerativeModel _model;

  // API Key from .env file (G2: No hardcoded keys)
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  GeminiVisionService() {
    if (_apiKey.isEmpty) {
      throw Exception(
        'GEMINI_API_KEY not found in .env file. '
        'Please add GEMINI_API_KEY=your_key to .env file',
      );
    }

    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.4,
        maxOutputTokens: 1024,
        responseMimeType: 'application/json',
      ),
    );
  }

  /// Analyze waste image and return classification
  Future<ScanResult> analyzeWasteImage(Uint8List imageBytes) async {
    try {
      final randomSeed = DateTime.now().millisecondsSinceEpoch;
      const prompt = '''
Analyze this campus waste image. Detect UP TO 3 recyclable items ONLY.
Categorize each: Plastic, Paper, Metal, Glass, E-Waste, Organic, or Other.

CRITICAL VALIDATION RULES:
1. The image MUST show a LIVE action with:
   - A visible HAND in the frame
   - A DUSTBIN/waste bin visible
   - The gesture should look like THROWING waste into the bin
2. If the above conditions are NOT met, return: {"error": "INVALID_IMAGE_NOT_LIVE_ACTION"}
3. If NO recyclable waste detected, return: {"error": "NON_WASTE_DETECTED"}
4. MAXIMUM 3 items per scan - count only the most significant items
5. Points: Plastic=10, Paper=5, Metal=15, Glass=12, E-Waste=25, Organic=3, Other=1

Campus bin system:
- Blue bins: Plastic and metal waste
- Green bins: Paper and general recyclable waste

IMPORTANT - Generate UNIQUE content:
- fun_fact: Generate a UNIQUE, interesting environmental fact specifically about the recycled materials in THIS image. Be creative and vary the facts - no two users should get the same fact. Include surprising statistics, historical context, or environmental impact specific to these materials.
- campus_tip: Generate a UNIQUE, actionable recycling tip relevant to these specific materials on a college campus. Make it practical and varied.

Return ONLY valid JSON:
{
  "items": [{"item": string, "material": string, "points": int}],
  "total_points": int,
  "item_count": int,
  "fun_fact": string,
  "campus_tip": string
}
''';

      final response = await _model.generateContent([
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ]);

      final text = response.text;
      if (text == null || text.isEmpty) {
        return ScanResult.error('No response from AI. Please try again.');
      }

      // Parse JSON response
      try {
        final json = jsonDecode(text) as Map<String, dynamic>;
        return ScanResult.fromJson(json);
      } catch (e) {
        // Try to extract JSON from response if wrapped in markdown
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
        if (jsonMatch != null) {
          final json = jsonDecode(jsonMatch.group(0)!) as Map<String, dynamic>;
          return ScanResult.fromJson(json);
        }
        return ScanResult.error(
          'Failed to parse AI response. Please try again.',
        );
      }
    } on GenerativeAIException catch (e) {
      return ScanResult.error('AI Error: ${e.message}');
    } catch (e) {
      return ScanResult.error('Unexpected error: $e');
    }
  }

  /// Check if service is configured
  static bool get isConfigured => _apiKey.isNotEmpty;
}
