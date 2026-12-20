import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../data/models/models.dart';
import '../../state/app_providers.dart';

enum _QuoteLangMode { both, si, en }

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  final _quickAddCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _rng = Random();

  int _activeTab = 0; // 0 = Do Instead, 1 = Quotes (1,591)
  String _quickDuration = '5m';
  String? _pickedTaskId;

  // Quotes Bento state
  String? _selectedSystem; // null => 8-system Bento Grid
  String _selectedFocus = 'All';
  bool _viewingSaved = false;
  String _searchQuery = '';
  int _quoteIdx = 0;
  _QuoteLangMode _langMode = _QuoteLangMode.both;

  static const _durations = ['', '2m', '5m', '10m', '15m'];

  static String _shortSystemName(String full) {
    switch (full) {
      case 'Classical Greek Philosophy & Virtue Ethics':
        return 'Greek Ethics';
      case 'Scientific Method & Rationalism':
        return 'Rationalism';
      case 'Modern Cognitive & Behavioral Psychology':
        return 'Psychology';
      default:
        return full;
    }
  }

  static String _shortSystemSubtitle(String full) {
    switch (full) {
      case 'Buddhism':
        return 'Dhammapada & Pali';
      case 'Zen':
        return 'Mindfulness & Clarity';
      case 'Stoicism':
        return 'Marcus, Seneca, Epictetus';
      case 'Wisdom':
        return 'Eastern & Classical';
      case 'Classical Greek Philosophy & Virtue Ethics':
        return 'Virtue & Reason';
      case 'Scientific Method & Rationalism':
        return 'Evidence & Logic';
      case 'Pragmatism':
        return 'Action & Results';
      case 'Modern Cognitive & Behavioral Psychology':
        return 'CBT & Habit Science';
      default:
        return 'Knowledge System';
    }
  }

  @override
  void dispose() {
    _quickAddCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitQuickTask() async {
    final text = _quickAddCtrl.text.trim();
    if (text.isEmpty) return;
    await ref.read(endriamProvider.notifier).addRescueTask(text, duration: _quickDuration);
    _quickAddCtrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  void _pickRandomTask(List<RescueTask> tasks) {
    if (tasks.isEmpty) return;
    final candidates = tasks.length > 1
        ? tasks.where((t) => t.id != _pickedTaskId).toList()
        : tasks;
    final chosen = candidates[_rng.nextInt(candidates.length)];
    setState(() => _pickedTaskId = chosen.id);
  }

  Future<void> _showEditTaskDialog(RescueTask task) async {
    final ec = context.ec;
    final titleCtrl = TextEditingController(text: task.title);
    String dur = _durations.contains(task.duration) ? task.duration : '';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: ec.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: ec.border),
          ),
          title: Text(
            'Edit Rescue Task',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleCtrl,
                maxLines: 2,
                autofocus: true,
                style: TextStyle(fontSize: 13.5, color: ec.textPrimary),
                decoration: InputDecoration(
                  hintText: 'What will you do when distracted?',
                  hintStyle: TextStyle(color: ec.textMuted, fontSize: 12.5),
                  filled: true,
                  fillColor: ec.surfaceSoft,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: ec.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Time (Optional)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: _durations.map((d) {
                  final active = dur == d;
                  return ChoiceChip(
                    label: Text(d.isEmpty ? 'None' : d),
                    selected: active,
                    selectedColor: ec.accentSoft,
                    backgroundColor: ec.surfaceSoft,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: active ? ec.accent : ec.textMuted,
                    ),
                    side: BorderSide(color: active ? ec.accent : ec.border),
                    onSelected: (_) => setDlgState(() => dur = d),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: ec.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: ec.accent, foregroundColor: ec.bg),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ref.read(endriamProvider.notifier).updateRescueTask(
            task.copyWith(title: titleCtrl.text.trim(), duration: dur),
          );
    }
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final tasks = ref.watch(endriamProvider.select((s) => s.rescueTasks));
    final quotesAsync = ref.watch(masterQuotesProvider);
    final totalQuotes = quotesAsync.valueOrNull?.length ?? 1591;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: ec.bg,
            border: Border(bottom: BorderSide(color: ec.border, width: 1)),
          ),
          child: Row(
            children: [
              _UnderlineTab(
                key: const Key('focus_tab_tasks'),
                label: 'Rescue Tasks (${tasks.length})',
                active: _activeTab == 0,
                onTap: () => setState(() => _activeTab = 0),
              ),
              _UnderlineTab(
                key: const Key('focus_tab_quotes'),
                label: 'Quotes ($totalQuotes)',
                active: _activeTab == 1,
                onTap: () => setState(() => _activeTab = 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: _activeTab == 0
              ? _buildTasksTab(context, tasks)
              : _buildQuotesTab(context, quotesAsync),
        ),
      ],
    );
  }

  Widget _buildTasksTab(BuildContext context, List<RescueTask> tasks) {
    final ec = context.ec;
    final picked = _pickedTaskId == null
        ? null
        : tasks.where((t) => t.id == _pickedTaskId).firstOrNull;
    final totalRescues = tasks.fold<int>(0, (sum, t) => sum + t.doneCount);

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('input_rescue_task'),
                      controller: _quickAddCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submitQuickTask(),
                      style: TextStyle(fontSize: 13.5, color: ec.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Add a task to do when distracted...',
                        hintStyle: TextStyle(fontSize: 12.5, color: ec.textMuted),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        filled: true,
                        fillColor: ec.surfaceSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    key: const Key('btn_add_rescue_task'),
                    borderRadius: BorderRadius.circular(11),
                    onTap: _submitQuickTask,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: ec.accent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        'Add',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: ec.bg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Time:', style: TextStyle(fontSize: 11, color: ec.textMuted, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      child: Row(
                        children: _durations.map((d) {
                          final selected = _quickDuration == d;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => setState(() => _quickDuration = d),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: selected ? ec.accentSoft : ec.surfaceSoft,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: selected ? ec.accent : ec.border),
                                ),
                                child: Text(
                                  d.isEmpty ? 'No time' : d,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected ? ec.accent : ec.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: Text(
                '${tasks.length} planned · $totalRescues rescues logged',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: ec.textMuted),
              ),
            ),
            if (tasks.isNotEmpty)
              InkWell(
                key: const Key('btn_pick_rescue'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => _pickRandomTask(tasks),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: ec.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ec.accent.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EndriamIcon(LucideGlyph.zap, size: 13, color: ec.accent),
                      const SizedBox(width: 5),
                      Text(
                        'Pick 1',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (picked != null) ...[
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: ec.accentSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ec.accent, width: 1.3),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        picked.duration.isNotEmpty
                            ? 'DO THIS NOW · ${picked.duration}'
                            : 'DO THIS NOW',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: ec.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        picked.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ec.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () async {
                    await ref.read(endriamProvider.notifier).completeRescueTask(picked.id);
                    if (mounted) setState(() => _pickedTaskId = null);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                    decoration: BoxDecoration(
                      color: ec.accent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      'Done',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ec.bg),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              children: [
                EndriamIcon(LucideGlyph.shieldCheck, size: 30, color: ec.accent),
                const SizedBox(height: 10),
                Text(
                  'Plan your distraction rescues',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
                ),
                const SizedBox(height: 5),
                Text(
                  'Add quick actions you want to do the moment you feel tempted to scroll or drift — like 15 pushups, drinking water, or reading 2 pages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.45, color: ec.textMuted),
                ),
              ],
            ),
          )
        else
          ...tasks.map((task) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _RescueTaskTile(
                  task: task,
                  highlighted: task.id == _pickedTaskId,
                  onDone: () async {
                    await ref.read(endriamProvider.notifier).completeRescueTask(task.id);
                    if (mounted && _pickedTaskId == task.id) {
                      setState(() => _pickedTaskId = null);
                    }
                  },
                  onEdit: () => _showEditTaskDialog(task),
                  onDelete: () async {
                    await ref.read(endriamProvider.notifier).deleteRescueTask(task.id);
                    if (mounted && _pickedTaskId == task.id) {
                      setState(() => _pickedTaskId = null);
                    }
                  },
                ),
              )),
      ],
    );
  }

  Widget _buildQuotesTab(BuildContext context, AsyncValue<List<MasterQuote>> quotesAsync) {
    final ec = context.ec;
    return quotesAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: ec.accent, strokeWidth: 2.2),
      ),
      error: (_, __) => Center(
        child: Text('Unable to load offline quotes.', style: TextStyle(color: ec.textMuted)),
      ),
      data: (allQuotes) {
        final bookmarks = ref.watch(bookmarkedQuotesProvider);
        final inReader = _selectedSystem != null || _viewingSaved || _searchQuery.trim().isNotEmpty;

        if (!inReader) {
          return _buildQuotesBentoGrid(context, allQuotes, bookmarks);
        }
        return _buildQuotesReader(context, allQuotes, bookmarks);
      },
    );
  }

  Widget _buildQuotesBentoGrid(
    BuildContext context,
    List<MasterQuote> allQuotes,
    Set<String> bookmarks,
  ) {
    final ec = context.ec;
    final counts = <String, int>{};
    for (final q in allQuotes) {
      counts[q.category] = (counts[q.category] ?? 0) + 1;
    }

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('input_quote_search'),
                controller: _searchCtrl,
                onSubmitted: (v) => setState(() {
                  _searchQuery = v.trim();
                  _quoteIdx = 0;
                }),
                style: TextStyle(fontSize: 13, color: ec.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search 1,591 quotes or authors...',
                  hintStyle: TextStyle(fontSize: 12, color: ec.textMuted),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  filled: true,
                  fillColor: ec.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: ec.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: ec.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              key: const Key('btn_saved_quotes'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() {
                _viewingSaved = true;
                _selectedSystem = null;
                _selectedFocus = 'All';
                _quoteIdx = 0;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: ec.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ec.border),
                ),
                child: Text(
                  'Saved (${bookmarks.length})',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Text(
          '8 KNOWLEDGE SYSTEMS · 4 LIFE FOCUSES EACH',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: ec.textMuted,
          ),
        ),
        const SizedBox(height: 10),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kKnowledgeSystems.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.48,
          ),
          itemBuilder: (ctx, i) {
            final sys = kKnowledgeSystems[i];
            final count = counts[sys] ?? 0;
            return InkWell(
              key: Key('bento_sys_$i'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                _selectedSystem = sys;
                _selectedFocus = 'All';
                _viewingSaved = false;
                _quoteIdx = 0;
              }),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: ec.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ec.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _shortSystemName(sys),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: ec.textPrimary,
                            ),
                          ),
                        ),
                        EndriamIcon(LucideGlyph.chevronRight, size: 15, color: ec.accent),
                      ],
                    ),
                    Text(
                      _shortSystemSubtitle(sys),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: ec.textMuted),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: ec.accentSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$count quotes',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: ec.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuotesReader(
    BuildContext context,
    List<MasterQuote> allQuotes,
    Set<String> bookmarks,
  ) {
    final ec = context.ec;
    final settings = ref.watch(settingsProvider);
    final query = _searchQuery.trim().toLowerCase();

    final filtered = allQuotes.where((q) {
      if (_selectedSystem != null && q.category != _selectedSystem) return false;
      if (_selectedFocus != 'All' && q.subtopic != _selectedFocus) return false;
      if (_viewingSaved && !bookmarks.contains(q.uniqueKey)) return false;
      if (query.isNotEmpty) {
        final hay = '${q.en} ${q.si} ${q.author} ${q.category} ${q.subtopic}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final safeIdx = filtered.isEmpty ? 0 : (_quoteIdx % filtered.length + filtered.length) % filtered.length;
    final current = filtered.isEmpty ? null : filtered[safeIdx];
    final isBookmarked = current != null && bookmarks.contains(current.uniqueKey);

    final headerLabel = _viewingSaved
        ? 'Saved Quotes'
        : (_selectedSystem != null ? _shortSystemName(_selectedSystem!) : 'Search Results');

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        Row(
          children: [
            InkWell(
              key: const Key('btn_bento_back'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() {
                _selectedSystem = null;
                _viewingSaved = false;
                _searchQuery = '';
                _searchCtrl.clear();
                _selectedFocus = 'All';
                _quoteIdx = 0;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: ec.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ec.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EndriamIcon(LucideGlyph.chevronLeft, size: 15, color: ec.accent),
                    const SizedBox(width: 4),
                    Text('Systems', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                headerLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: ec.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: ec.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LangMiniBtn(
                    label: 'EN+සිං',
                    active: _langMode == _QuoteLangMode.both,
                    onTap: () => setState(() => _langMode = _QuoteLangMode.both),
                  ),
                  _LangMiniBtn(
                    label: 'සිං',
                    active: _langMode == _QuoteLangMode.si,
                    onTap: () => setState(() => _langMode = _QuoteLangMode.si),
                  ),
                  _LangMiniBtn(
                    label: 'EN',
                    active: _langMode == _QuoteLangMode.en,
                    onTap: () => setState(() => _langMode = _QuoteLangMode.en),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            children: ['All', ...kLifeFocuses].map((focus) {
              final active = _selectedFocus == focus;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: InkWell(
                  key: Key('chip_focus_$focus'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() {
                    _selectedFocus = focus;
                    _quoteIdx = 0;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? ec.accentSoft : ec.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: active ? ec.accent : ec.border),
                    ),
                    child: Text(
                      focus == 'All' ? 'All Focuses' : focus,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: active ? ec.accent : ec.textMuted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        if (current == null)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              children: [
                Text(
                  _viewingSaved ? 'No saved quotes yet.' : 'No matching quotes.',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: ec.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  _viewingSaved
                      ? 'Tap Save on any quote while reading to bookmark it here.'
                      : 'Try switching Life Focus or clearing your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: ec.textMuted),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: ec.accentSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _shortSystemName(current.category),
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: ec.accent),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        current.subtopic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: ec.textMuted),
                      ),
                    ),
                    InkWell(
                      key: const Key('btn_bookmark_quote'),
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => ref.read(bookmarkedQuotesProvider.notifier).toggle(current.uniqueKey),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isBookmarked ? ec.accentSoft : ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: isBookmarked ? ec.accent : ec.border),
                        ),
                        child: Text(
                          isBookmarked ? 'Saved ✓' : 'Save',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: isBookmarked ? ec.accent : ec.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                if (_langMode == _QuoteLangMode.en || _langMode == _QuoteLangMode.both)
                  Text(
                    '“${current.en}”',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 14.5 * settings.englishFontScale,
                      height: 1.55,
                      fontWeight: FontWeight.w600,
                      color: ec.textPrimary,
                    ),
                  ),

                if (_langMode == _QuoteLangMode.both) ...[
                  const SizedBox(height: 12),
                  Divider(color: ec.border, height: 1),
                  const SizedBox(height: 12),
                ],

                if (_langMode == _QuoteLangMode.si || _langMode == _QuoteLangMode.both)
                  Text(
                    current.si,
                    style: TextStyle(
                      fontFamily: 'AbhayaLibre',
                      fontSize: 15 * settings.sinhalaFontScale,
                      height: 1.65,
                      fontWeight: FontWeight.w500,
                      color: _langMode == _QuoteLangMode.both ? ec.textMuted : ec.textPrimary,
                    ),
                  ),

                const SizedBox(height: 14),
                Text(
                  current.source.isNotEmpty
                      ? '— ${current.author} · ${current.source}'
                      : '— ${current.author}',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textMuted),
                ),

                const SizedBox(height: 14),
                Divider(color: ec.border, height: 1),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Text(
                      '${safeIdx + 1} / ${filtered.length}',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textMuted),
                    ),
                    const Spacer(),
                    InkWell(
                      key: const Key('btn_quote_prev'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _quoteIdx -= 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ec.border),
                        ),
                        child: Text('Prev', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                      ),
                    ),
                    const SizedBox(width: 7),
                    InkWell(
                      key: const Key('btn_quote_shuffle'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _quoteIdx = _rng.nextInt(filtered.length)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: ec.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ec.accent.withValues(alpha: 0.45)),
                        ),
                        child: Text('Shuffle', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent)),
                      ),
                    ),
                    const SizedBox(width: 7),
                    InkWell(
                      key: const Key('btn_quote_next'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _quoteIdx += 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: ec.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('Next', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.bg)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _UnderlineTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _UnderlineTab({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? ec.accent : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? ec.accent : ec.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _RescueTaskTile extends StatelessWidget {
  final RescueTask task;
  final bool highlighted;
  final VoidCallback onDone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RescueTaskTile({
    required this.task,
    required this.highlighted,
    required this.onDone,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: highlighted ? ec.accent : ec.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ec.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  task.duration.isNotEmpty
                      ? '${task.duration} · Completed ${task.doneCount}×'
                      : 'Completed ${task.doneCount}×',
                  style: TextStyle(fontSize: 11, color: ec.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            key: Key('btn_done_rescue_${task.id}'),
            borderRadius: BorderRadius.circular(10),
            onTap: onDone,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: ec.badgeEmerald.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ec.badgeEmerald.withValues(alpha: 0.45)),
              ),
              child: Text(
                '+1',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ec.badgeEmerald,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: EndriamIcon(LucideGlyph.editPencil, size: 15, color: ec.textMuted),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onDelete,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: EndriamIcon(LucideGlyph.trash, size: 15, color: ec.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LangMiniBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _LangMiniBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? ec.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: active ? ec.bg : ec.textMuted,
          ),
        ),
      ),
    );
  }
}
