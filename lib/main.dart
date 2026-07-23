import 'dart:developer' as developer;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vocap_app/screens/vocab_list_screen.dart';
import 'package:vocap_app/services/auth_service.dart';
import 'package:vocap_app/services/in_memory_vocab_repository.dart';
import 'package:vocap_app/services/vocab_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // โหลดค่าตัวแปรสภาพแวดล้อมจากไฟล์ .env
  try {
    await dotenv.load(fileName: ".env");
    developer.log('.env file loaded successfully', name: 'main');
  } on Exception catch (e) {
    developer.log('.env file load skipped or failed: $e', name: 'main');
  }

  String userId = 'demo_user';
  bool isFirebaseConnected = false;
  BaseVocabRepository repository;

  try {
    await Firebase.initializeApp();
    final AuthService authService = AuthService();
    await authService.signInAnonymously();
    userId = authService.currentUserId ?? 'anonymous_user';
    repository = VocabRepository();
    isFirebaseConnected = true;
    developer.log('Firebase initialized successfully', name: 'main');
  } on Exception catch (e, st) {
    developer.log(
      'Firebase initialization skipped or failed. Falling back to local storage: $e',
      error: e,
      stackTrace: st,
      name: 'main',
    );
    repository = InMemoryVocabRepository();
    isFirebaseConnected = false;
  } on Error catch (e, st) {
    developer.log(
      'Firebase error during init. Falling back to local storage: $e',
      error: e,
      stackTrace: st,
      name: 'main',
    );
    repository = InMemoryVocabRepository();
    isFirebaseConnected = false;
  }

  runApp(VocapApp(
    userId: userId,
    repository: repository,
    isFirebaseConnected: isFirebaseConnected,
  ));
}

class VocapApp extends StatelessWidget {
  final String userId;
  final BaseVocabRepository repository;
  final bool isFirebaseConnected;

  const VocapApp({
    super.key,
    required this.userId,
    required this.repository,
    required this.isFirebaseConnected,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData lightBase = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.light,
      ),
    );

    final ThemeData darkBase = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'Vocap App',
      debugShowCheckedModeBanner: false,
      theme: lightBase.copyWith(
        textTheme: GoogleFonts.sarabunTextTheme(lightBase.textTheme),
      ),
      darkTheme: darkBase.copyWith(
        textTheme: GoogleFonts.sarabunTextTheme(darkBase.textTheme),
      ),
      themeMode: ThemeMode.system,
      home: Column(
        children: <Widget>[
          if (!isFirebaseConnected)
            MaterialBanner(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              content: const Text(
                '📌 โหมดทดสอบ (ยังไม่ได้ใส่ google-services.json)\nข้อมูลจะบันทึกชั่วคราวในเครื่อง',
                style: TextStyle(fontSize: 12),
              ),
              leading: const Icon(Icons.info_outline, color: Colors.orange),
              backgroundColor: Colors.amber.shade100,
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (BuildContext dialogContext) {
                        return AlertDialog(
                          title: const Text('วิธีเชื่อมต่อ Firebase'),
                          content: const SingleChildScrollView(
                            child: Text(
                              '1. ไปที่ Firebase Console แล้วสร้างโปรเจกต์ Android\n'
                              '2. ดาวน์โหลดไฟล์ google-services.json\n'
                              '3. นำไฟล์วางไว้ในโฟลเดอร์ android/app/google-services.json\n'
                              '4. เปิดระบบ Anonymous Authentication ใน Firebase Console\n'
                              '5. รันแอปใหม่อีกครั้งเพื่อเริ่มใช้ Cloud Firestore Real-time!',
                            ),
                          ),
                          actions: <Widget>[
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('ตกลง'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  child: const Text('วิธีตั้งค่า'),
                ),
              ],
            ),
          Expanded(
            child: VocabListScreen(
              userId: userId,
              repository: repository,
            ),
          ),
        ],
      ),
    );
  }
}
