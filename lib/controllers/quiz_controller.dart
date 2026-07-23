import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/vocab_repository.dart';
import 'package:vocap_app/state/quiz_state.dart';

/// คอนโทรลเลอร์จัดการระบบทดสอบความจำคำศัพท์ (Flashcard Quiz Screen)
///
/// ทำหน้าที่กรองดึงคำศัพท์เฉพาะที่ "ยังจำไม่ได้" มาแสดงแบบสุ่ม
/// พร้อมควบคุมตรรกะไม่ให้สุ่มคำเดิมซ้ำติดกัน (หากมีตัวเลือกมากกว่า 1 คำ)
/// และจัดการการพลิกดูเฉลยและการอัปเดตสถานะจำได้/ยังจำไม่ได้
class QuizController extends ChangeNotifier {
  final BaseVocabRepository repository;
  final String userId;
  final Random _random;

  QuizState _state = const QuizLoading();
  List<Vocabulary> _unmemorizedList = <Vocabulary>[];
  Vocabulary? _previousVocab;
  StreamSubscription<List<Vocabulary>>? _subscription;

  QuizController({
    required this.repository,
    required this.userId,
    Random? random,
  })  : _random = random ?? Random() {
    _startListening();
  }

  /// สถานะการทดสอบปัจจุบัน (QuizLoading, QuizCompleted, QuizError, QuizActive)
  QuizState get state => _state;

  /// เริ่มติดตามข้อมูลคำศัพท์ที่ยังจำไม่ได้จาก Repository
  void _startListening() {
    _state = const QuizLoading();
    notifyListeners();

    _subscription?.cancel();
    _subscription = repository
        .watchVocabularies(userId: userId, unmemorizedOnly: true)
        .listen(
      (List<Vocabulary> list) {
        _unmemorizedList = list;
        _updateQuizCard();
      },
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'Error fetching quiz cards: $error',
          error: error,
          stackTrace: stackTrace,
          name: 'QuizController',
        );
        _state = const QuizError('ไม่สามารถโหลดข้อมูลคำศัพท์สำหรับทดสอบได้');
        notifyListeners();
      },
    );
  }

  /// สุ่มคำศัพท์ใบถัดไปมาแสดงเป็นการ์ดทดสอบความจำ
  ///
  /// - หากไม่มีคำศัพท์เหลือ จะเปลี่ยนสถานะเป็น [QuizCompleted]
  /// - หากเหลือคำศัพท์ 1 ใบ จะแสดงคำใบเดิม
  /// - หากเหลือคำศัพท์ > 1 ใบ จะไม่สุ่มคำใบเดิมซ้ำติดกันกับ [_previousVocab]
  void _updateQuizCard() {
    if (_unmemorizedList.isEmpty) {
      _previousVocab = null;
      _state = const QuizCompleted();
      notifyListeners();
      return;
    }

    Vocabulary nextVocab;
    if (_unmemorizedList.length == 1) {
      nextVocab = _unmemorizedList.first;
    } else {
      final List<Vocabulary> candidates = _unmemorizedList
          .where((Vocabulary v) => v.id != _previousVocab?.id)
          .toList();
      if (candidates.isEmpty) {
        nextVocab = _unmemorizedList[_random.nextInt(_unmemorizedList.length)];
      } else {
        nextVocab = candidates[_random.nextInt(candidates.length)];
      }
    }

    _previousVocab = nextVocab;
    _state = QuizActive(
      currentVocab: nextVocab,
      isAnswerRevealed: false,
      totalRemaining: _unmemorizedList.length,
    );
    notifyListeners();
  }

  /// พลิกการ์ดเพื่อแสดงเฉลยคำแปลและประโยคตัวอย่าง
  void revealAnswer() {
    final QuizState currentState = _state;
    if (currentState is QuizActive) {
      _state = currentState.copyWith(isAnswerRevealed: true);
      notifyListeners();
    }
  }

  /// บันทึกคำศัพท์ปัจจุบันว่าเป็น "จำได้แล้ว" (`isMemorized = true`) ในฐานข้อมูล
  Future<void> markAsMemorized() async {
    final QuizState currentState = _state;
    if (currentState is! QuizActive) return;

    final Vocabulary vocab = currentState.currentVocab;
    final String? docId = vocab.id;
    if (docId == null) return;

    try {
      await repository.toggleMemorized(docId, true);
    } on Exception catch (e, st) {
      developer.log(
        'Failed to mark vocab as memorized: $e',
        error: e,
        stackTrace: st,
        name: 'QuizController',
      );
      rethrow;
    }
  }

  /// ข้ามไปยังการ์ดถัดไปโดยไม่เปลี่ยนสถานะการจำคำศัพท์ปัจจุบัน ("ยังจำไม่ได้")
  void nextCardNotMemorized() {
    _updateQuizCard();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
