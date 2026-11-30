import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:german_learning_app/models/vocab_entry.dart';
import 'package:german_learning_app/services/quiz_generator.dart';

VocabEntry _entry(int id, String german, String english) {
  final now = DateTime(2026, 11, 30, 12, id);
  return VocabEntry(
    id: id,
    german: german,
    english: english,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('QuizGenerator.buildDailyQuiz', () {
    test('returns unavailable when fewer than 4 entries exist', () {
      final entries = [
        _entry(1, 'der Tisch', 'the table'),
        _entry(2, 'das Buch', 'the book'),
        _entry(3, 'die Tür', 'the door'),
      ];

      final result = QuizGenerator.buildDailyQuiz(entries, random: Random(1));

      expect(result.canStart, isFalse);
      expect(result.questions, isEmpty);
      expect(result.distinctTranslationCount, 3);
      expect(result.minDistinctTranslations, 4);
    });

    test('requires 4 distinct English translations for distractors', () {
      final entries = [
        _entry(1, 'der Tisch', 'table'),
        _entry(2, 'die Tafel', 'Table '),
        _entry(3, 'das Buch', 'book'),
        _entry(4, 'die Tür', 'door'),
      ];

      final result = QuizGenerator.buildDailyQuiz(entries, random: Random(2));

      expect(result.canStart, isFalse);
      expect(result.distinctTranslationCount, 3);
    });

    test('builds 4 questions when exactly 4 distinct entries exist', () {
      final entries = [
        _entry(1, 'der Tisch', 'the table'),
        _entry(2, 'das Buch', 'the book'),
        _entry(3, 'die Tür', 'the door'),
        _entry(4, 'das Fenster', 'the window'),
      ];

      final result = QuizGenerator.buildDailyQuiz(entries, random: Random(3));

      expect(result.canStart, isTrue);
      expect(result.questions.length, 4);
      for (final q in result.questions) {
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.correctAnswer, q.entry.english);
      }
    });

    test('picks 5 unique entries with 4 distinct options each when DB >= 5', () {
      final entries = [
        _entry(1, 'der Tisch', 'the table'),
        _entry(2, 'das Buch', 'the book'),
        _entry(3, 'die Tür', 'the door'),
        _entry(4, 'das Fenster', 'the window'),
        _entry(5, 'der Stuhl', 'the chair'),
        _entry(6, 'die Lampe', 'the lamp'),
        _entry(7, 'auf jeden Fall', 'definitely'),
      ];

      final result = QuizGenerator.buildDailyQuiz(entries, random: Random(42));

      expect(result.canStart, isTrue);
      expect(result.questions.length, 5);
      final askedIds = result.questions.map((q) => q.entry.id).toSet();
      expect(askedIds.length, 5);

      final allEnglish = entries.map((e) => e.english).toSet();
      for (final q in result.questions) {
        expect(q.options.length, 4);
        expect(q.options.map((o) => o.toLowerCase()).toSet().length, 4);
        expect(q.options[q.correctIndex], q.entry.english);
        for (final opt in q.options) {
          expect(allEnglish.contains(opt), isTrue);
        }
      }
    });
  });

  group('QuizGenerator.pickWritingPrompts', () {
    test('handles empty, small, and large lists cleanly', () {
      expect(QuizGenerator.pickWritingPrompts(const []), isEmpty);

      final small = [
        _entry(1, 'hallo', 'hello'),
        _entry(2, 'tschüss', 'bye'),
      ];
      expect(QuizGenerator.pickWritingPrompts(small, random: Random(1)).length, 2);

      final large = List.generate(
        8,
        (i) => _entry(i + 1, 'Wort $i', 'word $i'),
      );
      final prompts = QuizGenerator.pickWritingPrompts(large, random: Random(7));
      expect(prompts.length, 5);
      expect(prompts.map((e) => e.id).toSet().length, 5);
    });
  });
}
