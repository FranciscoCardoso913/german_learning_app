class VocabEntry {
  const VocabEntry({
    this.id,
    required this.german,
    required this.english,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String german;
  final String english;
  final DateTime createdAt;
  final DateTime updatedAt;

  VocabEntry copyWith({
    int? id,
    String? german,
    String? english,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VocabEntry(
      id: id ?? this.id,
      german: german ?? this.german,
      english: english ?? this.english,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'german': german,
      'english': english,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory VocabEntry.fromMap(Map<String, Object?> map) {
    return VocabEntry(
      id: map['id'] as int?,
      german: map['german'] as String,
      english: map['english'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }
}

class DailyQuizRecord {
  const DailyQuizRecord({
    required this.dateKey,
    required this.score,
    required this.total,
  });

  final String dateKey;
  final int score;
  final int total;

  static String formatDateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
