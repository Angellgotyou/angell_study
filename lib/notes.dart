import 'package:flutter/material.dart';

import 'editor.dart';
import 'sidebar.dart';
import 'store.dart';
import 'widgets.dart';

class NotesView extends StatelessWidget {
  const NotesView({super.key, required this.store, required this.wide});

  final AppStore store;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final page = store.selectedPage;
    final Widget body = page == null
        ? EmptyState(
            emoji: '📝',
            title: 'Aucune page ouverte',
            subtitle: 'Crée une matière, un chapitre, puis une page.',
            action: wide
                ? null
                : FilledButton.icon(
                    onPressed: () => Scaffold.of(context).openDrawer(),
                    icon: const Icon(Icons.menu),
                    label: const Text('Ouvrir le menu'),
                  ),
          )
        : PageEditor(key: ValueKey(page.id), store: store, page: page);

    if (!wide) return body;
    return Row(
      children: [
        SizedBox(width: 300, child: Sidebar(store: store)),
        const VerticalDivider(width: 1),
        Expanded(child: body),
      ],
    );
  }
}

class PageSearch extends SearchDelegate<String?> {
  PageSearch(this.store) : super(searchFieldLabel: 'Rechercher…');

  final AppStore store;

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _list(context);

  @override
  Widget buildSuggestions(BuildContext context) => _list(context);

  Widget _list(BuildContext context) {
    if (query.trim().isEmpty) {
      return const EmptyState(
        emoji: '🔎',
        title: 'Cherche dans tes notes',
        subtitle: 'Titres, tags et textes',
      );
    }
    final hits = store.search(query);
    if (hits.isEmpty) {
      return const EmptyState(emoji: '🫥', title: 'Aucun résultat');
    }
    return ListView(
      children: [
        for (var i = 0; i < hits.length; i++)
          FadeSlide(
            delay: Duration(milliseconds: 40 * (i > 8 ? 8 : i)),
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(hits[i].page.title.isEmpty ? 'Sans titre' : hits[i].page.title),
              subtitle: Text(
                hits[i].snippet.isEmpty
                    ? hits[i].path
                    : '${hits[i].path}\n${hits[i].snippet}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: hits[i].snippet.isNotEmpty,
              onTap: () => close(context, hits[i].page.id),
            ),
          ),
      ],
    );
  }
}
