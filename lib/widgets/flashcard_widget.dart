import 'package:flutter/material.dart';
import 'package:vocap_app/models/vocabulary.dart';

class FlashcardWidget extends StatelessWidget {
  final Vocabulary vocab;
  final bool isRevealed;
  final VoidCallback onShowAnswer;

  const FlashcardWidget({
    super.key,
    required this.vocab,
    required this.isRevealed,
    required this.onShowAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 280),
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Card(
        elevation: 4,
        shadowColor: colorScheme.shadow.withAlpha(60),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        color: colorScheme.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                'คำศัพท์',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                vocab.word,
                style: textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Divider(height: 1, indent: 24, endIndent: 24),
              const SizedBox(height: 24),
              if (!isRevealed) ...<Widget>[
                FilledButton.tonalIcon(
                  onPressed: onShowAnswer,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('ดูเฉลย'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                ),
              ] else ...<Widget>[
                Text(
                  'คำแปล',
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.secondary,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  vocab.translation,
                  style: textTheme.headlineSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (vocab.example.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withAlpha(150),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ตัวอย่าง: "${vocab.example}"',
                      style: textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
