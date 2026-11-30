import 'dart:math';

import '../models/vocab_entry.dart';

class QuizQuestion {
  const QuizQuestion({
    required this.entry,
    required this.options,
    required this.correctIndex,
  });

  final VocabEntry entry;
  final List<String> options;
  final int correctIndex;

  String get correctAnswer => options[correctIndex];
}

class QuizBuildResult {
  const QuizBuildResult({
    required this.questions,
    required this.targetQuestionCount,
    required this.minDistinctTranslations,
    required this.distinctTranslationCount,
    required this.entryCount,
  });

  final List<QuizQuestion> questions;
  final int targetQuestionCount;
  final int minDistinctTranslations;
  final int distinctTranslationCount;
  final int entryCount;

  bool get canStart => questions.isNotEmpty;
}

class QuizGenerator {
  static const int defaultQuestionCount = 5;
  static const int defaultOptionCount = 4;
  static const int defaultWritingPromptCount = 5;

  static String _normalize(String text) => text.trim().toLowerCase();

  static int countDistinctTranslations(List<VocabEntry> entries) {
    return entries.map((e) => _normalize(e.english)).toSet().length;
  }

  static QuizBuildResult buildDailyQuiz(
    List<VocabEntry> entries, {
    int maxQuestions = defaultQuestionCount,
    int optionCount = defaultOptionCount,
    Random? random,
  }) {
    final rng = random ?? Random();

    // Keep one display string per distinct normalized English translation so
    // distractors are always unique choices drawn from other DB entries.
    final distinctByNormalized = <String, String>{};
    for (final entry in entries) {
      final normalized = _normalize(entry.english);
      if (normalized.isNotEmpty) {
        distinctByNormalized.putIfAbsent(normalized, () => entry.english.trim());
      }
    }

    if (distinctByNormalized.length < optionCount) {
      return QuizBuildResult(
        questions: const [],
        targetQuestionCount: maxQuestions,
        minDistinctTranslations: optionCount,
        distinctTranslationCount: distinctByNormalized.length,
        entryCount: entries.length,
      );
    }

    final shuffledEntries = List<VocabEntry>.from(entries)..shuffle(rng);
    final selectedEntries = shuffledEntries.take(maxQuestions).toList();

    final questions = <QuizQuestion>[];
    for (final entry in selectedEntries) {
      final correctText = entry.english.trim();
      final correctNormalized = _normalize(correctText);

      final distractorPool = distinctByNormalized.entries
          .where((kv) => kv.key != correctNormalized)
          .map((kv) => kv.value)
          .toList()
        ..shuffle(rng);

      final options = <String>[
        correctText,
        ...distractorPool.take(optionCount - 1),
      ]..shuffle(rng);

      questions.add(
        QuizQuestion(
          entry: entry,
          options: options,
          correctIndex: options.indexOf(correctText),
        ),
      );
    }

    return QuizBuildResult(
      questions: questions,
      targetQuestionCount: maxQuestions,
      minDistinctTranslations: optionCount,
      distinctTranslationCount: distinctByNormalized.length,
      entryCount: entries.length,
    );
  }

  static List<VocabEntry> pickWritingPrompts(
    List<VocabEntry> entries, {
    int count = defaultWritingPromptCount,
    Random? random,
  }) {
    if (entries.isEmpty) {
      return const [];
    }
    final rng = random ?? Random();
    final shuffled = List<VocabEntry>.from(entries)..shuffle(rng);
    return shuffled.take(count).toList();
  }
}
