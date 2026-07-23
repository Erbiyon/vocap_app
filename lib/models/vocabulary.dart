import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// โมเดลข้อมูลรายการคำศัพท์ภาษาต่างประเทศ (Immutable Data Object)
///
/// เก็บข้อมูลคำศัพท์, คำแปล, ประโยคตัวอย่าง, สถานะการจำ และข้อมูลเวลาสร้าง
/// ใช้สำหรับทั้งข้อมูลในแอป และแปลงสลับกับข้อมูลบน Firebase Cloud Firestore
@immutable
class Vocabulary {
  /// รหัส Document ID บน Firestore (null หากเป็นคำศัพท์ใหม่ที่ยังไม่ได้บันทึก)
  final String? id;

  /// รหัส UID ของผู้ใช้ที่เป็นเจ้าของคำศัพท์
  final String userId;

  /// คำศัพท์ภาษาต่างประเทศ
  final String word;

  /// คำแปลภาษาไทย
  final String translation;

  /// ประโยคตัวอย่างการใช้งาน (ไม่บังคับกรอก)
  final String example;

  /// สถานะการจำ (`true` = จำได้แล้ว, `false` = ยังจำไม่ได้)
  final bool isMemorized;

  /// วันเวลาที่บันทึกข้อมูลคำศัพท์
  final DateTime createdAt;

  const Vocabulary({
    this.id,
    required this.userId,
    required this.word,
    required this.translation,
    this.example = '',
    this.isMemorized = false,
    required this.createdAt,
  });

  /// คัดลอกอินสแตนซ์ Vocabulary เดิมพร้อมปรับเปลี่ยนค่าบางฟิลด์
  Vocabulary copyWith({
    String? id,
    String? userId,
    String? word,
    String? translation,
    String? example,
    bool? isMemorized,
    DateTime? createdAt,
  }) {
    return Vocabulary(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      word: word ?? this.word,
      translation: translation ?? this.translation,
      example: example ?? this.example,
      isMemorized: isMemorized ?? this.isMemorized,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// แปลงวัตถุ Vocabulary เป็น Map เพื่อนำไปจัดเก็บบน Firestore
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'user_id': userId,
      'word': word,
      'translation': translation,
      'example': example,
      'is_memorized': isMemorized,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  /// สร้างวัตถุ Vocabulary จากข้อมูลเอกสาร DocumentSnapshot บน Firestore
  factory Vocabulary.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    
    // แปลงข้อมูล timestamp ซึ่งอาจอยู่ในรูป Timestamp หรือ String
    final dynamic rawCreatedAt = data['created_at'];
    DateTime parsedDate;
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedDate = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return Vocabulary(
      id: doc.id,
      userId: data['user_id'] as String? ?? '',
      word: data['word'] as String? ?? '',
      translation: data['translation'] as String? ?? '',
      example: data['example'] as String? ?? '',
      isMemorized: data['is_memorized'] as bool? ?? false,
      createdAt: parsedDate,
    );
  }

  /// สร้างวัตถุ Vocabulary จาก Map สำหรับใช้ใน Local Storage หรือ Testing
  factory Vocabulary.fromMap(Map<String, dynamic> map, {String? id}) {
    final dynamic rawCreatedAt = map['created_at'];
    DateTime parsedDate;
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedDate = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    } else {
      parsedDate = DateTime.now();
    }

    return Vocabulary(
      id: id,
      userId: map['user_id'] as String? ?? '',
      word: map['word'] as String? ?? '',
      translation: map['translation'] as String? ?? '',
      example: map['example'] as String? ?? '',
      isMemorized: map['is_memorized'] as bool? ?? false,
      createdAt: parsedDate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Vocabulary &&
        other.id == id &&
        other.userId == userId &&
        other.word == word &&
        other.translation == translation &&
        other.example == example &&
        other.isMemorized == isMemorized &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      userId,
      word,
      translation,
      example,
      isMemorized,
      createdAt,
    );
  }
}
