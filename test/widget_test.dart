import 'package:flutter_test/flutter_test.dart';
import 'package:vocap_app/main.dart';
import 'package:vocap_app/services/in_memory_vocab_repository.dart';

void main() {
  testWidgets('VocapApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      VocapApp(
        userId: 'test_user',
        repository: InMemoryVocabRepository(),
        isFirebaseConnected: false,
      ),
    );

    // Initial pump & settle for stream listener
    await tester.pumpAndSettle();

    expect(find.text('คลังคำศัพท์'), findsOneWidget);
  });
}
