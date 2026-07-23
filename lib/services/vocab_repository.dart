import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vocap_app/models/vocabulary.dart';

/// อินเทอร์เฟซสำหรับคลังจัดเก็บและจัดการข้อมูลคำศัพท์ (Vocabulary Repository)
abstract class BaseVocabRepository {
  /// ติดตามรายการคำศัพท์ของผู้ใช้แบบ Real-time Stream
  ///
  /// สามารถกรองเฉพาะคำศัพท์ที่ยังจำไม่ได้ด้วย [unmemorizedOnly]
  /// และจำกัดจำนวนรายการที่โหลดด้วย [limit] (ค่าเริ่มต้น 100 รายการ)
  Stream<List<Vocabulary>> watchVocabularies({
    required String userId,
    bool unmemorizedOnly = false,
    int limit = 100,
  });

  /// เพิ่มคำศัพท์ใหม่ลงในคลังข้อมูล
  /// คืนค่าเป็น document ID ของรายการที่สร้างใหม่
  Future<String> addVocab(Vocabulary vocab);

  /// แก้ไขข้อมูลคำศัพท์เดิมในคลังข้อมูล
  Future<void> updateVocab(Vocabulary vocab);

  /// เปลี่ยนสถานะการจำคำศัพท์ (`true` = จำได้แล้ว, `false` = ยังจำไม่ได้)
  Future<void> toggleMemorized(String docId, bool isMemorized);

  /// ลบรายการคำศัพท์ออกจากคลังข้อมูลตาม [docId]
  Future<void> deleteVocab(String docId);
}

/// บริการคลังข้อมูลคำศัพท์ที่เชื่อมต่อกับ Firebase Cloud Firestore
class VocabRepository implements BaseVocabRepository {
  final FirebaseFirestore _firestore;

  VocabRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('vocabularies');

  @override
  Stream<List<Vocabulary>> watchVocabularies({
    required String userId,
    bool unmemorizedOnly = false,
    int limit = 100,
  }) {
    try {
      // คิวรีเฉพาะ user_id (เพื่อใช้ประโยชน์จาก Single-field auto index บน Firestore)
      final Query<Map<String, dynamic>> query = _collection.where(
        'user_id',
        isEqualTo: userId,
      );

      return query.snapshots().map((QuerySnapshot<Map<String, dynamic>> snapshot) {
        // 1. แปลงแต่ละ document snapshot ให้เป็นวัตถุ Vocabulary
        Iterable<Vocabulary> list = snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                Vocabulary.fromFirestore(doc));

        // 2. กรองเฉพาะคำศัพท์ที่ยังจำไม่ได้ถ้า unmemorizedOnly เป็น true
        if (unmemorizedOnly) {
          list = list.where((Vocabulary v) => !v.isMemorized);
        }

        // 3. เรียงลำดับจากเวลาที่สร้างล่าสุดไปเก่าสุดในระดับ Client (ป้องกันปัญหา missing composite index)
        final List<Vocabulary> sorted = list.toList()
          ..sort((Vocabulary a, Vocabulary b) => b.createdAt.compareTo(a.createdAt));

        return sorted.take(limit).toList();
      });
    } on FirebaseException catch (e) {
      developer.log(
        'FirebaseException in watchVocabularies: ${e.message}',
        error: e,
        name: 'VocabRepository',
      );
      return Stream<List<Vocabulary>>.error(e);
    } on Exception catch (e) {
      developer.log(
        'Exception in watchVocabularies: $e',
        error: e,
        name: 'VocabRepository',
      );
      return Stream<List<Vocabulary>>.error(e);
    }
  }

  @override
  Future<String> addVocab(Vocabulary vocab) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          await _collection.add(vocab.toMap());
      return ref.id;
    } on FirebaseException catch (e) {
      developer.log(
        'FirebaseException in addVocab: [${e.code}] ${e.message}',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    } on Exception catch (e) {
      developer.log(
        'Exception in addVocab: $e',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    }
  }

  @override
  Future<void> updateVocab(Vocabulary vocab) async {
    final String? docId = vocab.id;
    if (docId == null || docId.isEmpty) {
      throw ArgumentError('Cannot update vocabulary without a valid id');
    }
    try {
      await _collection.doc(docId).update(vocab.toMap());
    } on FirebaseException catch (e) {
      developer.log(
        'FirebaseException in updateVocab: [${e.code}] ${e.message}',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    } on Exception catch (e) {
      developer.log(
        'Exception in updateVocab: $e',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    }
  }

  @override
  Future<void> toggleMemorized(String docId, bool isMemorized) async {
    if (docId.isEmpty) {
      throw ArgumentError('Cannot toggle status without a valid id');
    }
    try {
      await _collection.doc(docId).update(<String, dynamic>{
        'is_memorized': isMemorized,
      });
    } on FirebaseException catch (e) {
      developer.log(
        'FirebaseException in toggleMemorized: [${e.code}] ${e.message}',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    } on Exception catch (e) {
      developer.log(
        'Exception in toggleMemorized: $e',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteVocab(String docId) async {
    if (docId.isEmpty) {
      throw ArgumentError('Cannot delete vocabulary without a valid id');
    }
    try {
      await _collection.doc(docId).delete();
    } on FirebaseException catch (e) {
      developer.log(
        'FirebaseException in deleteVocab: [${e.code}] ${e.message}',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    } on Exception catch (e) {
      developer.log(
        'Exception in deleteVocab: $e',
        error: e,
        name: 'VocabRepository',
      );
      rethrow;
    }
  }
}
