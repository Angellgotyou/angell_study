import 'package:flutter/material.dart';

const kEmojis = ['📘', '🧮', '🧪', '🌍', '📜', '💻', '🎨', '🎵', '⚽', '🧠', '📐', '🗣️'];

Future<String?> askText(
  BuildContext context,
  String title, {
  String initial = '',
  String hint = '',
}) async {
  final c = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim()),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  if (result == null || result.isEmpty) return null;
  return result;
}

/// Retourne [nom, emoji] ou null.
Future<List<String>?> askSubject(
  BuildContext context, {
  String title = 'Nouvelle matière',
  String name = '',
  String emoji = '📘',
}) {
  final c = TextEditingController(text: name);
  var selected = emoji;
  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Nom'),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in kEmojis)
                    GestureDetector(
                      onTap: () => setS(() => selected = e),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected == e
                              ? cs.primaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final n = c.text.trim();
                if (n.isEmpty) {
                  Navigator.pop(ctx);
                } else {
                  Navigator.pop(ctx, [n, selected]);
                }
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    ),
  );
}

/// Retourne [recto, verso] ou null.
Future<List<String>?> askCard(
  BuildContext context, {
  String front = '',
  String back = '',
}) {
  final f = TextEditingController(text: front);
  final b = TextEditingController(text: back);
  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(front.isEmpty && back.isEmpty ? 'Nouvelle carte' : 'Modifier la carte'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: f,
              autofocus: true,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: b,
              minLines: 1,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Réponse'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            final q = f.text.trim();
            final a = b.text.trim();
            if (q.isEmpty || a.isEmpty) {
              Navigator.pop(ctx);
            } else {
              Navigator.pop(ctx, [q, a]);
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String message,
    {String action = 'Supprimer'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return r ?? false;
}
