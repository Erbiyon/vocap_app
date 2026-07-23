import 'package:flutter/material.dart';
import 'package:vocap_app/controllers/vocab_list_controller.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/screens/flashcard_quiz_screen.dart';
import 'package:vocap_app/screens/vocab_form_screen.dart';
import 'package:vocap_app/services/vocab_repository.dart';
import 'package:vocap_app/state/vocab_list_state.dart';
import 'package:vocap_app/widgets/empty_state_widget.dart';
import 'package:vocap_app/widgets/error_state_widget.dart';
import 'package:vocap_app/widgets/vocab_card.dart';

class VocabListScreen extends StatefulWidget {
  final String userId;
  final BaseVocabRepository repository;

  const VocabListScreen({
    super.key,
    required this.userId,
    required this.repository,
  });

  @override
  State<VocabListScreen> createState() => _VocabListScreenState();
}

class _VocabListScreenState extends State<VocabListScreen> {
  late final VocabListController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VocabListController(
      repository: widget.repository,
      userId: widget.userId,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _showDeleteConfirmation(BuildContext context, Vocabulary vocab) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('ยืนยันการลบ'),
          content: Text('ต้องการลบคำศัพท์ "${vocab.word}" ใช่หรือไม่'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ลบ'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _handleDelete(Vocabulary vocab) async {
    final bool confirmed = await _showDeleteConfirmation(context, vocab);
    if (!confirmed || !mounted) return;

    try {
      if (vocab.id != null) {
        await _controller.deleteVocab(vocab.id!);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ลบคำศัพท์ "${vocab.word}" แล้ว'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เกิดข้อผิดพลาด ไม่สามารถลบคำศัพท์ได้'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _navigateToForm([Vocabulary? vocab]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VocabFormScreen(
          userId: widget.userId,
          repository: widget.repository,
          editingVocab: vocab,
        ),
      ),
    );
  }

  void _navigateToQuiz() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FlashcardQuizScreen(
          userId: widget.userId,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final VocabListState state = _controller.state;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'คลังคำศัพท์',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: <Widget>[
              IconButton(
                icon: Icon(
                  _controller.unmemorizedOnly
                      ? Icons.filter_alt_rounded
                      : Icons.filter_alt_outlined,
                  color: _controller.unmemorizedOnly
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                tooltip: _controller.unmemorizedOnly
                    ? 'แสดงทั้งหมด'
                    : 'แสดงเฉพาะที่ยังจำไม่ได้',
                onPressed: _controller.toggleUnmemorizedFilter,
              ),
              IconButton(
                icon: const Icon(Icons.quiz_outlined),
                tooltip: 'ทดสอบความจำ (Quiz)',
                onPressed: _navigateToQuiz,
              ),
            ],
          ),
          body: _buildBody(state),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _navigateToForm(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('เพิ่มคำศัพท์'),
          ),
        );
      },
    );
  }

  Widget _buildBody(VocabListState state) {
    return switch (state) {
      VocabListInitial() => const SizedBox.shrink(),
      VocabListLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
      VocabListEmpty(:final bool isFiltered) => EmptyStateWidget(
          message: isFiltered
              ? 'ไม่มีคำศัพท์ที่ "ยังจำไม่ได้"'
              : 'ยังไม่มีคำศัพท์ กดปุ่ม + เพื่อเริ่มเพิ่ม',
        ),
      VocabListError(:final String message) => ErrorStateWidget(
          message: message,
          onRetry: _controller.refresh,
        ),
      VocabListLoaded(:final List<Vocabulary> vocabularies) => ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 88),
          itemCount: vocabularies.length,
          itemBuilder: (BuildContext context, int index) {
            final Vocabulary item = vocabularies[index];
            final String itemKey = item.id ?? 'item_$index';

            return Dismissible(
              key: ValueKey<String>(itemKey),
              direction: DismissDirection.endToStart,
              confirmDismiss: (DismissDirection direction) async {
                return await _showDeleteConfirmation(context, item);
              },
              onDismissed: (DismissDirection direction) {
                if (item.id != null) {
                  _controller.deleteVocab(item.id!);
                }
              },
              background: Container(
                color: Theme.of(context).colorScheme.errorContainer,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: Icon(
                  Icons.delete_forever_rounded,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
              child: VocabCard(
                vocab: item,
                onTap: () => _navigateToForm(item),
                onDelete: () => _handleDelete(item),
                onToggleMemorized: (_) async {
                  await _controller.toggleMemorizedStatus(item);
                },
              ),
            );
          },
        ),
    };
  }
}
