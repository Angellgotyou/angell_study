import 'package:flutter/material.dart';

import 'models.dart';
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
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nouvelle matière',
                      icon: const Icon(Icons.add),
                      onPressed: () async {
                        final n = await askText(context, 'Nouvelle matière');
                        if (n != null) store.addSubject(n);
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
        leading: Icon(closed ? Icons.chevron_right : Icons.expand_more),
        horizontalTitleGap: 0,
        title: Row(
          children: [
            Icon(Icons.folder_outlined, size: 18, color: Color(s.color)),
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
          {'chapter': 'Ajouter un chapitre', 'rename': 'Renommer', 'delete': 'Supprimer'},
          (v) async {
            if (v == 'chapter') {
              final n = await askText(context, 'Nouveau chapitre');
              if (n != null) {
                _collapsed.remove(s.id);
                store.addChapter(s, n);
              }
            } else if (v == 'rename') {
              final n = await askText(context, 'Renommer', initial: s.name);
              if (n != null) store.renameSubject(s, n);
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
        leading: Icon(closed ? Icons.chevron_right : Icons.expand_more, size: 20),
        horizontalTitleGap: 0,
        title: Text(c.name, overflow: TextOverflow.ellipsis),
        trailing: _menu(
          {'page': 'Ajouter une page', 'rename': 'Renommer', 'delete': 'Supprimer'},
          (v) async {
            if (v == 'page') {
              _collapsed.remove(c.id);
              store.addPage(c);
              widget.onPicked?.call();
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
              {'rename': 'Renommer', 'delete': 'Supprimer'},
              (v) async {
                if (v == 'rename') {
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
