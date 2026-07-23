import 'package:flutter/foundation.dart';
import 'package:vocap_app/models/vocabulary.dart';

@immutable
sealed class QuizState {
  const QuizState();
}

class QuizLoading extends QuizState {
  const QuizLoading();
}

class QuizCompleted extends QuizState {
  const QuizCompleted();
}

class QuizActive extends QuizState {
  final Vocabulary currentVocab;
  final bool isAnswerRevealed;
  final int totalRemaining;

  const QuizActive({
    required this.currentVocab,
    this.isAnswerRevealed = false,
    required this.totalRemaining,
  });

  QuizActive copyWith({
    Vocabulary? currentVocab,
    bool? isAnswerRevealed,
    int? totalRemaining,
  }) {
    return QuizActive(
      currentVocab: currentVocab ?? this.currentVocab,
      isAnswerRevealed: isAnswerRevealed ?? this.isAnswerRevealed,
      totalRemaining: totalRemaining ?? this.totalRemaining,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuizActive &&
        other.currentVocab == currentVocab &&
        other.isAnswerRevealed == isAnswerRevealed &&
        other.totalRemaining == totalRemaining;
  }

  @override
  int get hashCode =>
      Object.hash(currentVocab, isAnswerRevealed, totalRemaining);
}

class QuizError extends QuizState {
  final String message;

  const QuizError(this.message);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuizError && other.message == message;
  }

  @override
  int get hashCode => message.hashCode;
}
