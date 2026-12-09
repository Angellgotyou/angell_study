import 'package:flutter/material.dart';

import 'models.dart';
import 'store.dart';
import 'widgets.dart';

int _byDue(TaskItem a, TaskItem b) {
  if (a.due == null && b.due == null) return 0;
  if (a.due == null) return 1;
  if (b.due == null) return -1;
  return a.due!.compareTo(b.due!);
}

class TasksView extends StatefulWidget {
  const TasksView({super.key, required this.store});

  final AppStore store;

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  bool _showDone = false;

  AppStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final open = store.tasks.where((t) => !t.done).toList()..sort(_byDue);
    final done = store.tasks.where((t) => t.done).toList();

    final overdue = open.where((t) => t.due != null && dateOnly(t.due!).isBefore(today)).toList();
    final dueToday = open.where((t) => t.due != null && dateOnly(t.due!) == today).toList();
    final upcoming = open.where((t) => t.due != null && !dateOnly(t.due!).isBefore(tomorrow)).toList();
    final undated = open.where((t) => t.due == null).toList();

    final total = store.tasks.length;
    final ratio = total == 0 ? 0.0 : done.length / total;

    var idx = 0;
    List<Widget> group(String title, List<TaskItem> items, {Color? color}) {
      if (items.isEmpty) return [];
      return [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(
            '$title · ${items.length}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        for (final t in items)
          FadeSlide(
            key: ValueKey('fs-${t.id}'),
            delay: Duration(milliseconds: 40 * (idx++ > 8 ? 8 : idx)),
            child: _TaskTile(store: store, task: t),
          ),
      ];
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            FadeSlide(
              child: GradientCard(
                colors: const [Color(0xFF0984E3), Color(0xFF74B9FF)],
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    ProgressRing(
                      value: ratio,
                      size: 82,
                      stroke: 9,
                      color: Colors.white,
                      child: Text(
                        '${(ratio * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${open.length} à faire',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${done.length} terminées sur $total',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0984E3),
                      ),
                      onPressed: () => showTaskSheet(context, store),
                      icon: const Icon(Icons.add),
                      label: const Text('Tâche'),
                    ),
                  ],
                ),
              ),
            ),
            if (store.tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: EmptyState(
                  emoji: '✅',
                  title: 'Aucune tâche',
                  subtitle: 'Ajoute tes devoirs et contrôles avec leur date.',
                ),
              ),
            ...group('En retard', overdue, color: Colors.red.shade400),
            ...group("Aujourd'hui", dueToday),
            ...group('À venir', upcoming),
            ...group('Sans date', undated),
            if (done.isNotEmpty) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: () => setState(() => _showDone = !_showDone),
                icon: AnimatedRotation(
                  turns: _showDone ? 0.25 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.chevron_right),
                ),
                label: Text('Terminées (${done.length})'),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _showDone
                    ? Column(
                        children: [
                          for (final t in done)
                            _TaskTile(key: ValueKey('d-${t.id}'), store: store, task: t),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({super.key, required this.store, required this.task});

  final AppStore store;
  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = store.subjectById(task.subjectId);
    final color = Color(s?.color ?? 0xFF6C5CE7);
    final overdue = !task.done && task.due != null && isOverdue(task.due!);

    return Dismissible(
      key: ValueKey('dis-${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => store.deleteTask(task),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withAlpha(140),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ListTile(
          onTap: () => showTaskSheet(context, store, task: task),
          leading: GestureDetector(
            onTap: () => store.toggleTask(task),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.done ? color : Colors.transparent,
                border: Border.all(color: color, width: 2),
              ),
              child: AnimatedScale(
                scale: task.done ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.elasticOut,
                child: const Icon(Icons.check, size: 18, color: Colors.white),
              ),
            ),
          ),
          title: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: task.done ? cs.onSurface.withAlpha(110) : cs.onSurface,
              decoration: task.done ? TextDecoration.lineThrough : TextDecoration.none,
            ),
            child: Text(task.title),
          ),
          subtitle: (task.due == null && s == null)
              ? null
              : Wrap(
                  spacing: 10,
                  children: [
                    if (task.due != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event,
                            size: 14,
                            color: overdue ? Colors.red.shade400 : null,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            dueLabel(task.due!),
                            style: TextStyle(
                              color: overdue ? Colors.red.shade400 : null,
                              fontWeight: overdue ? FontWeight.w700 : null,
                            ),
                          ),
                        ],
                      ),
                    if (s != null) Text('${s.emoji} ${s.name}'),
                  ],
                ),
        ),
      ),
    );
  }
}

// ---------- Feuille d'ajout / édition ----------

Future<void> showTaskSheet(BuildContext context, AppStore store, {TaskItem? task}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _TaskSheet(store: store, task: task),
  );
}

class _TaskSheet extends StatefulWidget {
  const _TaskSheet({required this.store, this.task});

  final AppStore store;
  final TaskItem? task;

  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  late final TextEditingController _title;
  DateTime? _due;
  String? _subjectId;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _due = widget.task?.due;
    _subjectId = widget.task?.subjectId;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _due ?? today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (d != null && mounted) setState(() => _due = d);
  }

  void _save() {
    final t = _title.text.trim();
    if (t.isEmpty) return;
    if (widget.task == null) {
      widget.store.addTask(t, due: _due, subjectId: _subjectId);
    } else {
      widget.store.updateTask(widget.task!, t, _due, _subjectId);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.task == null ? 'Nouvelle tâche' : 'Modifier la tâche',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                hintText: 'Ex : Réviser le chapitre 3',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Échéance', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text("Aujourd'hui"),
                  selected: _due != null && dateOnly(_due!) == today,
                  onSelected: (_) => setState(() => _due = today),
                ),
                ChoiceChip(
                  label: const Text('Demain'),
                  selected: _due != null &&
                      dateOnly(_due!) == today.add(const Duration(days: 1)),
                  onSelected: (_) =>
                      setState(() => _due = today.add(const Duration(days: 1))),
                ),
                ChoiceChip(
                  label: const Text('Dans une semaine'),
                  selected: _due != null &&
                      dateOnly(_due!) == today.add(const Duration(days: 7)),
                  onSelected: (_) =>
                      setState(() => _due = today.add(const Duration(days: 7))),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event, size: 16),
                  label: Text(_due == null ? 'Choisir…' : dueLabel(_due!)),
                  onPressed: _pickDate,
                ),
                if (_due != null)
                  ActionChip(
                    label: const Text('Sans date'),
                    onPressed: () => setState(() => _due = null),
                  ),
              ],
            ),
            if (widget.store.subjects.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Matière', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final s in widget.store.subjects)
                    ChoiceChip(
                      label: Text('${s.emoji} ${s.name}'),
                      selected: _subjectId == s.id,
                      onSelected: (sel) =>
                          setState(() => _subjectId = sel ? s.id : null),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
