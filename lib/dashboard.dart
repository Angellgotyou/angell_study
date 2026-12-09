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

class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.store,
    required this.onGo,
    required this.onOpenSubject,
  });

  final AppStore store;
  final void Function(int tab) onGo;
  final void Function(Subject s) onOpenSubject;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Bonne nuit';
    if (h < 12) return 'Bonjour';
    if (h < 18) return 'Bon après-midi';
    return 'Bonsoir';
  }

  Widget _hero(BuildContext context) {
    final streak = store.streak;
    return GradientCard(
      colors: const [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_greeting()} 👋',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  streak == 0
                      ? "Révise aujourd'hui pour lancer ta série !"
                      : 'Continue comme ça, ta série est en feu !',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.elasticOut,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: const Text('🔥', style: TextStyle(fontSize: 40)),
              ),
              AnimatedCounter(
                value: streak,
                suffix: streak > 1 ? ' jours' : ' jour',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat({
    required IconData icon,
    required int value,
    required String label,
    required List<Color> colors,
    required VoidCallback onTap,
    String suffix = '',
  }) {
    return GradientCard(
      colors: colors,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 8),
          AnimatedCounter(
            value: value,
            suffix: suffix,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _stats() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _stat(
                icon: Icons.style,
                value: store.dueCards,
                label: 'cartes à revoir',
                colors: const [Color(0xFF6C5CE7), Color(0xFF8E7CFF)],
                onTap: () => onGo(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _stat(
                icon: Icons.check_circle,
                value: store.openTasks,
                label: 'tâches à faire',
                colors: const [Color(0xFF0984E3), Color(0xFF74B9FF)],
                onTap: () => onGo(3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _stat(
                icon: Icons.timer,
                value: store.focusToday,
                suffix: ' min',
                label: "de focus aujourd'hui",
                colors: const [Color(0xFFE17055), Color(0xFFFAB1A0)],
                onTap: () => onGo(4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _stat(
                icon: Icons.edit_note,
                value: store.totalPages,
                label: 'pages de notes',
                colors: const [Color(0xFF00B894), Color(0xFF55EFC4)],
                onTap: () => onGo(1),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _upcoming(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tasks = store.tasks.where((t) => !t.done).toList()..sort(_byDue);
    if (tasks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withAlpha(140),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            Text('🎉', style: TextStyle(fontSize: 24)),
            SizedBox(width: 10),
            Expanded(child: Text('Aucune tâche en cours. Profites-en !')),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (final t in tasks.take(4))
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withAlpha(140),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(store.subjectById(t.subjectId)?.color ?? 0xFF6C5CE7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (t.due != null)
                  Text(
                    dueLabel(t.due!),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isOverdue(t.due!) ? Colors.red.shade400 : cs.primary,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _weekChart(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final data = store.focusWeek;
    final maxV = data.fold<int>(0, (m, v) => v > m ? v : m);
    const letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(140),
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        height: 130,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (data[i] > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('${data[i]}', style: const TextStyle(fontSize: 11)),
                      ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: maxV == 0 ? 0 : data[i] / maxV,
                      ),
                      duration: Duration(milliseconds: 600 + i * 90),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => Container(
                        width: 20,
                        height: 6 + 70 * t,
                        decoration: BoxDecoration(
                          color: data[i] > 0 ? cs.primary : cs.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      letters[now.subtract(Duration(days: 6 - i)).weekday - 1],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: i == 6 ? FontWeight.w800 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _subjects() {
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: store.subjects.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final s = store.subjects[i];
          return SizedBox(
            width: 180,
            child: GradientCard(
              colors: gradientFor(s.color),
              onTap: () => onOpenSubject(s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.emoji, style: const TextStyle(fontSize: 28)),
                  const Spacer(),
                  Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${s.pageCount} pages · ${s.cards.length} cartes',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            FadeSlide(child: _hero(context)),
            const SizedBox(height: 14),
            FadeSlide(delay: const Duration(milliseconds: 100), child: _stats()),
            FadeSlide(
              delay: const Duration(milliseconds: 200),
              child: const SectionTitle('Prochaines échéances'),
            ),
            FadeSlide(delay: const Duration(milliseconds: 260), child: _upcoming(context)),
            FadeSlide(
              delay: const Duration(milliseconds: 320),
              child: const SectionTitle('Focus de la semaine'),
            ),
            FadeSlide(delay: const Duration(milliseconds: 380), child: _weekChart(context)),
            if (store.subjects.isNotEmpty) ...[
              FadeSlide(
                delay: const Duration(milliseconds: 440),
                child: const SectionTitle('Mes matières'),
              ),
              FadeSlide(delay: const Duration(milliseconds: 500), child: _subjects()),
            ],
          ],
        ),
      ),
    );
  }
}
