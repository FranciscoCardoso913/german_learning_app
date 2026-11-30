import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:german_learning_app/data/app_database.dart';
import 'package:german_learning_app/data/b1_seed_vocabulary.dart';
import 'package:german_learning_app/models/vocab_entry.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('persists vocabulary CRUD, quiz record, and writing draft in SQLite', () async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
      seedStarterPack: false,
    );
    addTearDown(db.close);

    expect(await db.getAllEntries(), isEmpty);

    final first = await db.insertEntry(
      german: '  der Bahnhof  ',
      english: '  the train station ',
    );
    final second = await db.insertEntry(
      german: 'eigentlich',
      english: 'actually',
    );

    expect(first.id, isNotNull);
    expect(first.german, 'der Bahnhof');
    expect(first.english, 'the train station');

    final listed = await db.getAllEntries();
    expect(listed.length, 2);
    expect(listed.first.id, second.id);

    await db.updateEntry(first.copyWith(english: 'train station'));
    final afterUpdate = await db.getAllEntries();
    expect(
      afterUpdate.firstWhere((e) => e.id == first.id).english,
      'train station',
    );

    await db.deleteEntry(second.id!);
    expect((await db.getAllEntries()).length, 1);

    expect(await db.getLastQuizRecord(), isNull);
    await db.saveQuizRecord(
      const DailyQuizRecord(dateKey: '2026-11-30', score: 4, total: 5),
    );
    final record = await db.getLastQuizRecord();
    expect(record?.dateKey, '2026-11-30');
    expect(record?.score, 4);
    expect(record?.total, 5);

    expect(await db.getWritingDraft(), '');
    await db.saveWritingDraft('Ich gehe zum Bahnhof.');
    expect(await db.getWritingDraft(), 'Ich gehe zum Bahnhof.');
  });

  test('seeds B1 starter pack once on first launch and respects user edits/deletes', () async {
    final tempDir = await Directory.systemTemp.createTemp('german_app_seed_');
    addTearDown(() => tempDir.delete(recursive: true));
    final dbPath = p.join(tempDir.path, 'test.db');

    // First launch seeds all 250 B1 entries.
    final db1 = await AppDatabase.open(
      customPath: dbPath,
      factory: databaseFactoryFfi,
    );
    final seeded = await db1.getAllEntries();
    expect(seeded.length, b1SeedVocabulary.length);
    expect(await db1.getStarterPackBannerCount(), b1SeedVocabulary.length);

    // User deletes one entry, edits another, adds a custom entry, and dismisses banner.
    final toDelete = seeded.first;
    final toEdit = seeded[1];
    await db1.deleteEntry(toDelete.id!);
    await db1.updateEntry(toEdit.copyWith(english: 'my custom meaning'));
    final added = await db1.insertEntry(
      german: 'die Sonderregelung',
      english: 'special regulation',
    );
    await db1.dismissStarterPackBanner();
    await db1.close();

    // Second launch must not re-seed deleted entries or overwrite user edits.
    final db2 = await AppDatabase.open(
      customPath: dbPath,
      factory: databaseFactoryFfi,
    );
    addTearDown(db2.close);

    final afterReopen = await db2.getAllEntries();
    expect(afterReopen.length, b1SeedVocabulary.length); // -1 deleted + 1 added
    expect(afterReopen.first.id, added.id);
    expect(afterReopen.any((e) => e.id == toDelete.id), isFalse);
    expect(
      afterReopen.firstWhere((e) => e.id == toEdit.id).english,
      'my custom meaning',
    );
    expect(await db2.getStarterPackBannerCount(), 0);
  });

  test('preserves pre-existing user entries when upgrading to B1 starter pack', () async {
    final tempDir = await Directory.systemTemp.createTemp('german_app_upgrade_');
    addTearDown(() => tempDir.delete(recursive: true));
    final dbPath = p.join(tempDir.path, 'upgrade.db');

    // Simulate an existing install before the seed pack existed.
    final oldDb = await AppDatabase.open(
      customPath: dbPath,
      factory: databaseFactoryFfi,
      seedStarterPack: false,
    );
    await oldDb.insertEntry(german: 'auf jeden Fall', english: 'for sure');
    await oldDb.insertEntry(german: 'das Heimweh', english: 'homesickness');
    await oldDb.close();

    // Upgrading with seedStarterPack enabled adds missing B1 entries without overwriting existing ones.
    final upgradedDb = await AppDatabase.open(
      customPath: dbPath,
      factory: databaseFactoryFfi,
    );
    addTearDown(upgradedDb.close);

    final entries = await upgradedDb.getAllEntries();
    expect(entries.length, b1SeedVocabulary.length + 1);
    expect(
      entries
          .firstWhere((e) => e.german == 'auf jeden Fall')
          .english,
      'for sure',
    );
    expect(
      entries.firstWhere((e) => e.german == 'das Heimweh').english,
      'homesickness',
    );
    expect(
      await upgradedDb.getStarterPackBannerCount(),
      b1SeedVocabulary.length - 1,
    );
  });

  test('blocks duplicate German entries on insert and update (case/trim/umlaut insensitive)',
      () async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
      seedStarterPack: false,
    );
    addTearDown(db.close);

    final first = await db.insertEntry(
      german: 'die Übung',
      english: 'the exercise',
    );
    final second = await db.insertEntry(
      german: 'auf jeden Fall',
      english: 'definitely',
    );

    // Duplicate on insert (different case + leading/trailing whitespace + umlaut)
    await expectLater(
      () => db.insertEntry(german: '  DIE üBUNG ', english: 'practice'),
      throwsA(isA<DuplicateVocabException>()),
    );
    expect((await db.getAllEntries()).length, 2);

    // Editing own entry (translation + own casing) is allowed
    final updatedFirst = await db.updateEntry(
      first.copyWith(german: 'Die Übung', english: 'exercise / practice'),
    );
    expect(updatedFirst.german, 'Die Übung');
    expect(updatedFirst.english, 'exercise / practice');

    // Editing German text to collide with another entry is blocked
    await expectLater(
      () => db.updateEntry(second.copyWith(german: '  die übung  ')),
      throwsA(isA<DuplicateVocabException>()),
    );

    final all = await db.getAllEntries();
    expect(all.length, 2);
    expect(
      all.firstWhere((e) => e.id == second.id).german,
      'auf jeden Fall',
    );
  });
}
