import 'package:flutter_test/flutter_test.dart';
import 'package:vocap_app/controllers/vocab_form_controller.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/ai_service.dart';
import 'package:vocap_app/services/vocab_repository.dart';

class FakeAiService implements BaseAiService {
  bool shouldThrow = false;
  String mockResponse = 'Perseverance is key to success. (ความพยายามเป็นสิ่งสำคัญสู่ความสำเร็จ)';

  @override
  Future<String> generateExampleSentence({
    required String word,
    String? translation,
    String? apiKey,
  }) async {
    if (shouldThrow) {
      throw Exception('กรุณาระบุ Groq API Key');
    }
    return mockResponse;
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
  group('AiService & VocabFormController AI Tests', () {
    late FakeAiService fakeAiService;
    late FakeVocabRepo fakeRepo;

    setUp(() {
      fakeAiService = FakeAiService();
      fakeRepo = FakeVocabRepo();
    });

    test('should fail AI generation if word is empty', () async {
      final VocabFormController controller = VocabFormController(
        repository: fakeRepo,
        userId: 'u1',
        aiService: fakeAiService,
      );

      final bool success = await controller.generateAiExample();
      expect(success, isFalse);
      expect(controller.lastError, contains('กรุณากรอกคำศัพท์ก่อน'));
    });

    test('should generate AI example sentence successfully', () async {
      final VocabFormController controller = VocabFormController(
        repository: fakeRepo,
        userId: 'u1',
        aiService: fakeAiService,
      );

      controller.onWordChanged('Perseverance');
      controller.onTranslationChanged('ความพยายาม');

      final bool success = await controller.generateAiExample();
      expect(success, isTrue);
      expect(controller.example, contains('Perseverance is key to success'));
    });

    test('should catch AI exception and update lastError', () async {
      fakeAiService.shouldThrow = true;

      final VocabFormController controller = VocabFormController(
        repository: fakeRepo,
        userId: 'u1',
        aiService: fakeAiService,
      );

      controller.onWordChanged('Perseverance');

      final bool success = await controller.generateAiExample();
      expect(success, isFalse);
      expect(controller.lastError, contains('Groq API Key'));
    });
  });
}
