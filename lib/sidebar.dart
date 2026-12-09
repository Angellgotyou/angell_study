import 'package:flutter/material.dart';

import 'models.dart';
import 'pdf_export.dart';
import 'store.dart';
import 'ui.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key, required this.store, this.onPicked});

  final AppStore store;
  final VoidCallback? onPicked;

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  final Set<String> _collapsed = {};

  AppStore get store => widget.store;

  void _toggle(String id) {
    setState(() {
      if (!_collapsed.remove(id)) _collapsed.add(id);
    });
  }

  Future<void> _pdf(BuildContext context, String name, List<PageDoc> pages) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportPagesPdf(name, pages);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("L'export PDF a échoué")),
      );
    }
  }

  Widget _menu(Map<String, String> items, void Function(String) onSelected) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, size: 18),
      tooltip: 'Options',
      padding: EdgeInsets.zero,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final e in items.entries)
          PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
    );
  }

  Widget _chevron(bool closed, {double size = 24}) {
    return AnimatedRotation(
      turns: closed ? 0 : 0.25,
      duration: const Duration(milliseconds: 200),
      child: Icon(Icons.chevron_right, size: size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Angell Study',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nouvelle matière',
                      icon: const Icon(Icons.add),
                      onPressed: () async {
                        final r = await askSubject(context);
                        if (r != null) store.addSubject(r[0], r[1]);
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    if (store.subjects.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Appuie sur + pour créer une matière.'),
                      ),
                    for (final s in store.subjects) ..._subject(context, s),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _subject(BuildContext context, Subject s) {
    final closed = _collapsed.contains(s.id);
    return [
      ListTile(
        dense: true,
        contentPadding: const EdgeInsets.only(left: 8, right: 4),
        leading: _chevron(closed),
        horizontalTitleGap: 0,
        title: Row(
          children: [
            Text(s.emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        trailing: _menu(
          {
            'chapter': 'Ajouter un chapitre',
            'edit': 'Modifier',
            'delete': 'Supprimer',
          },
          (v) async {
            if (v == 'chapter') {
              final n = await askText(context, 'Nouveau chapitre');
              if (n != null) {
                _collapsed.remove(s.id);
                store.addChapter(s, n);
              }
            } else if (v == 'edit') {
              final r = await askSubject(
                context,
                title: 'Modifier la matière',
                name: s.name,
                emoji: s.emoji,
              );
              if (r != null) store.editSubject(s, r[0], r[1]);
            } else if (v == 'delete') {
              if (await confirm(context, 'Supprimer "${s.name}" et tout son contenu ?')) {
                store.deleteSubject(s);
              }
            }
          },
        ),
        onTap: () => _toggle(s.id),
      ),
      if (!closed)
        for (final c in s.chapters) ..._chapter(context, s, c),
    ];
  }

  List<Widget> _chapter(BuildContext context, Subject s, Chapter c) {
    final closed = _collapsed.contains(c.id);
    return [
      ListTile(
        dense: true,
        contentPadding: const EdgeInsets.only(left: 24, right: 4),
        leading: _chevron(closed, size: 20),
        horizontalTitleGap: 0,
        title: Text(c.name, overflow: TextOverflow.ellipsis),
        trailing: _menu(
          {
            'page': 'Ajouter une page',
            'pdf': 'Exporter en PDF',
            'rename': 'Renommer',
            'delete': 'Supprimer',
          },
          (v) async {
            if (v == 'page') {
              _collapsed.remove(c.id);
              store.addPage(c);
              widget.onPicked?.call();
            } else if (v == 'pdf') {
              await _pdf(context, c.name, c.pages);
            } else if (v == 'rename') {
              final n = await askText(context, 'Renommer', initial: c.name);
              if (n != null) store.renameChapter(c, n);
            } else if (v == 'delete') {
              if (await confirm(context, 'Supprimer "${c.name}" et ses pages ?')) {
                store.deleteChapter(s, c);
              }
            }
          },
        ),
        onTap: () => _toggle(c.id),
      ),
      if (!closed)
        for (final p in c.pages)
          ListTile(
            dense: true,
            selected: p.id == store.selectedPageId,
            contentPadding: const EdgeInsets.only(left: 48, right: 4),
            leading: const Icon(Icons.description_outlined, size: 18),
            horizontalTitleGap: 8,
            title: Text(
              p.title.isEmpty ? 'Sans titre' : p.title,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: _menu(
              {
                'pdf': 'Exporter en PDF',
                'rename': 'Renommer',
                'delete': 'Supprimer',
              },
              (v) async {
                if (v == 'pdf') {
                  await _pdf(context, p.title, [p]);
                } else if (v == 'rename') {
                  final n = await askText(context, 'Renommer', initial: p.title);
                  if (n != null) store.renamePage(p, n);
                } else if (v == 'delete') {
                  if (await confirm(context, 'Supprimer cette page ?')) {
                    store.deletePage(c, p);
                  }
                }
              },
            ),
            onTap: () {
              store.select(p.id);
              widget.onPicked?.call();
            },
          ),
    ];
  }
}
