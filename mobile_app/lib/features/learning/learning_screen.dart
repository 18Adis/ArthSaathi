// Arth Saathi account data integration v1
import '../../core/services/auth_service.dart';
import '../../core/services/account_data_service.dart';
import '../../l10n/plus_copy.dart';

import 'package:url_launcher/url_launcher.dart';

import 'dart:async';

// Arth Saathi consolidated localization v1
import '../../l10n/backend_text.dart';
import '../../l10n/generated/app_localizations.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/services/learning_service.dart';
import '../../core/theme/app_theme.dart';

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key, this.initialLessonId});
  final String? initialLessonId;

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  Map<String, dynamic>? _lesson;
  Map<String, dynamic>? _quizResult;

  List<Map<String, dynamic>> _lessons = [];

  String? _todayId;
  String? _date;
  String? _error;

  int? _selectedAnswer;

  bool _loading = true;
  bool _submitting = false;
  final Set<String> _completed = {};
  bool _progressLoaded = false;
  String? _token;
  String? _category;

  @override
  void initState() {
    super.initState();
    _token = AuthService.accessToken;
    AuthService.session.addListener(_authChanged);
    loadLessons();
  }

  @override
  void dispose() {
    AuthService.session.removeListener(_authChanged);
    super.dispose();
  }

  void _authChanged() {
    final token = AuthService.accessToken;
    if (_token == token || !mounted) return;
    setState(() {
      _token = token;
      _completed.clear();
      _progressLoaded = false;
      _selectedAnswer = null;
      _quizResult = null;
    });
    unawaited(_loadProgress());
  }

  Future<void> _loadProgress() async {
    final token = AuthService.accessToken;
    if (token == null) return;
    try {
      final result = await AccountDataService.progress();
      if (!mounted || AuthService.accessToken != token) return;
      final completed = (result['lessons'] as List)
          .where((row) => row['completed'] == true)
          .map((row) => row['lesson_id'].toString());
      setState(() {
        _completed.addAll(completed);
        _progressLoaded = true;
      });
    } catch (_) {
      if (mounted && AuthService.accessToken == token)
        setState(() => _progressLoaded = false);
    }
  }

  Map<String, dynamic>? get _nextLesson {
    for (final lesson in _lessons) {
      if (!_completed.contains(lesson['id']) && lesson['id'] != _lesson?['id'])
        return lesson;
    }
    return null;
  }

  Future<void> loadLessons() async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedAnswer = null;
      _quizResult = null;
    });

    try {
      final today = await LearningService.getTodayLesson();
      final lessons = await LearningService.getAllLessons();

      if (!mounted) return;

      setState(() {
        _lesson = Map<String, dynamic>.from(today['lesson']);
        _todayId = _lesson!['id'];
        _date = today['date'];
        _lessons = lessons;
        for (final lesson in lessons) {
          if (lesson['id'] == widget.initialLessonId) {
            _lesson = lesson;
            break;
          }
        }
      });
      unawaited(_loadProgress());
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = l.chatConnectionError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void selectLesson(Map<String, dynamic> lesson) {
    setState(() {
      _lesson = lesson;
      _selectedAnswer = null;
      _quizResult = null;
      _error = null;
    });
  }

  Future<void> submitAnswer() async {
    if (_selectedAnswer == null ||
        _lesson == null ||
        _submitting ||
        _quizResult != null) {
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final token = AuthService.accessToken;
      final lessonId = _lesson!['id'] as String;
      final signedIn = token != null;
      final result = await LearningService.submitQuiz(
        lessonId,
        _selectedAnswer!,
      );

      if (!mounted || AuthService.accessToken != token) return;

      setState(() {
        _quizResult = result;
        if (result['correct'] == true &&
            (!signedIn || result['progress_saved'] == true)) {
          _completed.add(lessonId);
        }
      });
      if (signedIn && result['progress_saved'] == true)
        unawaited(_loadProgress());
      if (signedIn && result['progress_saved'] != true) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.accountProgressNotSaved)));
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error is AuthException
            ? l.accountSessionExpired
            : l.chatConnectionError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Widget progressCard() {
    final copy = PlusCopy.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final count = _lessons
        .where((lesson) => _completed.contains(lesson['id']))
        .length;
    final total = _lessons.length;
    final known = _token == null || _progressLoaded;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(copy['progress'], style: t.titleLarge),
            const SizedBox(height: 5),
            Text(
              _token == null
                  ? copy['session']
                  : (_progressLoaded
                        ? copy['saved']
                        : copy['unverifiedProgress']),
              style: t.bodySmall,
            ),
            if (known) ...[
              const SizedBox(height: 9),
              Text(
                '$count / $total ${copy['completed']}',
                style: t.titleMedium?.copyWith(color: c.primary),
              ),
              const SizedBox(height: 8),
              Semantics(
                label: '$count / $total ${copy['completed']}',
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : count / total,
                  minHeight: 8,
                ),
              ),
            ],
            if (_nextLesson != null && known) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _submitting
                    ? null
                    : () => selectLesson(_nextLesson!),
                icon: const Icon(Icons.arrow_forward),
                label: Text(copy['continue']),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget lessonCard() {
    final lesson = _lesson!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: AppTheme.navy,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.menu_book_outlined, color: Colors.white, size: 38),

          const SizedBox(height: 12),

          Text(
            lesson['id'] == _todayId
                ? "${l.learningToday} | ${_date ?? ''}"
                : l.learningFinancial,
            style: const TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 12),

          Text(
            localizedBackendText(l, lesson['title']),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "${localizedBackendText(l, lesson['category'])} | "
            "${lesson['duration_minutes']} ${l.learningMinutes}",
            style: const TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 20),

          Text(
            localizedBackendText(l, lesson['content']),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget exampleCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.learningExample,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              localizedBackendText(l, _lesson!['example']),
              style: const TextStyle(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget quizCard() {
    final options = _lesson!['options'] as List;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.learningQuiz,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(
              localizedBackendText(l, _lesson!['question']),
              style: const TextStyle(fontSize: 17),
            ),

            const SizedBox(height: 16),

            ...List.generate(options.length, (index) {
              final selected = _selectedAnswer == index;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),

                child: ListTile(
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey.shade400,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),

                  selected: selected,

                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),

                  title: Text(localizedBackendText(l, options[index])),

                  onTap: _submitting || _quizResult != null
                      ? null
                      : () {
                          setState(() {
                            _selectedAnswer = index;
                            _quizResult = null;
                            _error = null;
                          });
                        },
                ),
              );
            }),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.burgundy,
                ),

                onPressed:
                    _selectedAnswer == null ||
                        _submitting ||
                        _quizResult != null
                    ? null
                    : submitAnswer,

                child: Text(_submitting ? l.learningChecking : l.learningCheck),
              ),
            ),

            if (_quizResult != null) ...[
              const SizedBox(height: 20),

              Row(
                children: [
                  Icon(
                    _quizResult!['correct']
                        ? Icons.check_circle
                        : Icons.info_outline,
                    color: _quizResult!['correct']
                        ? Colors.green
                        : Colors.orange,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      _quizResult!['correct']
                          ? l.learningCorrect
                          : l.learningIncorrect,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Text(
                "${l.learningCorrectAnswer}: ${localizedBackendText(l, _quizResult!['correct_answer'])}",
              ),

              const SizedBox(height: 8),

              Text(localizedBackendText(l, _quizResult!['explanation'])),
              if (_quizResult!['correct'] != true) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _selectedAnswer = null;
                    _quizResult = null;
                  }),
                  icon: const Icon(Icons.refresh),
                  label: Text(PlusCopy.of(context)['retryQuiz']),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget lessonLibrary() {
    final categories = _lessons
        .map((lesson) => lesson['category'] as String)
        .toSet()
        .toList();
    final filtered = _category == null
        ? _lessons
        : _lessons.where((lesson) => lesson['category'] == _category).toList();
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.library_books_outlined),

        title: Text(
          l.learningExplore,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        subtitle: Text('${_lessons.length} ${l.learningAvailable}'),

        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: Text(PlusCopy.of(context)['all']),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final category in categories)
                  ChoiceChip(
                    label: Text(localizedBackendText(l, category)),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
          ),
          ...filtered.map((lesson) {
            return ListTile(
              leading: Icon(
                _completed.contains(lesson['id'])
                    ? Icons.check_circle_outline
                    : Icons.menu_book_outlined,
              ),

              title: Text(localizedBackendText(l, lesson['title'])),

              subtitle: Text(localizedBackendText(l, lesson['category'])),

              selected: lesson['id'] == _lesson?['id'],

              trailing: const Icon(Icons.chevron_right),

              onTap: _submitting ? null : () => selectLesson(lesson),
            );
          }),
        ],
      ),
    );
  }

  Widget sourceLink() {
    final source = _lesson?['source_url'];
    final uri = Uri.tryParse(source?.toString() ?? '');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        !const {
          'www.rbi.org.in',
          'rbi.org.in',
          'www.npci.org.in',
          'npci.org.in',
        }.contains(uri.host)) {
      return const SizedBox.shrink();
    }
    return OutlinedButton.icon(
      onPressed: () async {
        try {
          if (!await launchUrl(uri, mode: LaunchMode.externalApplication))
            throw StateError('Unable to open');
        } catch (_) {
          if (mounted)
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l.schemeWebError)));
        }
      },
      icon: const Icon(Icons.open_in_new),
      label: Text(PlusCopy.of(context)['source']),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(l.dailyLearning),

        actions: [
          IconButton(
            tooltip: l.learningReload,
            onPressed: _loading || _submitting ? null : loadLessons,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _lesson == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Text(_error ?? l.learningNone),

                    const SizedBox(height: 12),

                    FilledButton(
                      onPressed: loadLessons,
                      child: Text(l.commonRetry),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),

                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        progressCard(),
                        const SizedBox(height: 16),
                        lessonCard(),

                        const SizedBox(height: 16),

                        Text(l.contentNotice),
                        exampleCard(),
                        sourceLink(),

                        const SizedBox(height: 16),

                        quizCard(),

                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(_error!),
                          ),

                        const SizedBox(height: 16),

                        lessonLibrary(),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
