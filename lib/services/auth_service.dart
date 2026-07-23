import 'dart:developer' as developer;
import 'package:firebase_auth/firebase_auth.dart';

/// อินเทอร์เฟซสำหรับบริการยืนยันตัวตน (Authentication Service)
abstract class BaseAuthService {
  /// วัตถุ User ของผู้ใช้งานปัจจุบันที่กำลังล็อกอินอยู่
  User? get currentUser;

  /// รหัส UID ของผู้ใช้ปัจจุบัน (คืนค่า null หากยังไม่ได้ล็อกอิน)
  String? get currentUserId;

  /// ดำเนินการเข้าสู่ระบบแบบไม่ระบุตัวตน (Firebase Anonymous Authentication)
  Future<UserCredential?> signInAnonymously();
}

/// บริการจัดการยืนยันตัวตนผ่าน Firebase Authentication
class AuthService implements BaseAuthService {
  final FirebaseAuth _firebaseAuth;

  AuthService({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  @override
  User? get currentUser => _firebaseAuth.currentUser;

  @override
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  /// เข้าสู่ระบบแบบไม่ระบุตัวตน (Anonymous) หากยังไม่มีผู้ใช้งานล็อกอินอยู่
  ///
  /// คืนค่า null หากมีผู้ใช้งานเข้าสู่ระบบอยู่แล้วในเครื่อง
  @override
  Future<UserCredential?> signInAnonymously() async {
    try {
      // 1. ตรวจสอบว่าผู้ใช้งานเข้าสู่ระบบไว้อยู่แล้วหรือไม่
      if (_firebaseAuth.currentUser != null) {
        developer.log(
          'Existing user authenticated: ${_firebaseAuth.currentUser!.uid}',
          name: 'AuthService',
        );
        return null;
      }

      // 2. หากยังไม่ได้ล็อกอิน ให้สร้างบัญชีและล็อกอินแบบ Anonymous
      final UserCredential credential = await _firebaseAuth.signInAnonymously();
      developer.log(
        'Signed in anonymously: ${credential.user?.uid}',
        name: 'AuthService',
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      developer.log(
        'FirebaseAuthException during anonymous auth: ${e.message}',
        error: e,
        name: 'AuthService',
      );
      rethrow;
    } on Exception catch (e) {
      developer.log(
        'Exception during anonymous auth: $e',
        error: e,
        name: 'AuthService',
      );
      rethrow;
    }
  }
}
