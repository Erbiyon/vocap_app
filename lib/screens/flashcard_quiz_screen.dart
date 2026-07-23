import 'package:flutter/material.dart';
import 'package:vocap_app/controllers/quiz_controller.dart';
import 'package:vocap_app/services/vocab_repository.dart';
import 'package:vocap_app/state/quiz_state.dart';
import 'package:vocap_app/widgets/empty_state_widget.dart';
import 'package:vocap_app/widgets/error_state_widget.dart';
import 'package:vocap_app/widgets/flashcard_widget.dart';

class FlashcardQuizScreen extends StatefulWidget {
  final String userId;
  final BaseVocabRepository repository;

  const FlashcardQuizScreen({
    super.key,
    required this.userId,
    required this.repository,
  });

  @override
  State<FlashcardQuizScreen> createState() => _FlashcardQuizScreenState();
}

class _FlashcardQuizScreenState extends State<FlashcardQuizScreen> {
  late final QuizController _controller;

  @override
  void initState() {
    super.initState();
    _controller = QuizController(
      repository: widget.repository,
      userId: widget.userId,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final QuizState state = _controller.state;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'ทดสอบความจำ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: _buildBody(state, colorScheme),
        );
      },
    );
  }

  Widget _buildBody(QuizState state, ColorScheme colorScheme) {
    return switch (state) {
      QuizLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
      QuizCompleted() => EmptyStateWidget(
          message: 'คุณจำคำศัพท์ครบทุกคำแล้ว 🎉',
          icon: Icons.emoji_events_rounded,
          onAction: () => Navigator.of(context).pop(),
          actionLabel: 'กลับหน้าหลัก',
        ),
      QuizError(:final String message) => ErrorStateWidget(
          message: message,
          onRetry: () => Navigator.of(context).pop(),
        ),
      QuizActive(
        :final currentVocab,
        :final isAnswerRevealed,
        :final totalRemaining
      ) =>
        Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Chip(
                avatar: const Icon(Icons.style_outlined, size: 18),
                label: Text('เหลือคำศัพท์ยังจำไม่ได้: $totalRemaining คำ'),
                backgroundColor: colorScheme.secondaryContainer,
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: FlashcardWidget(
                    vocab: currentVocab,
                    isRevealed: isAnswerRevealed,
                    onShowAnswer: _controller.revealAnswer,
                  ),
                ),
              ),
            ),
            if (isAnswerRevealed) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  bottom: 32,
                  top: 8,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          foregroundColor: colorScheme.error,
                          side: BorderSide(color: colorScheme.error),
                        ),
                        onPressed: _controller.nextCardNotMemorized,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('ยังจำไม่ได้'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.green,
                        ),
                        onPressed: () async {
                          await _controller.markAsMemorized();
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('จำได้แล้ว'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              const SizedBox(height: 80),
            ],
          ],
        ),
    };
  }
}
