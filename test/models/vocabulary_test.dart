import 'package:flutter_test/flutter_test.dart';
import 'package:vocap_app/models/vocabulary.dart';

void main() {
  group('Vocabulary Model Tests', () {
    final DateTime testDate = DateTime(2026, 7, 23, 12, 0, 0);

    test('should instantiate correctly and handle copyWith', () {
      final Vocabulary vocab = Vocabulary(
        id: 'doc_1',
        userId: 'user_123',
        word: 'Apple',
        translation: 'แอปเปิ้ล',
        example: 'An apple a day.',
        isMemorized: false,
        createdAt: testDate,
      );

      expect(vocab.id, 'doc_1');
      expect(vocab.userId, 'user_123');
      expect(vocab.word, 'Apple');
      expect(vocab.translation, 'แอปเปิ้ล');
      expect(vocab.example, 'An apple a day.');
      expect(vocab.isMemorized, isFalse);

      final Vocabulary updated = vocab.copyWith(isMemorized: true);
      expect(updated.isMemorized, isTrue);
      expect(updated.word, 'Apple');
    });

    test('should serialize toMap and deserialize fromMap', () {
      final Vocabulary original = Vocabulary(
        id: 'doc_1',
        userId: 'user_123',
        word: 'Book',
        translation: 'หนังสือ',
        example: 'Read a book.',
        isMemorized: true,
        createdAt: testDate,
      );

      final Map<String, dynamic> map = original.toMap();
      expect(map['user_id'], 'user_123');
      expect(map['word'], 'Book');
      expect(map['translation'], 'หนังสือ');
      expect(map['is_memorized'], isTrue);

      final Vocabulary deserialized = Vocabulary.fromMap(map, id: 'doc_1');
      expect(deserialized.id, 'doc_1');
      expect(deserialized.word, 'Book');
      expect(deserialized.isMemorized, isTrue);
    });

    test('should compare equality properly', () {
      final Vocabulary v1 = Vocabulary(
        id: '1',
        userId: 'u1',
        word: 'Cat',
        translation: 'แมว',
        createdAt: testDate,
      );
      final Vocabulary v2 = Vocabulary(
        id: '1',
        userId: 'u1',
        word: 'Cat',
        translation: 'แมว',
        createdAt: testDate,
      );

      expect(v1, equals(v2));
    });
  });
}
