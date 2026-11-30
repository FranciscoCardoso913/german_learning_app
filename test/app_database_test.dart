import 'package:flutter_test/flutter_test.dart';
import 'package:german_learning_app/data/app_database.dart';
import 'package:german_learning_app/models/vocab_entry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('persists vocabulary CRUD, quiz record, and writing draft in SQLite', () async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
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
}
