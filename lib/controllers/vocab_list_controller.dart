import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/vocab_repository.dart';
import 'package:vocap_app/state/vocab_list_state.dart';

/// คอนโทรลเลอร์จัดการสถานะหน้าคลังคำศัพท์ (Vocab List Screen)
///
/// ทำหน้าที่ติดตาม Real-time Stream จาก Repository, จัดการตัวกรองสถานะคำศัพท์
/// และประสานงานคำสั่งสลับสถานะจำได้/ยังจำไม่ได้ รวมถึงคำสั่งลบคำศัพท์
class VocabListController extends ChangeNotifier {
  final BaseVocabRepository repository;
  final String userId;

  VocabListState _state = const VocabListInitial();
  bool _unmemorizedOnly = false;
  StreamSubscription<List<Vocabulary>>? _subscription;

  VocabListController({
    required this.repository,
    required this.userId,
  }) {
    _startListening();
  }

  /// สถานะการแสดงผล UI ปัจจุบัน (Initial, Loading, Loaded, Empty, Error)
  VocabListState get state => _state;

  /// สถานะตัวกรอง (true = แสดงเฉพาะที่ยังจำไม่ได้, false = แสดงคำศัพท์ทั้งหมด)
  bool get unmemorizedOnly => _unmemorizedOnly;

  /// เริ่มต้นการติดตาม Real-time Stream ข้อมูลคำศัพท์จาก Repository
  void _startListening() {
    _state = const VocabListLoading();
    notifyListeners();

    _subscription?.cancel();
    _subscription = repository
        .watchVocabularies(userId: userId, unmemorizedOnly: _unmemorizedOnly)
        .listen(
      (List<Vocabulary> vocabularies) {
        if (vocabularies.isEmpty) {
          _state = VocabListEmpty(isFiltered: _unmemorizedOnly);
        } else {
          _state = VocabListLoaded(
            vocabularies: vocabularies,
            isFiltered: _unmemorizedOnly,
          );
        }
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'Error listening to vocabularies: $error',
          error: error,
          stackTrace: stackTrace,
          name: 'VocabListController',
        );
        _state = const VocabListError('ไม่สามารถโหลดข้อมูลคำศัพท์ได้ กรุณาลองใหม่อีกครั้ง');
        notifyListeners();
      },
    );
  }

  /// สลับการเปิด/ปิด ตัวกรองแสดงเฉพาะคำศัพท์ที่ยังจำไม่ได้
  void toggleUnmemorizedFilter() {
    _unmemorizedOnly = !_unmemorizedOnly;
    _startListening();
  }

  /// รีโหลดและเริ่มติดตาม Stream ใหม่กรณีเกิดข้อผิดพลาด
  void refresh() {
    _startListening();
  }

  /// สลับสถานะการจำคำศัพท์ (`isMemorized`) ของคำศัพท์ [vocab]
  Future<void> toggleMemorizedStatus(Vocabulary vocab) async {
    final String? docId = vocab.id;
    if (docId == null) return;
    try {
      await repository.toggleMemorized(docId, !vocab.isMemorized);
    } on Exception catch (e, st) {
      developer.log(
        'Failed to toggle memorized status: $e',
        error: e,
        stackTrace: st,
        name: 'VocabListController',
      );
      rethrow;
    }
  }

  /// ดำเนินการลบคำศัพท์ออกจากคลังข้อมูลตาม [docId]
  Future<void> deleteVocab(String docId) async {
    try {
      await repository.deleteVocab(docId);
    } on Exception catch (e, st) {
      developer.log(
        'Failed to delete vocab docId $docId: $e',
        error: e,
        stackTrace: st,
        name: 'VocabListController',
      );
      rethrow;
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
