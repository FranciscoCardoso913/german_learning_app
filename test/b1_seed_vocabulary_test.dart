import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:german_learning_app/data/b1_seed_vocabulary.dart';
import 'package:german_learning_app/models/vocab_entry.dart';
import 'package:german_learning_app/services/quiz_generator.dart';

void main() {
  group('b1SeedVocabulary', () {
    test('contains 250 non-empty entries with unique German and English values', () {
      expect(b1SeedVocabulary.length, 250);
      expect(b1SeedVocabulary.length, inInclusiveRange(200, 300));

      final germanSeen = <String>{};
      final englishSeen = <String>{};

      for (final item in b1SeedVocabulary) {
        final de = item.german.trim();
        final en = item.english.trim();
        expect(de, isNotEmpty);
        expect(en, isNotEmpty);

        final normalizedDe = de.toLowerCase();
        final normalizedEn = en.toLowerCase();

        expect(
          germanSeen.add(normalizedDe),
          isTrue,
          reason: 'Duplicate German seed entry: "$de"',
        );
        expect(
          englishSeen.add(normalizedEn),
          isTrue,
          reason: 'Duplicate English seed translation: "$en" (for "$de")',
        );
      }
    });

    test('includes a healthy mix of single words and multi-word phrases', () {
      final phrases = b1SeedVocabulary
          .where((item) => item.german.trim().contains(' '))
          .length;
      final singleWords = b1SeedVocabulary.length - phrases;

      expect(phrases, greaterThanOrEqualTo(60));
      expect(singleWords, greaterThanOrEqualTo(100));
    });

    test('builds valid 5-question, 4-option quizzes from the seed pack', () {
      final now = DateTime(2026, 11, 30);
      final entries = [
        for (var i = 0; i < b1SeedVocabulary.length; i++)
          VocabEntry(
            id: i + 1,
            german: b1SeedVocabulary[i].german,
            english: b1SeedVocabulary[i].english,
            createdAt: now,
            updatedAt: now,
          ),
      ];

      final result = QuizGenerator.buildDailyQuiz(entries, random: Random(99));
      expect(result.canStart, isTrue);
      expect(result.questions.length, 5);
      for (final q in result.questions) {
        expect(q.options.length, 4);
        expect(q.options.map((o) => o.toLowerCase()).toSet().length, 4);
        expect(q.correctAnswer, q.entry.english);
      }
    });
  });
}
