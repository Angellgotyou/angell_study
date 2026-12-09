import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'store.dart';
import 'ui.dart';
import 'widgets.dart';

// ---------- Liste des paquets ----------

class FlashcardsView extends StatelessWidget {
  const FlashcardsView({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final subjects = store.subjects;
    if (subjects.isEmpty) {
      return const EmptyState(
        emoji: '🃏',
        title: 'Pas encore de matière',
        subtitle: 'Crée une matière dans Notes pour ajouter des cartes.',
      );
    }
    final due = store.dueCards;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            FadeSlide(
              child: GradientCard(
                colors: const [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedCounter(
                            value: due,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            due == 1 ? 'carte à revoir' : 'cartes à revoir',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF6C5CE7),
                      ),
                      onPressed: store.totalCards == 0
                          ? null
                          : () => Navigator.of(context).push(slideRoute<void>(
                                ReviewScreen(
                                  store: store,
                                  subjects: store.subjects,
                                  title: 'Toutes les matières',
                                ),
                              )),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Tout réviser'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < subjects.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FadeSlide(
                  delay: Duration(milliseconds: 90 * (i + 1)),
                  child: _DeckCard(store: store, subject: subjects[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({required this.store, required this.subject});

  final AppStore store;
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final s = subject;
    final btn = FilledButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: Color(s.color),
    );
    return GradientCard(
      colors: gradientFor(s.color),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(s.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${s.cards.length} cartes · ${s.dueCount} à revoir',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              FilledButton(
                style: btn,
                onPressed: s.cards.isEmpty
                    ? null
                    : () => Navigator.of(context).push(slideRoute<void>(
                          ReviewScreen(store: store, subjects: [s], title: s.name),
                        )),
                child: const Text('Réviser'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                ),
                onPressed: () => Navigator.of(context)
                    .push(slideRoute<void>(ManageCardsScreen(store: store, subject: s))),
                child: const Text('Gérer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Gestion des cartes ----------

class ManageCardsScreen extends StatelessWidget {
  const ManageCardsScreen({super.key, required this.store, required this.subject});

  final AppStore store;
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final cards = subject.cards;
        return Scaffold(
          appBar: AppBar(title: Text('${subject.emoji} ${subject.name}')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              final r = await askCard(context);
              if (r != null) store.addCard(subject, r[0], r[1]);
            },
            icon: const Icon(Icons.add),
            label: const Text('Carte'),
          ),
          body: cards.isEmpty
              ? const EmptyState(
                  emoji: '🃏',
                  title: 'Aucune carte',
                  subtitle: 'Ajoute ta première carte avec le bouton +',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  children: [
                    for (var i = 0; i < cards.length; i++)
                      Dismissible(
                        key: ValueKey(cards[i].id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.red.shade400,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => store.deleteCard(subject, cards[i]),
                        child: FadeSlide(
                          delay: Duration(milliseconds: 40 * (i > 8 ? 8 : i)),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withAlpha(140),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ListTile(
                              onTap: () async {
                                final r = await askCard(
                                  context,
                                  front: cards[i].front,
                                  back: cards[i].back,
                                );
                                if (r != null) store.editCard(cards[i], r[0], r[1]);
                              },
                              title: Text(
                                cards[i].front,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                cards[i].back,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var k = 0; k < 5; k++)
                                    Container(
                                      width: 7,
                                      height: 7,
                                      margin: const EdgeInsets.only(left: 3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: k < cards[i].box
                                            ? Color(subject.color)
                                            : cs.outlineVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

// ---------- Session de révision ----------

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.store,
    required this.subjects,
    required this.title,
  });

  final AppStore store;
  final List<Subject> subjects;
  final String title;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late List<Flashcard> _queue;
  int _initial = 0;
  int _known = 0;
  int _answered = 0;
  bool _flipped = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _build(onlyDue: true);
  }

  void _build({required bool onlyDue}) {
    final all = <Flashcard>[];
    for (final s in widget.subjects) {
      for (final c in s.cards) {
        if (!onlyDue || c.isDue) all.add(c);
      }
    }
    all.shuffle(Random());
    _queue = all;
    _initial = all.length;
    _known = 0;
    _answered = 0;
    _flipped = false;
    _started = false;
  }

  Subject? _subjectOf(Flashcard c) {
    for (final s in widget.subjects) {
      if (s.cards.contains(c)) return s;
    }
    return null;
  }

  void _rate(bool known) {
    if (_queue.isEmpty) return;
    final card = _queue.removeAt(0);
    widget.store.rate(card, known);
    HapticFeedback.selectionClick();
    setState(() {
      _started = true;
      _answered++;
      if (known) {
        _known++;
      } else {
        _queue.add(card);
      }
      _flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final finished = _started && _queue.isEmpty;
    final Widget body;
    if (_queue.isEmpty && !_started) {
      body = EmptyState(
        emoji: '🎉',
        title: 'Rien à revoir pour le moment',
        subtitle: 'Toutes tes cartes sont à jour.',
        action: FilledButton(
          onPressed: () => setState(() => _build(onlyDue: false)),
          child: const Text('Réviser quand même'),
        ),
      );
    } else if (finished) {
      body = _summary(context);
    } else {
      body = _session(context);
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: body,
    );
  }

  Widget _summary(BuildContext context) {
    return Stack(
      children: [
        EmptyState(
          emoji: '🏆',
          title: 'Session terminée !',
          subtitle: '$_initial cartes maîtrisées · $_answered réponses données',
          action: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Terminer'),
          ),
        ),
        const Positioned.fill(child: Confetti()),
      ],
    );
  }

  Widget _session(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final card = _queue.first;
    final subject = _subjectOf(card);
    final progress = _initial == 0 ? 0.0 : (_initial - _queue.length) / _initial;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: v, minHeight: 8),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text('${_queue.length} restantes'),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.15, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: GestureDetector(
                    key: ValueKey('card-$_answered'),
                    onTap: () => setState(() => _flipped = !_flipped),
                    child: _FlipCard(
                      flipped: _flipped,
                      front: _face(
                        context,
                        label: 'QUESTION',
                        text: card.front,
                        colors: gradientFor(subject?.color ?? 0xFF6C5CE7),
                        hint: 'Touche pour retourner',
                      ),
                      back: _face(
                        context,
                        label: 'RÉPONSE',
                        text: card.back,
                        colors: const [Color(0xFF00B894), Color(0xFF55EFC4)],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedOpacity(
                opacity: _flipped ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: IgnorePointer(
                  ignoring: !_flipped,
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade400,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: () => _rate(false),
                          icon: const Icon(Icons.replay),
                          label: const Text('À revoir'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: () => _rate(true),
                          icon: const Icon(Icons.check),
                          label: const Text('Je savais'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _face(
    BuildContext context, {
    required String label,
    required String text,
    required List<Color> colors,
    String? hint,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colors.first.withAlpha(90),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
          if (hint != null)
            Center(
              child: Text(hint, style: const TextStyle(color: Colors.white70)),
            ),
        ],
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.flipped,
    required this.front,
    required this.back,
  });

  final bool flipped;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: flipped ? 1 : 0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
      builder: (context, v, _) {
        final showBack = v > 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(v * pi),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(pi),
                  child: back,
                )
              : front,
        );
      },
    );
  }
}
