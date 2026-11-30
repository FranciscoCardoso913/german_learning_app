import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/vocab_entry.dart';

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static const _dbFileName = 'german_learning.db';
  static const _vocabTable = 'vocab_entries';
  static const _metaTable = 'app_meta';

  static const _keyLastQuizDate = 'last_quiz_date';
  static const _keyLastQuizScore = 'last_quiz_score';
  static const _keyLastQuizTotal = 'last_quiz_total';
  static const _keyWritingDraft = 'writing_draft';

  static bool _ffiInitialized = false;

  static Future<AppDatabase> open({
    String? customPath,
    DatabaseFactory? factory,
  }) async {
    final DatabaseFactory dbFactory;
    if (factory != null) {
      dbFactory = factory;
    } else if (Platform.isLinux || Platform.isWindows) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        _ffiInitialized = true;
      }
      dbFactory = databaseFactoryFfi;
    } else {
      dbFactory = sqflite.databaseFactory;
    }

    final String dbPath;
    if (customPath != null) {
      dbPath = customPath;
    } else if (Platform.isLinux || Platform.isWindows) {
      final supportDir = await getApplicationSupportDirectory();
      await supportDir.create(recursive: true);
      dbPath = p.join(supportDir.path, _dbFileName);
    } else {
      final databasesDir = await sqflite.getDatabasesPath();
      dbPath = p.join(databasesDir, _dbFileName);
    }

    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_vocabTable (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              german TEXT NOT NULL,
              english TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE $_metaTable (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      ),
    );

    return AppDatabase._(db);
  }

  Future<List<VocabEntry>> getAllEntries() async {
    final rows = await _db.query(
      _vocabTable,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(VocabEntry.fromMap).toList();
  }

  Future<VocabEntry> insertEntry({
    required String german,
    required String english,
  }) async {
    final now = DateTime.now();
    final entry = VocabEntry(
      german: german.trim(),
      english: english.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final id = await _db.insert(_vocabTable, entry.toMap());
    return entry.copyWith(id: id);
  }

  Future<VocabEntry> updateEntry(VocabEntry entry) async {
    if (entry.id == null) {
      throw ArgumentError('Cannot update a VocabEntry without an id.');
    }
    final updated = entry.copyWith(
      german: entry.german.trim(),
      english: entry.english.trim(),
      updatedAt: DateTime.now(),
    );
    await _db.update(
      _vocabTable,
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [updated.id],
    );
    return updated;
  }

  Future<void> deleteEntry(int id) async {
    await _db.delete(
      _vocabTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<DailyQuizRecord?> getLastQuizRecord() async {
    final rows = await _db.query(
      _metaTable,
      where: 'key IN (?, ?, ?)',
      whereArgs: [_keyLastQuizDate, _keyLastQuizScore, _keyLastQuizTotal],
    );
    final map = {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
    final dateKey = map[_keyLastQuizDate];
    final score = int.tryParse(map[_keyLastQuizScore] ?? '');
    final total = int.tryParse(map[_keyLastQuizTotal] ?? '');
    if (dateKey == null || score == null || total == null) {
      return null;
    }
    return DailyQuizRecord(dateKey: dateKey, score: score, total: total);
  }

  Future<void> saveQuizRecord(DailyQuizRecord record) async {
    await _db.transaction((txn) async {
      await _putMeta(txn, _keyLastQuizDate, record.dateKey);
      await _putMeta(txn, _keyLastQuizScore, record.score.toString());
      await _putMeta(txn, _keyLastQuizTotal, record.total.toString());
    });
  }

  Future<String> getWritingDraft() async {
    final rows = await _db.query(
      _metaTable,
      where: 'key = ?',
      whereArgs: [_keyWritingDraft],
      limit: 1,
    );
    if (rows.isEmpty) {
      return '';
    }
    return rows.first['value'] as String;
  }

  Future<void> saveWritingDraft(String text) async {
    await _putMeta(_db, _keyWritingDraft, text);
  }

  Future<void> _putMeta(
    DatabaseExecutor executor,
    String key,
    String value,
  ) async {
    await executor.insert(
      _metaTable,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> close() => _db.close();
}
