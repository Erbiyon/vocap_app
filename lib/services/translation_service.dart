import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;

/// อินเทอร์เฟซสำหรับบริการแปลภาษา (Translation Service)
abstract class BaseTranslationService {
  /// แปลคำศัพท์ภาษาต่างประเทศ [word] เป็นคำแปลภาษาไทย
  /// คืนค่าเป็นรายการคำแปลหลักและคำแปลทางเลือก (Alternative Translations)
  Future<List<String>> translateToThai(String word);
}

/// บริการแปลภาษาผ่าน Google Translate API (Free Endpoint)
class GoogleTranslationService implements BaseTranslationService {
  final http.Client _client;

  GoogleTranslationService({http.Client? client})
      : _client = client ?? http.Client();

  @override
  Future<List<String>> translateToThai(String word) async {
    final String cleanWord = word.trim();
    if (cleanWord.isEmpty) return <String>[];

    final Uri uri = Uri.parse(
      'https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=th&dt=t&dt=bd&q=${Uri.encodeComponent(cleanWord)}',
    );

    try {
      final http.Response response = await _client.get(uri);

      if (response.statusCode == 200) {
        final dynamic rawData = jsonDecode(utf8.decode(response.bodyBytes));
        final Set<String> suggestions = <String>{};

        if (rawData is List && rawData.isNotEmpty) {
          // 1. ดึงคำแปลหลักภาษาไทย (Primary Translation)
          final dynamic mainPart = rawData[0];
          if (mainPart is List && mainPart.isNotEmpty) {
            final dynamic firstSub = mainPart[0];
            if (firstSub is List && firstSub.isNotEmpty) {
              final String? primary = firstSub[0] as String?;
              if (primary != null && primary.trim().isNotEmpty) {
                suggestions.add(primary.trim());
              }
            }
          }

          // 2. ดึงคำแปลทางเลือกตามประเภทของคำ (Part of Speech Dictionary Breakdown)
          if (rawData.length > 1 && rawData[1] is List) {
            final List<dynamic> dictList = rawData[1] as List<dynamic>;
            for (final dynamic posEntry in dictList) {
              if (posEntry is List && posEntry.length > 1 && posEntry[1] is List) {
                final List<dynamic> terms = posEntry[1] as List<dynamic>;
                for (final dynamic term in terms) {
                  if (term is String && term.trim().isNotEmpty) {
                    suggestions.add(term.trim());
                  }
                }
              }
            }
          }
        }

        return suggestions.toList();
      } else {
        developer.log(
          'Google Translate HTTP ${response.statusCode}: ${response.body}',
          name: 'GoogleTranslationService',
        );
        return <String>[];
      }
    } on Exception catch (e) {
      developer.log(
        'Exception translating word "$word": $e',
        error: e,
        name: 'GoogleTranslationService',
      );
      return <String>[];
    }
  }
}
