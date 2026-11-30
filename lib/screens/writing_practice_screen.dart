import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_database.dart';
import '../models/vocab_entry.dart';
import '../services/quiz_generator.dart';
import '../widgets/vocab_entry_dialog.dart';

class WritingPracticeScreen extends StatefulWidget {
  const WritingPracticeScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<WritingPracticeScreen> createState() => _WritingPracticeScreenState();
}

class _WritingPracticeScreenState extends State<WritingPracticeScreen> {
  final _textController = TextEditingController();
  Timer? _saveDebounce;

  List<VocabEntry> _allEntries = const [];
  List<VocabEntry> _prompts = const [];
  bool _showTranslations = false;
  bool _loading = true;
  bool _hasPendingDraftSave = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    if (_hasPendingDraftSave) {
      unawaited(widget.database.saveWritingDraft(_textController.text));
    }
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final entries = await widget.database.getAllEntries();
    final draft = await widget.database.getWritingDraft();
    if (!mounted) return;
    _textController.text = draft;
    setState(() {
      _allEntries = entries;
      _prompts = QuizGenerator.pickWritingPrompts(entries);
      _loading = false;
    });
  }

  void _shufflePrompts() {
    setState(() {
      _prompts = QuizGenerator.pickWritingPrompts(_allEntries);
    });
  }

  void _onTextChanged(String value) {
    setState(() {});
    _hasPendingDraftSave = true;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 350), () {
      _hasPendingDraftSave = false;
      widget.database.saveWritingDraft(value);
    });
  }

  Future<void> _copyText() async {
    final text = _textController.text;
    if (text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _clearText() async {
    _saveDebounce?.cancel();
    _hasPendingDraftSave = false;
    _textController.clear();
    await widget.database.saveWritingDraft('');
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _addWordAndRefresh() async {
    final input = await showVocabEntryDialog(
      context,
      database: widget.database,
    );
    if (input == null) return;
    await widget.database.insertEntry(
      german: input.german,
      english: input.english,
    );
    final entries = await widget.database.getAllEntries();
    if (!mounted) return;
    setState(() {
      _allEntries = entries;
      _prompts = QuizGenerator.pickWritingPrompts(entries);
    });
  }

  int get _wordCount {
    final trimmed = _textController.text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Writing Practice'),
        actions: [
          if (_allEntries.isNotEmpty)
            IconButton(
              tooltip: 'New random words',
              onPressed: _shufflePrompts,
              icon: const Icon(Icons.shuffle),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _prompts.isEmpty
                  ? _EmptyPromptsView(onAddWord: _addWordAndRefresh)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Prompt words (${_prompts.length})',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              FilterChip(
                                label: const Text('Translations'),
                                selected: _showTranslations,
                                onSelected: (selected) {
                                  setState(() => _showTranslations = selected);
                                },
                              ),
                            ],
                          ),
                          if (_allEntries.length <
                              QuizGenerator.defaultWritingPromptCount) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Showing all ${_allEntries.length} saved ${_allEntries.length == 1 ? 'entry' : 'entries'}. Add more words for 5-word sets.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in _prompts)
                                _PromptChip(
                                  entry: entry,
                                  showTranslation: _showTranslations,
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _textController,
                            onChanged: _onTextChanged,
                            minLines: 9,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText:
                                  'Write sentences or a short note using these words...',
                              alignLabelWithHint: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '$_wordCount ${_wordCount == 1 ? 'word' : 'words'} · Free writing',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _textController.text.trim().isEmpty
                                    ? null
                                    : _copyText,
                                icon: const Icon(Icons.copy_outlined, size: 18),
                                label: const Text('Copy'),
                              ),
                              TextButton.icon(
                                onPressed: _textController.text.isEmpty
                                    ? null
                                    : _clearText,
                                icon: const Icon(Icons.clear, size: 18),
                                label: const Text('Clear'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _shufflePrompts,
                                icon: const Icon(Icons.shuffle, size: 18),
                                label: const Text('New words'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({
    required this.entry,
    required this.showTranslation,
  });

  final VocabEntry entry;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            entry.german,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
          if (showTranslation) ...[
            const SizedBox(height: 2),
            Text(
              entry.english,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer
                    .withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyPromptsView extends StatelessWidget {
  const _EmptyPromptsView({required this.onAddWord});

  final VoidCallback onAddWord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.edit_note_outlined,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'No words to practice yet',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Add at least one German word or phrase to generate writing prompts.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAddWord,
            icon: const Icon(Icons.add),
            label: const Text('Add word'),
          ),
        ],
      ),
    );
  }
}
