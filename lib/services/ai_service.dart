import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// อินเทอร์เฟซสำหรับบริการปัญญาประดิษฐ์ (AI Service) ในการแต่งประโยคตัวอย่าง
abstract class BaseAiService {
  /// สร้างประโยคตัวอย่างภาษาอังกฤษพร้อมคำแปลภาษาไทยสำหรับคำศัพท์ [word]
  ///
  /// สามารถส่งคำแปลภาษาไทย [translation] และ [apiKey] เพิ่มเติมได้
  Future<String> generateExampleSentence({
    required String word,
    String? translation,
    String? apiKey,
  });
}

/// บริการสร้างประโยคตัวอย่างด้วย Groq AI API (โมเดล LLaMA 3.3 / 3.1)
class GroqAiService implements BaseAiService {
  static const String _envApiKey = String.fromEnvironment('GROQ_API_KEY');
  final http.Client _client;

  GroqAiService({http.Client? client}) : _client = client ?? http.Client();

  /// รายชื่อโมเดล Groq LLaMA ลำดับหลักและลำดับสำรอง
  static const List<String> _candidateModels = <String>[
    'llama-3.3-70b-versatile',
    'llama-3.1-8b-instant',
    'mixtral-8x7b-32768',
  ];

  /// สร้างประโยคตัวอย่างโดยการยิง HTTP POST Request ไปยัง Groq API
  ///
  /// มีระบบ Model Fallback Chain หากโมเดลแรกไม่ตอบสนองจะสลับไปใช้โมเดลสำรองถัดไป
  @override
  Future<String> generateExampleSentence({
    required String word,
    String? translation,
    String? apiKey,
  }) async {
    // 1. กำหนด API Key โดยเรียงลำดับจาก: apiKey parameter -> .env file -> String.fromEnvironment
    String key = (apiKey != null && apiKey.isNotEmpty) ? apiKey : '';
    if (key.isEmpty) {
      key = dotenv.env['GROQ_API_KEY'] ?? '';
    }
    if (key.isEmpty) {
      key = _envApiKey;
    }

    if (key.isEmpty) {
      throw Exception(
        'กรุณาระบุ Groq API Key (ขึ้นต้นด้วย gsk_...) ในไฟล์ .env หรือการตั้งค่า',
      );
    }

    if (!key.startsWith('gsk_')) {
      throw Exception(
        'Groq API Key ไม่ถูกต้อง! ต้องขึ้นต้นด้วย gsk_... (รับฟรีจาก console.groq.com)',
      );
    }

    final Uri url = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

    final String prompt =
        'Vocabulary word: "$word"${(translation != null && translation.trim().isNotEmpty) ? ', Thai Translation: "$translation"' : ''}';

    Object? lastError;

    // 2. วนลูปทดลองใช้โมเดลทีละตัวตามลำดับ Candidate Models
    for (final String modelName in _candidateModels) {
      try {
        developer.log('Attempting Groq model: $modelName', name: 'GroqAiService');
        final http.Response response = await _client.post(
          url,
          headers: <String, String>{
            'Authorization': 'Bearer $key',
            'Content-Type': 'application/json; charset=utf-8',
          },
          body: jsonEncode(<String, dynamic>{
            'model': modelName,
            'messages': <Map<String, String>>[
              <String, String>{
                'role': 'system',
                'content':
                    'You are a helpful language teacher. Generate 1 concise, natural example sentence in English for the requested vocabulary word, followed by its Thai translation in parentheses. Format: "English sentence. (คำแปลภาษาไทย)". Output ONLY the sentence and Thai translation in parentheses, with no extra intro, bullet points, or quote marks.',
              },
              <String, String>{
                'role': 'user',
                'content': prompt,
              },
            ],
            'temperature': 0.7,
            'max_tokens': 150,
          }),
        );

        if (response.statusCode == 200) {
          final Map<String, dynamic> data =
              jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
          final List<dynamic>? choices = data['choices'] as List<dynamic>?;
          if (choices != null && choices.isNotEmpty) {
            final Map<String, dynamic> firstChoice = choices[0] as Map<String, dynamic>;
            final Map<String, dynamic>? message =
                firstChoice['message'] as Map<String, dynamic>?;
            final String? content = message?['content'] as String?;
            if (content != null && content.trim().isNotEmpty) {
              final String cleaned = content.trim().replaceAll('"', '');
              developer.log(
                'Successfully generated sentence using Groq model: $modelName',
                name: 'GroqAiService',
              );
              return cleaned;
            }
          }
        } else {
          lastError = 'Groq HTTP ${response.statusCode}: ${response.body}';
          developer.log(
            'Groq model $modelName returned error: $lastError',
            name: 'GroqAiService',
          );
        }
      } on Exception catch (e) {
        lastError = e;
        developer.log(
          'Exception with Groq model $modelName: $e',
          name: 'GroqAiService',
        );
      }
    }

    if (lastError != null) {
      throw Exception('ไม่สามารถสร้างประโยคตัวอย่างด้วย Groq AI ได้ ($lastError)');
    }

    throw Exception('Groq AI ไม่ตอบกลับข้อมูล กรุณาตรวจสอบ API Key');
  }
}
