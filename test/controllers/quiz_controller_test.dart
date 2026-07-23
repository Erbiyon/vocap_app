import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocap_app/controllers/quiz_controller.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/vocab_repository.dart';
import 'package:vocap_app/state/quiz_state.dart';

class FakeVocabRepository implements BaseVocabRepository {
  final StreamController<List<Vocabulary>> _controller =
      StreamController<List<Vocabulary>>.broadcast();
  List<Vocabulary> _items = <Vocabulary>[];

  void emit(List<Vocabulary> items) {
    _items = items;
    _controller.add(items);
  }

  @override
  Stream<List<Vocabulary>> watchVocabularies({
    required String userId,
    bool unmemorizedOnly = false,
    int limit = 100,
  }) {
    return _controller.stream;
  }

  @override
  Future<String> addVocab(Vocabulary vocab) async => 'id_1';

  @override
  Future<void> deleteVocab(String docId) async {}

  @override
  Future<void> toggleMemorized(String docId, bool isMemorized) async {
    _items = _items.map((Vocabulary v) {
      if (v.id == docId) {
        return v.copyWith(isMemorized: isMemorized);
      }
      return v;
    }).toList();
    _controller.add(
      _items.where((Vocabulary v) => !v.isMemorized).toList(),
    );
  }

  @override
  Future<void> updateVocab(Vocabulary vocab) async {}
}

void main() {
  group('QuizController Tests', () {
    late FakeVocabRepository fakeRepo;
    final DateTime now = DateTime.now();

    setUp(() {
      fakeRepo = FakeVocabRepository();
    });

    test('transitions to QuizCompleted when 0 unmemorized words exist', () async {
      final QuizController controller = QuizController(
        repository: fakeRepo,
        userId: 'u1',
      );

      expect(controller.state, isA<QuizLoading>());

      fakeRepo.emit(<Vocabulary>[]);
      await pumpEventQueue();

      expect(controller.state, isA<QuizCompleted>());
      controller.dispose();
    });

    test('transitions to QuizActive when unmemorized words exist', () async {
      final QuizController controller = QuizController(
        repository: fakeRepo,
        userId: 'u1',
      );

      final Vocabulary v1 = Vocabulary(
        id: '1',
        userId: 'u1',
        word: 'Sun',
        translation: 'พระอาทิตย์',
        createdAt: now,
      );

      fakeRepo.emit(<Vocabulary>[v1]);
      await pumpEventQueue();

      expect(controller.state, isA<QuizActive>());
      final QuizActive active = controller.state as QuizActive;
      expect(active.currentVocab.word, 'Sun');
      expect(active.isAnswerRevealed, isFalse);

      controller.revealAnswer();
      expect((controller.state as QuizActive).isAnswerRevealed, isTrue);

      controller.dispose();
    });

    test('marking word as memorized updates status', () async {
      final QuizController controller = QuizController(
        repository: fakeRepo,
        userId: 'u1',
      );

      final Vocabulary v1 = Vocabulary(
        id: '1',
        userId: 'u1',
        word: 'Star',
        translation: 'ดาว',
        createdAt: now,
      );

      fakeRepo.emit(<Vocabulary>[v1]);
      await pumpEventQueue();

      expect(controller.state, isA<QuizActive>());

      await controller.markAsMemorized();
      await pumpEventQueue();

      expect(controller.state, isA<QuizCompleted>());
      controller.dispose();
    });
  });
}
