import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vocap_app/controllers/vocab_form_controller.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/ai_service.dart';
import 'package:vocap_app/services/translation_service.dart';
import 'package:vocap_app/services/vocab_repository.dart';

class FakeAiService implements BaseAiService {
  @override
  Future<String> generateExampleSentence({
    required String word,
    String? translation,
    String? apiKey,
  }) async {
    return 'Sample sentence. (ประโยคตัวอย่าง)';
  }
}

class FakeVocabRepo implements BaseVocabRepository {
  @override
  Future<String> addVocab(Vocabulary vocab) async => 'id_1';
  @override
  Future<void> deleteVocab(String docId) async {}
  @override
  Future<void> toggleMemorized(String docId, bool isMemorized) async {}
  @override
  Future<void> updateVocab(Vocabulary vocab) async {}
  @override
  Stream<List<Vocabulary>> watchVocabularies({
    required String userId,
    bool unmemorizedOnly = false,
    int limit = 100,
  }) =>
      const Stream<List<Vocabulary>>.empty();
}

void main() {
  group('GoogleTranslationService & Controller Tests', () {
    test('should parse Google Translate response correctly', () async {
      final MockClient client = MockClient((http.Request request) async {
        final List<dynamic> responseBody = <dynamic>[
          <dynamic>[
            <dynamic>['คำศัพท์', 'vocabulary', null, null, 1],
          ],
          <dynamic>[
            <dynamic>[
              'noun',
              <dynamic>['คำศัพท์', 'ประมวลคำศัพท์', 'ภาษาสัญลักษณ์'],
            ],
          ],
        ];
        return http.Response(
          jsonEncode(responseBody),
          200,
          headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
        );
      });

      final GoogleTranslationService service = GoogleTranslationService(client: client);
      final List<String> result = await service.translateToThai('vocabulary');

      expect(result, contains('คำศัพท์'));
      expect(result, contains('ประมวลคำศัพท์'));
    });

    test('VocabFormController fetchTranslationSuggestions updates state', () async {
      final MockClient client = MockClient((http.Request request) async {
        final List<dynamic> responseBody = <dynamic>[
          <dynamic>[
            <dynamic>['แอปเปิ้ล', 'apple', null, null, 1],
          ],
        ];
        return http.Response(
          jsonEncode(responseBody),
          200,
          headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
        );
      });

      final GoogleTranslationService service = GoogleTranslationService(client: client);
      final VocabFormController controller = VocabFormController(
        repository: FakeVocabRepo(),
        userId: 'u1',
        aiService: FakeAiService(),
        translationService: service,
      );

      controller.onWordChanged('apple');
      await controller.fetchTranslationSuggestions();

      expect(controller.translationSuggestions, contains('แอปเปิ้ล'));
      expect(controller.translation, equals('แอปเปิ้ล'));
    });
  });
}
