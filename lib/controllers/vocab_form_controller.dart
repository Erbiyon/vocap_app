import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/ai_service.dart';
import 'package:vocap_app/services/translation_service.dart';
import 'package:vocap_app/services/vocab_repository.dart';

/// คอนโทรลเลอร์จัดการสถานะหน้าฟอร์มเพิ่ม/แก้ไขคำศัพท์ (Vocab Form Screen)
///
/// ทำหน้าที่ควบคุมข้อมูลใน TextField, ตรวจสอบ Validation inline,
/// ดึงคำแปลภาษาไทยจาก Google Translate, สร้างประโยคตัวอย่างด้วย Groq AI
/// และทำการบันทึกข้อมูลคำศัพท์ลงคลังข้อมูล
class VocabFormController extends ChangeNotifier {
  final BaseVocabRepository repository;
  final BaseAiService aiService;
  final BaseTranslationService translationService;
  final String userId;
  final Vocabulary? editingVocab;

  String _word = '';
  String _translation = '';
  String _example = '';
  
  bool _isSaving = false;
  bool _isGeneratingAi = false;
  bool _isFetchingTranslations = false;
  bool _hasTouchedWord = false;
  bool _hasTouchedTranslation = false;
  String? _lastError;
  String? _userApiKey;
  List<String> _translationSuggestions = <String>[];

  VocabFormController({
    required this.repository,
    required this.userId,
    BaseAiService? aiService,
    BaseTranslationService? translationService,
    this.editingVocab,
  })  : aiService = aiService ?? GroqAiService(),
        translationService = translationService ?? GoogleTranslationService() {
    if (editingVocab != null) {
      _word = editingVocab!.word;
      _translation = editingVocab!.translation;
      _example = editingVocab!.example;
    }
  }

  String get word => _word;
  String get translation => _translation;
  String get example => _example;
  bool get isSaving => _isSaving;
  bool get isGeneratingAi => _isGeneratingAi;
  bool get isFetchingTranslations => _isFetchingTranslations;
  bool get isEditing => editingVocab != null;
  String? get lastError => _lastError;
  String? get userApiKey => _userApiKey;
  List<String> get translationSuggestions => _translationSuggestions;

  /// ตั้งค่า API Key ที่ป้อนโดยผู้ใช้งาน
  void setUserApiKey(String key) {
    _userApiKey = key;
    notifyListeners();
  }

  /// ข้อความความผิดพลาด inline สำหรับช่องป้อนคำศัพท์ (คืนค่า null หากข้อมูลถูกต้อง)
  String? get wordError {
    if (!_hasTouchedWord && _word.isEmpty) return null;
    if (_word.trim().isEmpty) return 'กรุณากรอกคำศัพท์';
    return null;
  }

  /// ข้อความความผิดพลาด inline สำหรับช่องป้อนคำแปล (คืนค่า null หากข้อมูลถูกต้อง)
  String? get translationError {
    if (!_hasTouchedTranslation && _translation.isEmpty) return null;
    if (_translation.trim().isEmpty) return 'กรุณากรอกคำแปล';
    return null;
  }

  /// ตรวจสอบว่าฟอร์มมีข้อมูลครบถ้วนพร้อมสำหรับบันทึกหรือไม่ (คำศัพท์และคำแปลต้องไม่ว่างเปล่า)
  bool get isValid => _word.trim().isNotEmpty && _translation.trim().isNotEmpty;

  void onWordChanged(String value) {
    _word = value;
    _hasTouchedWord = true;
    _lastError = null;
    notifyListeners();
  }

  void onTranslationChanged(String value) {
    _translation = value;
    _hasTouchedTranslation = true;
    _lastError = null;
    notifyListeners();
  }

  void onExampleChanged(String value) {
    _example = value;
    _lastError = null;
    notifyListeners();
  }

  /// เลือกคำแปลจากรายการตัวเลือกคำแปลภาษาไทย (Translation Suggestions)
  void selectTranslation(String suggestion) {
    _translation = suggestion;
    _hasTouchedTranslation = true;
    notifyListeners();
  }

  /// ดึงตัวเลือกคำแปลภาษาไทยสำหรับคำศัพท์จาก Google Translate API
  Future<void> fetchTranslationSuggestions([String? customWord]) async {
    final String targetWord = (customWord ?? _word).trim();
    if (targetWord.isEmpty) {
      _translationSuggestions = <String>[];
      notifyListeners();
      return;
    }

    _isFetchingTranslations = true;
    notifyListeners();

    try {
      final List<String> results = await translationService.translateToThai(targetWord);
      _translationSuggestions = results;

      // เติมคำแปลให้อัตโนมัติหากช่องคำแปลยังว่างอยู่
      if (_translation.trim().isEmpty && results.isNotEmpty) {
        _translation = results.first;
      }
    } on Exception catch (e, st) {
      developer.log(
        'Failed to fetch translations: $e',
        error: e,
        stackTrace: st,
        name: 'VocabFormController',
      );
    } finally {
      _isFetchingTranslations = false;
      notifyListeners();
    }
  }

  /// เรียกใช้งาน AI ในการสร้างประโยคตัวอย่างภาษาอังกฤษพร้อมคำแปลภาษาไทย
  Future<bool> generateAiExample() async {
    if (_word.trim().isEmpty) {
      _hasTouchedWord = true;
      _lastError = 'กรุณากรอกคำศัพท์ก่อนให้ AI ช่วยแต่งประโยค';
      notifyListeners();
      return false;
    }

    _isGeneratingAi = true;
    _lastError = null;
    notifyListeners();

    try {
      final String generatedSentence = await aiService.generateExampleSentence(
        word: _word.trim(),
        translation: _translation.trim(),
        apiKey: _userApiKey,
      );

      _example = generatedSentence;
      _isGeneratingAi = false;
      notifyListeners();
      return true;
    } on Exception catch (e, st) {
      developer.log(
        'Failed to generate AI example sentence: $e',
        error: e,
        stackTrace: st,
        name: 'VocabFormController',
      );
      final String msg = e.toString().replaceAll('Exception: ', '');
      _lastError = msg;
      _isGeneratingAi = false;
      notifyListeners();
      return false;
    }
  }

  /// ดำเนินการบันทึกข้อมูลคำศัพท์ลงในคลังข้อมูล (รองรับทั้งการสร้างใหม่และการแก้ไข)
  Future<bool> save() async {
    _hasTouchedWord = true;
    _hasTouchedTranslation = true;
    _lastError = null;
    if (!isValid || _isSaving) return false;

    _isSaving = true;
    notifyListeners();

    try {
      if (editingVocab == null) {
        // 1. กรณีสร้างคำศัพท์ใหม่
        final Vocabulary newVocab = Vocabulary(
          userId: userId,
          word: _word.trim(),
          translation: _translation.trim(),
          example: _example.trim(),
          createdAt: DateTime.now(),
        );
        await repository.addVocab(newVocab);
      } else {
        // 2. กรณีแก้ไขคำศัพท์เดิม
        final Vocabulary updatedVocab = editingVocab!.copyWith(
          word: _word.trim(),
          translation: _translation.trim(),
          example: _example.trim(),
        );
        await repository.updateVocab(updatedVocab);
      }
      _isSaving = false;
      notifyListeners();
      return true;
    } on FirebaseException catch (e, st) {
      developer.log(
        'FirebaseException saving vocabulary: [${e.code}] ${e.message}',
        error: e,
        stackTrace: st,
        name: 'VocabFormController',
      );
      if (e.code == 'permission-denied') {
        _lastError = 'สิทธิ์การบันทึกข้อมูลถูกปฏิเสธ (กรุณาตั้งค่า Firestore Rules)';
      } else {
        _lastError = 'Firebase error (${e.code}): ${e.message}';
      }
      _isSaving = false;
      notifyListeners();
      return false;
    } on Exception catch (e, st) {
      developer.log(
        'Failed to save vocabulary: $e',
        error: e,
        stackTrace: st,
        name: 'VocabFormController',
      );
      _lastError = 'ไม่สามารถบันทึกได้: $e';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }
}
