import 'package:flutter/material.dart';

import 'editor.dart';
import 'sidebar.dart';
import 'store.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final wide = MediaQuery.of(context).size.width >= 840;
        final page = store.selectedPage;
        final body = page == null
            ? const _Empty()
            : PageEditor(key: ValueKey(page.id), store: store, page: page);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              page == null
                  ? 'Angell Study'
                  : (page.title.isEmpty ? 'Sans titre' : page.title),
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Rechercher',
                icon: const Icon(Icons.search),
                onPressed: () async {
                  final id = await showSearch<String?>(
                    context: context,
                    delegate: PageSearch(store),
                  );
                  if (id != null) store.select(id);
                },
              ),
              IconButton(
                tooltip: store.dark ? 'Mode clair' : 'Mode sombre',
                icon: Icon(store.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                onPressed: store.toggleDark,
              ),
            ],
          ),
          drawer: wide
              ? null
              : Drawer(
                  child: Sidebar(
                    store: store,
                    onPicked: () => Navigator.of(context).pop(),
                  ),
                ),
          body: wide
              ? Row(
                  children: [
                    SizedBox(width: 300, child: Sidebar(store: store)),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                )
              : body,
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_note, size: 56),
            SizedBox(height: 12),
            Text(
              'Aucune page ouverte',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
              'Ouvre le menu : crée une matière, un chapitre, puis une page.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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
    final hits = store.search(query);
    if (query.trim().isEmpty) {
      return const Center(child: Text('Cherche dans les titres, tags et textes'));
    }
    if (hits.isEmpty) return const Center(child: Text('Aucun résultat'));
    return ListView(
      children: [
        for (final h in hits)
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(h.page.title.isEmpty ? 'Sans titre' : h.page.title),
            subtitle: Text(
              h.snippet.isEmpty ? h.path : '${h.path}\n${h.snippet}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: h.snippet.isNotEmpty,
            onTap: () => close(context, h.page.id),
          ),
      ],
    );
  }
}
