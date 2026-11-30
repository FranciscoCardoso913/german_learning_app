import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/vocab_entry.dart';
import '../services/quiz_generator.dart';
import '../widgets/vocab_entry_dialog.dart';
import 'vocabulary_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  QuizBuildResult? _result;
  bool _loading = true;
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  final List<int> _chosenAnswers = [];
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _startNewQuiz();
  }

  Future<void> _startNewQuiz() async {
    setState(() {
      _loading = true;
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _chosenAnswers.clear();
      _finished = false;
    });
    final entries = await widget.database.getAllEntries();
    final buildResult = QuizGenerator.buildDailyQuiz(entries);
    if (!mounted) return;
    setState(() {
      _result = buildResult;
      _loading = false;
    });
  }

  void _selectOption(int optionIndex) {
    if (_selectedOptionIndex != null) return;
    setState(() {
      _selectedOptionIndex = optionIndex;
    });
  }

  Future<void> _nextQuestion() async {
    final result = _result;
    final selected = _selectedOptionIndex;
    if (result == null || selected == null) return;

    _chosenAnswers.add(selected);

    if (_currentIndex + 1 < result.questions.length) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = null;
      });
      return;
    }

    final score = _calculateScore(result.questions, _chosenAnswers);
    await widget.database.saveQuizRecord(
      DailyQuizRecord(
        dateKey: DailyQuizRecord.formatDateKey(DateTime.now()),
        score: score,
        total: result.questions.length,
      ),
    );
    if (!mounted) return;
    setState(() {
      _finished = true;
    });
  }

  int _calculateScore(List<QuizQuestion> questions, List<int> chosen) {
    var score = 0;
    for (var i = 0; i < chosen.length && i < questions.length; i++) {
      if (chosen[i] == questions[i].correctIndex) {
        score++;
      }
    }
    return score;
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
    await _startNewQuiz();
  }

  Future<void> _openVocabulary() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VocabularyScreen(database: widget.database),
      ),
    );
    await _startNewQuiz();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Quiz'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _loading || result == null
              ? const Center(child: CircularProgressIndicator())
              : !result.canStart
                  ? _InsufficientEntriesView(
                      result: result,
                      onAddWord: _addWordAndRefresh,
                      onOpenVocabulary: _openVocabulary,
                    )
                  : _finished
                      ? _QuizSummaryView(
                          questions: result.questions,
                          chosenAnswers: _chosenAnswers,
                          score: _calculateScore(
                            result.questions,
                            _chosenAnswers,
                          ),
                          onNewQuiz: _startNewQuiz,
                          onDone: () => Navigator.of(context).pop(),
                        )
                      : _QuizQuestionView(
                          result: result,
                          currentIndex: _currentIndex,
                          selectedOptionIndex: _selectedOptionIndex,
                          scoreSoFar: _calculateScore(
                            result.questions,
                            _chosenAnswers,
                          ),
                          onSelectOption: _selectOption,
                          onNext: _nextQuestion,
                        ),
        ),
      ),
    );
  }
}

class _InsufficientEntriesView extends StatelessWidget {
  const _InsufficientEntriesView({
    required this.result,
    required this.onAddWord,
    required this.onOpenVocabulary,
  });

  final QuizBuildResult result;
  final VoidCallback onAddWord;
  final VoidCallback onOpenVocabulary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final needed =
        result.minDistinctTranslations - result.distinctTranslationCount;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Need a few more entries',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Each quiz question needs 1 correct answer and 3 wrong options from your list. '
            'Add $needed more ${needed == 1 ? 'entry' : 'entries'} with distinct English translations '
            '(${result.distinctTranslationCount}/${result.minDistinctTranslations} ready).',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: onAddWord,
                icon: const Icon(Icons.add),
                label: const Text('Add word'),
              ),
              OutlinedButton(
                onPressed: onOpenVocabulary,
                child: const Text('Open vocabulary'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuizQuestionView extends StatelessWidget {
  const _QuizQuestionView({
    required this.result,
    required this.currentIndex,
    required this.selectedOptionIndex,
    required this.scoreSoFar,
    required this.onSelectOption,
    required this.onNext,
  });

  final QuizBuildResult result;
  final int currentIndex;
  final int? selectedOptionIndex;
  final int scoreSoFar;
  final ValueChanged<int> onSelectOption;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = result.questions[currentIndex];
    final total = result.questions.length;
    final answered = selectedOptionIndex != null;
    final isLast = currentIndex + 1 == total;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentIndex + 1} of $total',
                style: theme.textTheme.labelLarge,
              ),
              Text(
                'Score: $scoreSoFar',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (currentIndex + (answered ? 1 : 0)) / total,
            borderRadius: BorderRadius.circular(4),
          ),
          if (total < result.targetQuestionCount) ...[
            const SizedBox(height: 8),
            Text(
              'Running $total of ${result.targetQuestionCount} questions (add ${result.targetQuestionCount - total} more for full 5-word quizzes).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Text(
                    'GERMAN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.2,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    question.entry.german,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Choose the English translation:',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < question.options.length; i++) ...[
            _OptionButton(
              label: question.options[i],
              isAnswered: answered,
              isSelected: selectedOptionIndex == i,
              isCorrect: question.correctIndex == i,
              onTap: answered ? null : () => onSelectOption(i),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          if (answered)
            FilledButton(
              onPressed: onNext,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(isLast ? 'See results' : 'Next question'),
            ),
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.isAnswered,
    required this.isSelected,
    required this.isCorrect,
    required this.onTap,
  });

  final String label;
  final bool isAnswered;
  final bool isSelected;
  final bool isCorrect;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Color? backgroundColor;
    Color? borderColor;
    IconData? trailingIcon;
    Color? iconColor;

    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? Colors.green.shade400 : Colors.green.shade700;

    if (isAnswered) {
      if (isCorrect) {
        backgroundColor = Colors.green.withValues(alpha: 0.14);
        borderColor = successColor;
        trailingIcon = Icons.check_circle_outline;
        iconColor = successColor;
      } else if (isSelected) {
        backgroundColor = theme.colorScheme.error.withValues(alpha: 0.12);
        borderColor = theme.colorScheme.error;
        trailingIcon = Icons.cancel_outlined;
        iconColor = theme.colorScheme.error;
      }
    }

    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        backgroundColor: backgroundColor,
        side: BorderSide(
          color: borderColor ?? theme.colorScheme.outlineVariant,
          width: borderColor != null ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (trailingIcon != null)
            Icon(trailingIcon, color: iconColor, size: 22),
        ],
      ),
    );
  }
}

class _QuizSummaryView extends StatelessWidget {
  const _QuizSummaryView({
    required this.questions,
    required this.chosenAnswers,
    required this.score,
    required this.onNewQuiz,
    required this.onDone,
  });

  final List<QuizQuestion> questions;
  final List<int> chosenAnswers;
  final int score;
  final VoidCallback onNewQuiz;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = questions.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    'Quiz complete',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$score / $total',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < questions.length; i++) ...[
            Builder(
              builder: (context) {
                final q = questions[i];
                final chosenIdx = chosenAnswers[i];
                final isCorrect = chosenIdx == q.correctIndex;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      isCorrect
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      color: isCorrect
                          ? (theme.brightness == Brightness.dark
                              ? Colors.green.shade400
                              : Colors.green.shade700)
                          : theme.colorScheme.error,
                    ),
                    title: Text(
                      q.entry.german,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isCorrect
                          ? q.correctAnswer
                          : 'Your answer: ${q.options[chosenIdx]}\nCorrect: ${q.correctAnswer}',
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDone,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Back to Home'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onNewQuiz,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('New quiz'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
