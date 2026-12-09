import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'store.dart';
import 'widgets.dart';

class FocusView extends StatelessWidget {
  const FocusView({super.key, required this.store});

  final AppStore store;

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final f = store.focus;
    return ListenableBuilder(
      listenable: f,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final color = f.breakMode ? const Color(0xFF00B894) : const Color(0xFFE17055);
        final options = f.breakMode ? const [5, 10, 15] : const [15, 25, 45, 60];

        return Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    FadeSlide(
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Focus'),
                            icon: Icon(Icons.psychology_outlined),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Pause'),
                            icon: Icon(Icons.coffee_outlined),
                          ),
                        ],
                        selected: {f.breakMode},
                        onSelectionChanged: (s) => f.setBreak(s.first),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FadeSlide(
                      delay: const Duration(milliseconds: 80),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          for (final m in options)
                            ChoiceChip(
                              label: Text('$m min'),
                              selected: f.targetMinutes == m,
                              onSelected: f.running ? null : (_) => f.setMinutes(m),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeSlide(
                      delay: const Duration(milliseconds: 160),
                      child: Center(
                        child: ProgressRing(
                          value: f.progress,
                          size: 270,
                          stroke: 16,
                          color: color,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _fmt(f.remaining),
                                style: const TextStyle(
                                  fontSize: 56,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                f.breakMode ? 'Détends-toi ☕' : 'Concentre-toi 🎯',
                                style: TextStyle(color: cs.onSurface.withAlpha(150)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          onPressed: f.reset,
                          iconSize: 28,
                          icon: const Icon(Icons.restart_alt),
                          tooltip: 'Réinitialiser',
                        ),
                        const SizedBox(width: 20),
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: color,
                              shape: const CircleBorder(),
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: f.running ? f.pause : f.start,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: Icon(
                                f.running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                key: ValueKey(f.running),
                                size: 48,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!f.breakMode && store.subjects.isNotEmpty) ...[
                      const SectionTitle('Matière travaillée'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text('Aucune'),
                            selected: f.subjectId == null,
                            onSelected: (_) => f.setSubject(null),
                          ),
                          for (final s in store.subjects)
                            ChoiceChip(
                              label: Text('${s.emoji} ${s.name}'),
                              selected: f.subjectId == s.id,
                              onSelected: (_) => f.setSubject(s.id),
                            ),
                        ],
                      ),
                    ],
                    const SectionTitle("Aujourd'hui"),
                    Row(
                      children: [
                        Expanded(
                          child: GradientCard(
                            colors: const [Color(0xFFE17055), Color(0xFFFAB1A0)],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedCounter(
                                  value: store.focusToday,
                                  suffix: ' min',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const Text('de focus', style: TextStyle(color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GradientCard(
                            colors: const [Color(0xFFF39C12), Color(0xFFFFD27F)],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text('🔥', style: TextStyle(fontSize: 24)),
                                    const SizedBox(width: 4),
                                    AnimatedCounter(
                                      value: store.streak,
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                const Text('jours de série', style: TextStyle(color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (f.justFinished) ...[
              const Positioned.fill(child: Confetti()),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(20),
                    color: cs.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '🎉 Bravo ! +${f.lastMinutes} min de focus',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: cs.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(onPressed: f.ack, child: const Text('OK')),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
