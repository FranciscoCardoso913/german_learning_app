import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:german_learning_app/app.dart';
import 'package:german_learning_app/data/app_database.dart';
import 'package:german_learning_app/screens/writing_practice_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<AppDatabase> _openTestDb({bool seedStarterPack = false}) {
  return AppDatabase.open(
    customPath: inMemoryDatabasePath,
    factory: databaseFactoryFfiNoIsolate,
    seedStarterPack: seedStarterPack,
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  testWidgets('add, edit, and delete vocabulary from Home and Vocabulary screens',
      (tester) async {
    final db = await _openTestDb();
    addTearDown(db.close);

    await tester.pumpWidget(GermanLearningApp(database: db));
    await tester.pumpAndSettle();

    expect(find.text('0 words & phrases saved'), findsOneWidget);

    await tester.tap(find.text('Add word'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'die Entscheidung',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'the decision',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('1 word or phrase saved'), findsOneWidget);

    await tester.tap(find.text('Vocabulary'));
    await tester.pumpAndSettle();

    expect(find.text('die Entscheidung'), findsOneWidget);
    expect(find.text('the decision'), findsOneWidget);

    // Edit entry
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'decision');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('decision'), findsOneWidget);

    // Delete entry
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('No vocabulary yet'), findsOneWidget);
  });

  testWidgets('daily quiz handles small DB and runs 4-choice quiz when ready',
      (tester) async {
    final db = await _openTestDb();
    addTearDown(db.close);

    await db.insertEntry(german: 'der Tisch', english: 'the table');
    await db.insertEntry(german: 'das Buch', english: 'the book');

    await tester.pumpWidget(GermanLearningApp(database: db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daily Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Need a few more entries'), findsOneWidget);

    await db.insertEntry(german: 'die Tür', english: 'the door');
    await db.insertEntry(german: 'das Fenster', english: 'the window');
    await db.insertEntry(german: 'der Stuhl', english: 'the chair');

    // Return to Home and re-open Quiz
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 5'), findsOneWidget);

    for (var q = 0; q < 5; q++) {
      final optionButtons = find.byType(OutlinedButton);
      expect(optionButtons, findsNWidgets(4));
      await tester.tap(optionButtons.first);
      await tester.pumpAndSettle();

      final nextLabel = q == 4 ? 'See results' : 'Next question';
      await tester.tap(find.text(nextLabel));
      await tester.pumpAndSettle();
    }

    expect(find.text('Quiz complete'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Today: '), findsOneWidget);
  });

  testWidgets('writing practice shows up to 5 words and accepts free text',
      (tester) async {
    final db = await _openTestDb();
    addTearDown(db.close);

    await db.insertEntry(german: 'der Kaffee', english: 'the coffee');
    await db.insertEntry(german: 'morgen', english: 'tomorrow');
    await db.insertEntry(german: 'vielleicht', english: 'maybe');

    await tester.pumpWidget(GermanLearningApp(database: db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Writing Practice'));
    await tester.pumpAndSettle();

    expect(find.text('Prompt words (3)'), findsOneWidget);
    expect(find.text('der Kaffee'), findsOneWidget);
    expect(find.text('the coffee'), findsNothing);

    await tester.tap(find.text('Translations'));
    await tester.pumpAndSettle();
    expect(find.text('the coffee'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Morgen trinke ich vielleicht Kaffee.',
    );
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('5 words · Free writing'), findsOneWidget);
    expect(
      await db.getWritingDraft(),
      'Morgen trinke ich vielleicht Kaffee.',
    );
  });

  testWidgets('first launch loads B1 starter pack and makes quiz ready immediately',
      (tester) async {
    final db = await _openTestDb(seedStarterPack: true);
    addTearDown(db.close);

    await tester.pumpWidget(GermanLearningApp(database: db));
    await tester.pumpAndSettle();

    expect(find.text('250 words & phrases saved'), findsOneWidget);
    expect(find.textContaining('B1 starter pack loaded (250 entries)'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss notice'));
    await tester.pumpAndSettle();
    expect(find.textContaining('B1 starter pack loaded'), findsNothing);

    await tester.tap(find.text('Daily Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 5'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNWidgets(4));
  });

  testWidgets('warns and blocks duplicate German entries on add and edit',
      (tester) async {
    final db = await _openTestDb(seedStarterPack: false);
    addTearDown(db.close);

    await db.insertEntry(german: 'auf jeden Fall', english: 'definitely');
    await db.insertEntry(german: 'die Übung', english: 'the exercise');

    await tester.pumpWidget(GermanLearningApp(database: db));
    await tester.pumpAndSettle();

    // Try adding a duplicate from Home (different casing + spaces)
    await tester.tap(find.text('Add word'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  AUF JEDEN FALL ',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'in any case',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(
      find.text('"auf jeden Fall" already exists (definitely).'),
      findsOneWidget,
    );
    expect((await db.getAllEntries()).length, 2);

    // Close dialog and open Vocabulary to test duplicate check on edit
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocabulary'));
    await tester.pumpAndSettle();

    // Tap edit on "die Übung" (newest entry, first Edit button)
    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();

    // Changing to match another entry is blocked with a clear warning
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'auf jeden fall',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('"auf jeden Fall" already exists (definitely).'),
      findsOneWidget,
    );

    // Changing to a non-duplicate German text clears the error and saves
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'die Übungen',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('"auf jeden Fall" already exists (definitely).'),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('die Übungen'), findsOneWidget);
    expect((await db.getAllEntries()).length, 2);
  });

  testWidgets(
      'writing practice copies draft to clipboard and wraps buttons cleanly on narrow widths',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>;
        copiedText = args['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final db = await _openTestDb(seedStarterPack: false);
    addTearDown(db.close);

    await db.insertEntry(german: 'auf jeden Fall', english: 'definitely');
    await db.insertEntry(german: 'die Herausforderung', english: 'challenge');

    await tester.pumpWidget(
      MaterialApp(home: WritingPracticeScreen(database: db)),
    );
    await tester.pumpAndSettle();

    const draft = 'Auf jeden Fall nehme ich die Herausforderung an.';
    await tester.enterText(find.byType(TextField), draft);
    await tester.pump(const Duration(milliseconds: 450));

    await tester.ensureVisible(find.text('Copy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();

    expect(copiedText, draft);
    expect(find.text('Copied to clipboard'), findsOneWidget);
  });
}
