import 'dart:async';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/vocab_repository.dart';

/// บริการคลังข้อมูลคำศัพท์จำลองในหน่วยความจำ (In-Memory Local Repository)
///
/// ใช้เป็นระบบสำรอง (Fallback Mode) เมื่อไม่ได้เชื่อมต่อ Firebase
/// เพื่อให้ผู้ใช้ทดลองใช้งานฟีเจอร์ต่างๆ ของแอปพลิเคชันได้ทันทีโดยไม่ติดขัด
class InMemoryVocabRepository implements BaseVocabRepository {
  final List<Vocabulary> _storage = <Vocabulary>[];
  final StreamController<List<Vocabulary>> _streamController =
      StreamController<List<Vocabulary>>.broadcast();

  InMemoryVocabRepository() {
    _populateInitialData();
  }

  /// เติมข้อมูลคำศัพท์ตัวอย่างสำหรับการทดสอบ
  void _populateInitialData() {
    final DateTime now = DateTime.now();
    _storage.addAll(<Vocabulary>[
      Vocabulary(
        id: 'demo_1',
        userId: 'demo_user',
        word: 'Vocabulary',
        translation: 'คำศัพท์',
        example: 'Learning new vocabulary every day is fun.',
        isMemorized: false,
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      Vocabulary(
        id: 'demo_2',
        userId: 'demo_user',
        word: 'Flashcard',
        translation: 'การ์ดคำศัพท์',
        example: 'Use flashcards for quick revision.',
        isMemorized: false,
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      Vocabulary(
        id: 'demo_3',
        userId: 'demo_user',
        word: 'Repository',
        translation: 'คลังเก็บข้อมูล',
        example: 'The repository manages data access.',
        isMemorized: true,
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
    ]);
  }

  /// ส่งการแจ้งเตือนอัปเดตข้อมูลไปยัง Stream listener ทั้งหมด
  void _notify() {
    _streamController.add(List<Vocabulary>.from(_storage));
  }

  @override
  Stream<List<Vocabulary>> watchVocabularies({
    required String userId,
    bool unmemorizedOnly = false,
    int limit = 100,
  }) {
    // 1. ส่งข้อมูลชุดปัจจุบันผ่าน Timer.run เพื่อให้ผู้ฟังได้รับข้อมูลทันทีที่เริ่มติดตาม
    Timer.run(() {
      _notifyList(unmemorizedOnly, limit);
    });

    // 2. แปลง Stream ข้อมูลจำลองโดยกรองและเรียงลำดับจากล่าสุดไปเก่าสุด
    return _streamController.stream.map((List<Vocabulary> list) {
      Iterable<Vocabulary> filtered = list;
      if (unmemorizedOnly) {
        filtered = filtered.where((Vocabulary v) => !v.isMemorized);
      }
      final List<Vocabulary> sorted = filtered.toList()
        ..sort((Vocabulary a, Vocabulary b) => b.createdAt.compareTo(a.createdAt));
      return sorted.take(limit).toList();
    });
  }

  void _notifyList(bool unmemorizedOnly, int limit) {
    Iterable<Vocabulary> filtered = _storage;
    if (unmemorizedOnly) {
      filtered = filtered.where((Vocabulary v) => !v.isMemorized);
    }
    final List<Vocabulary> sorted = filtered.toList()
      ..sort((Vocabulary a, Vocabulary b) => b.createdAt.compareTo(a.createdAt));
    _streamController.add(sorted.take(limit).toList());
  }

  @override
  Future<String> addVocab(Vocabulary vocab) async {
    final String newId = 'demo_${DateTime.now().millisecondsSinceEpoch}';
    final Vocabulary item = vocab.copyWith(id: newId);
    _storage.insert(0, item);
    _notify();
    return newId;
  }

  @override
  Future<void> updateVocab(Vocabulary vocab) async {
    final int index = _storage.indexWhere((Vocabulary v) => v.id == vocab.id);
    if (index != -1) {
      _storage[index] = vocab;
      _notify();
    }
  }

  @override
  Future<void> toggleMemorized(String docId, bool isMemorized) async {
    final int index = _storage.indexWhere((Vocabulary v) => v.id == docId);
    if (index != -1) {
      _storage[index] = _storage[index].copyWith(isMemorized: isMemorized);
      _notify();
    }
  }

  @override
  Future<void> deleteVocab(String docId) async {
    _storage.removeWhere((Vocabulary v) => v.id == docId);
    _notify();
  }
}
