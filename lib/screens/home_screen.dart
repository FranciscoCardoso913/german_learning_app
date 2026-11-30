import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/vocab_entry.dart';
import '../services/quiz_generator.dart';
import '../widgets/vocab_entry_dialog.dart';
import 'quiz_screen.dart';
import 'vocabulary_screen.dart';
import 'writing_practice_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<VocabEntry> _entries = const [];
  DailyQuizRecord? _lastQuiz;
  int _starterBannerCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final entries = await widget.database.getAllEntries();
    final lastQuiz = await widget.database.getLastQuizRecord();
    final starterBannerCount = await widget.database.getStarterPackBannerCount();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _lastQuiz = lastQuiz;
      _starterBannerCount = starterBannerCount;
      _loading = false;
    });
  }

  Future<void> _dismissStarterBanner() async {
    await widget.database.dismissStarterPackBanner();
    if (!mounted) return;
    setState(() {
      _starterBannerCount = 0;
    });
  }

  Future<void> _openScreen(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    await _refresh();
  }

  Future<void> _quickAddWord() async {
    final input = await showVocabEntryDialog(
      context,
      database: widget.database,
    );
    if (input == null) return;
    await widget.database.insertEntry(
      german: input.german,
      english: input.english,
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distinctTranslations = QuizGenerator.countDistinctTranslations(
      _entries,
    );
    final todayKey = DailyQuizRecord.formatDateKey(DateTime.now());
    final completedToday = _lastQuiz != null && _lastQuiz!.dateKey == todayKey;

    String quizBadge;
    if (distinctTranslations < QuizGenerator.defaultOptionCount) {
      final needed = QuizGenerator.defaultOptionCount - distinctTranslations;
      quizBadge = 'Need $needed more';
    } else if (completedToday) {
      quizBadge = 'Today: ${_lastQuiz!.score}/${_lastQuiz!.total}';
    } else {
      quizBadge = 'Ready';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('German Learning'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DE → EN',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_entries.length} ${_entries.length == 1 ? 'word or phrase' : 'words & phrases'} saved',
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    if (_starterBannerCount > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_stories_outlined,
                              size: 20,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'B1 starter pack loaded ($_starterBannerCount entries). Add, edit, or delete anytime.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Dismiss notice',
                              visualDensity: VisualDensity.compact,
                              onPressed: _dismissStarterBanner,
                              icon: Icon(
                                Icons.close,
                                size: 18,
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _HomeActionCard(
                      icon: Icons.quiz_outlined,
                      title: 'Daily Quiz',
                      subtitle: '5 words · 4 English choices',
                      badge: quizBadge,
                      badgeHighlighted: completedToday,
                      onTap: () => _openScreen(
                        QuizScreen(database: widget.database),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _HomeActionCard(
                      icon: Icons.edit_note_outlined,
                      title: 'Writing Practice',
                      subtitle: '5 random words · free text',
                      onTap: () => _openScreen(
                        WritingPracticeScreen(database: widget.database),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _HomeActionCard(
                      icon: Icons.menu_book_outlined,
                      title: 'Vocabulary',
                      subtitle: 'Add, edit, or delete entries',
                      badge: '${_entries.length}',
                      onTap: () => _openScreen(
                        VocabularyScreen(database: widget.database),
                      ),
                    ),
                  ],
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _quickAddWord,
        icon: const Icon(Icons.add),
        label: const Text('Add word'),
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.badgeHighlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  final bool badgeHighlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeHighlighted
                        ? Colors.green.withValues(alpha: 0.16)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: badgeHighlighted
                          ? (theme.brightness == Brightness.dark
                              ? Colors.green.shade300
                              : Colors.green.shade800)
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
