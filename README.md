# 📱 Vocap App (Flashcard & Vocab Note App)

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Dart](https://img.shields.io/badge/dart-%230077B5.svg?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-039BE5?style=for-the-badge&logo=Firebase&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

แอปพลิเคชันบนมือถือสำหรับบันทึกคำศัพท์ภาษาต่างประเทศและระบบทดสอบความจำแบบแฟลชการ์ด (Flashcard) ข้อมูลทั้งหมดซิงก์แบบ Real-time บน **Firebase Cloud Firestore** พร้อมโหมด **Offline / Demo Fallback** และผู้ช่วยแปลภาษา **Google Translate** รวมถึง **Groq AI (LLaMA 3.3)** ช่วยแต่งประโยคตัวอย่างให้อัตโนมัติ

---

## 🌟 คุณสมบัติหลัก (Key Features)

- 🔐 **ระบบยืนยันตัวตนส่วนบุคคล:** ลงชื่อเข้าใช้งานอัตโนมัติแบบ Anonymous Auth แยกข้อมูลคำศัพท์เฉพาะบุคคล (`Per-User Data Isolation`)
- 📚 **คลังคำศัพท์ Real-time:** แสดงคำศัพท์เรียงจากล่าสุดไปเก่าสุด อัปเดตข้อมูลแบบ Real-time โดยไม่ต้องรีเฟรชหน้าจอ
- 🔍 **ตัวกรองคำศัพท์:** กรองแสดงเฉพาะคำศัพท์ที่ "ยังจำไม่ได้" เพื่อช่วยเน้นการทบทวน
- ✏️ **จัดการข้อมูลคำศัพท์:** เพิ่ม แก้ไข คำศัพท์ คำแปล และประโยคตัวอย่าง พร้อมระบบ Validation ตรวจสอบความถูกต้องทันที
- ✅ **เปลี่ยนสถานะความจำ:** สลับสถานะ "จำได้แล้ว" หรือ "ยังจำไม่ได้" ได้สะดวกเพียง 1 Tap
- 🗑️ **ลบคำศัพท์พร้อมป๊อปอัปยืนยัน:** ปัดการ์ด (Swipe-to-delete) หรือกดไอคอนลบ พร้อมหน้าต่าง `AlertDialog` ยืนยันก่อนลบ
- 🎴 **ระบบทดสอบความจำ Flashcard Quiz:** สุ่มคำศัพท์ที่ยังจำไม่ได้มาแสดงเป็นการ์ด พลิกดูเฉลย และประมวลผลคำที่ไม่ซ้ำกันติดกัน
- 🌐 **Google Translate Helper:** ตัวช่วยแปลคำศัพท์ภาษาอังกฤษเป็นไทยอัตโนมัติ พร้อมรายการ Dropdown & Choice Chips ตัวเลือกคำแปลทางเลือก
- ✨ **Groq AI (LLaMA 3.3) Sentence Generator:** ปุ่มช่วยแต่งประโยคตัวอย่างภาษาอังกฤษพร้อมคำแปลไทยให้อัตโนมัติในเสี้ยววินาที
- 🎨 **ฟอนต์สารบัญภาษาไทย (Sarabun):** รองรับการแสดงผลฟอนต์ TH Sarabun สวยงาม อ่านง่ายทั้งแอปพลิเคชัน

---

## 🛠️ เทคโนโลยีที่ใช้ (Technology Stack)

* **Frontend Framework:** [Flutter](https://flutter.dev/) (Dart SDK ^3.12)
* **UI/UX Design:** Material Design 3 (Google Fonts: Sarabun)
* **Backend & Database:** [Firebase Cloud Firestore](https://firebase.google.com/products/firestore) (NoSQL)
* **Authentication:** [Firebase Authentication](https://firebase.google.com/products/auth) (Anonymous Auth)
* **AI Engine:** [Groq API](https://groq.com/) (`llama-3.3-70b-versatile`)
* **Translation Service:** Google Translate API (`translate.googleapis.com`)
* **State Management:** Clean Controller + Stream Pattern & Sealed UI States
* **Testing:** `flutter_test` (Unit & Widget Test Suite)

---

## 🏗️ สถาปัตยกรรมโปรเจกต์ (Project Architecture)

โปรเจกต์นี้ได้รับการออกแบบตามหลัก **Clean Architecture & Separation of Concerns** แยกส่วนการทำงานชัดเจน:

```
lib/
├── models/         # Data Models (Vocabulary)
├── services/       # Data Access & External APIs (AuthService, VocabRepository, GroqAiService, GoogleTranslationService)
├── state/          # UI State Definitions (VocabListState, QuizState using Dart 3 Sealed Classes)
├── controllers/    # State & Business Logic Controllers (VocabListController, VocabFormController, QuizController)
├── widgets/        # Reusable UI Widgets (VocabCard, FlashcardWidget, EmptyStateWidget, ErrorStateWidget)
├── screens/        # Main App Screens (VocabListScreen, VocabFormScreen, FlashcardQuizScreen)
└── main.dart       # App Entry Point & Dependency Initializer
```

### 🔄 Data Flow:
`UI Screen / Widget` ↔ `Controller (ChangeNotifier)` ↔ `Service / Repository` ↔ `Firestore / External APIs`

---

## 🚀 การเริ่มต้นใช้งาน (Getting Started)

### 1. ความต้องการของระบบ (Prerequisites)
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (เวอร์ชัน 3.12 ขึ้นไป)
* Android Studio / VS Code พร้อม Flutter extension
* อุปกรณ์ Android Emulator หรือเครื่องจริงสำหรับทดสอบ

### 2. การติดตั้งโปรเจกต์ (Installation)
```bash
# 1. Clone โปรเจกต์
git clone https://github.com/your-username/vocap_app.git

# 2. เข้าสู่โฟลเดอร์โปรเจกต์
cd vocap_app

# 3. ติดตั้ง Dependencies
flutter pub get
```

### 3. การเชื่อมต่อ Firebase (Firebase Setup)
1. สร้างโปรเจกต์ Android ใน [Firebase Console](https://console.firebase.google.com/) (Package Name: `com.example.vocap_app`)
2. ดาวน์โหลดไฟล์ `google-services.json` นำไปวางที่ `android/app/google-services.json`
3. เปิดใช้งาน **Anonymous Authentication** ในเมนู Authentication ของ Firebase Console
4. รันแอปพลิเคชันด้วยคำสั่ง:
   ```bash
   flutter run
   ```

*(หมายเหตุ: หากยังไม่ได้ใส่ `google-services.json` แอปจะสลับไปใช้ **InMemoryVocabRepository (Demo Mode)** ให้อัตโนมัติ เพื่อให้ทดสอบฟีเจอร์ได้โดยแอปไม่ค้าง)*

---

## 🧪 การทดสอบระบบ (Testing)

โปรเจกต์มีระบบ Automated Unit Test และ Widget Test ครอบคลุมส่วน Logic สำคัญ:

```bash
# รันการวิเคราะห์ Static Code Analysis
flutter analyze

# รันชุดการทดสอบทั้งหมด (Unit & Widget Tests)
flutter test
```

### รายการชุดการทดสอบ:
* `vocabulary_test.dart`: ทดสอบการแปลงข้อมูล Serialization และ Immutability ของ Model
* `quiz_controller_test.dart`: ทดสอบตรรกะการสุ่มการ์ดแฟลชการ์ดไม่ให้ซ้ำคำเดิม และสถานะเมื่อจำครบ
* `ai_service_test.dart`: ทดสอบระบบสร้างประโยคตัวอย่างด้วย AI และการตรวจจับข้อผิดพลาดของ API Key
* `translation_service_test.dart`: ทดสอบการดึงและสกัดคำแปลภาษาไทยจาก Google Translate API
* `widget_test.dart`: Smoke Test การโหลดหน้าหลักของแอปพลิเคชัน

---

## 🔒 มาตรฐานความปลอดภัยและการละเว้นไฟล์ (Security & Gitignore)

ไฟล์ความลับและไฟล์คอนฟิกเฉพาะเครื่องจะไม่ถูกนำขึ้น Git Repository ตามกฎใน [.gitignore](file:///d:/Project/vocap_app/.gitignore):
* `android/app/google-services.json` *(Firebase Credentials)*
* `android/local.properties` *(SDK Path เฉพาะเครื่อง)*
* `.env` และ API Keys ห้าม Hardcode ใน Source Code

---

## 📄 ใบอนุญาต (License)

โปรเจกต์นี้จัดทำขึ้นเพื่อการศึกษาและการใช้งานส่วนบุคคล (Private & Educational Use)
