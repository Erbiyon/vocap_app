import 'package:flutter/material.dart';
import 'package:vocap_app/controllers/vocab_form_controller.dart';
import 'package:vocap_app/models/vocabulary.dart';
import 'package:vocap_app/services/vocab_repository.dart';

class VocabFormScreen extends StatefulWidget {
  final String userId;
  final BaseVocabRepository repository;
  final Vocabulary? editingVocab;

  const VocabFormScreen({
    super.key,
    required this.userId,
    required this.repository,
    this.editingVocab,
  });

  @override
  State<VocabFormScreen> createState() => _VocabFormScreenState();
}

class _VocabFormScreenState extends State<VocabFormScreen> {
  late final VocabFormController _controller;
  late final TextEditingController _wordTextController;
  late final TextEditingController _translationTextController;
  late final TextEditingController _exampleTextController;

  @override
  void initState() {
    super.initState();
    _controller = VocabFormController(
      repository: widget.repository,
      userId: widget.userId,
      editingVocab: widget.editingVocab,
    );

    _wordTextController = TextEditingController(text: _controller.word);
    _translationTextController = TextEditingController(text: _controller.translation);
    _exampleTextController = TextEditingController(text: _controller.example);
  }

  @override
  void dispose() {
    _wordTextController.dispose();
    _translationTextController.dispose();
    _exampleTextController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final bool success = await _controller.save();
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('บันทึกคำศัพท์แล้ว'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } else {
      final String message = _controller.lastError ??
          'ไม่สามารถบันทึกข้อมูลได้ กรุณาลองใหม่อีกครั้ง';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _handleFetchTranslations() async {
    await _controller.fetchTranslationSuggestions();
    if (!mounted) return;

    if (_controller.translation.isNotEmpty) {
      _translationTextController.text = _controller.translation;
    }
  }

  Future<void> _handleGenerateAiExample() async {
    final bool success = await _controller.generateAiExample();
    if (!mounted) return;

    if (success) {
      _exampleTextController.text = _controller.example;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✨ AI สร้างประโยคตัวอย่างสำเร็จแล้ว'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final String errorMsg = _controller.lastError ?? '';
      if (errorMsg.contains('API Key') ||
          errorMsg.contains('Groq') ||
          errorMsg.contains('gsk_')) {
        await _showApiKeyDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg.isEmpty ? 'ไม่สามารถแต่งประโยคได้' : errorMsg),
            backgroundColor: Colors.orange.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showApiKeyDialog() async {
    final TextEditingController keyInputController = TextEditingController(
      text: _controller.userApiKey ?? '',
    );

    final String? apiKey = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Row(
            children: <Widget>[
              Icon(Icons.key_rounded, color: Colors.purple),
              SizedBox(width: 8),
              Text('ตั้งค่า Groq API Key'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'กรุณาป้อน Groq API Key ของคุณเพื่อเริ่มใช้งาน AI แต่งประโยคฟรี (รับฟรีจาก console.groq.com)',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: keyInputController,
                  decoration: const InputDecoration(
                    labelText: 'Groq API Key',
                    hintText: 'gsk_...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                keyInputController.text.trim(),
              ),
              child: const Text('บันทึก & ลองใหม่'),
            ),
          ],
        );
      },
    );

    if (apiKey != null && apiKey.isNotEmpty && mounted) {
      _controller.setUserApiKey(apiKey);
      await _handleGenerateAiExample();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final List<String> suggestions = _controller.translationSuggestions;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _controller.isEditing ? 'แก้ไขคำศัพท์' : 'เพิ่มคำศัพท์ใหม่',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'ข้อมูลคำศัพท์',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _wordTextController,
                  onChanged: _controller.onWordChanged,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'คำศัพท์ *',
                    hintText: 'เช่น Vocabulary, Apple',
                    errorText: _controller.wordError,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.translate_rounded),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextButton.icon(
                        onPressed: (_controller.word.trim().isNotEmpty &&
                                !_controller.isFetchingTranslations)
                            ? _handleFetchTranslations
                            : null,
                        icon: _controller.isFetchingTranslations
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.g_translate_rounded, size: 16),
                        label: const Text(
                          'แปลภาษา',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _translationTextController,
                  onChanged: _controller.onTranslationChanged,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'คำแปล *',
                    hintText: 'เช่น คำศัพท์, แอปเปิ้ล',
                    errorText: _controller.translationError,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.g_translate_rounded),
                    suffixIcon: suggestions.isNotEmpty
                        ? PopupMenuButton<String>(
                            icon: const Icon(Icons.arrow_drop_down_circle_outlined),
                            tooltip: 'เลือกคำแปลอื่นจาก Google Translate',
                            onSelected: (String value) {
                              _controller.selectTranslation(value);
                              _translationTextController.text = value;
                            },
                            itemBuilder: (BuildContext context) {
                              return suggestions.map((String item) {
                                return PopupMenuItem<String>(
                                  value: item,
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(Icons.translate, size: 18),
                                      const SizedBox(width: 8),
                                      Text(item),
                                    ],
                                  ),
                                );
                              }).toList();
                            },
                          )
                        : null,
                  ),
                ),
                if (_controller.isFetchingTranslations) ...<Widget>[
                  const SizedBox(height: 8),
                  const Row(
                    children: <Widget>[
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'กำลังค้นหาคำแปลจาก Google Translate...',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
                if (suggestions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    'ตัวเลือกคำแปลจาก Google Translate (แตะเพื่อเลือก):',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: suggestions.map((String item) {
                      final bool isSelected = _controller.translation == item;
                      return ChoiceChip(
                        label: Text(item),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          if (selected) {
                            _controller.selectTranslation(item);
                            _translationTextController.text = item;
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'ประโยคตัวอย่าง',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.primary,
                        side: BorderSide(color: colorScheme.primary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      onPressed: (_controller.word.trim().isNotEmpty &&
                              !_controller.isGeneratingAi)
                          ? _handleGenerateAiExample
                          : null,
                      icon: _controller.isGeneratingAi
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                        _controller.isGeneratingAi
                            ? 'กำลังแต่งประโยค...'
                            : '✨ AI แต่งประโยคให้',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _exampleTextController,
                  onChanged: _controller.onExampleChanged,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    hintText: 'เช่น I am studying vocabulary every day.',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: (_controller.isValid &&
                            !_controller.isSaving &&
                            !_controller.isGeneratingAi)
                        ? _handleSave
                        : null,
                    icon: _controller.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      _controller.isSaving ? 'กำลังบันทึก...' : 'บันทึก',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
