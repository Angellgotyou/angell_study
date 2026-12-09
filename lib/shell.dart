import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dashboard.dart';
import 'flashcards.dart';
import 'focus.dart';
import 'notes.dart';
import 'pdf_export.dart';
import 'sidebar.dart';
import 'store.dart';
import 'tasks.dart';
import 'ui.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});

  final AppStore store;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  AppStore get store => widget.store;

  static const _titles = ['Accueil', 'Notes', 'Cartes', 'Tâches', 'Focus'];
  static const _icons = [
    Icons.home_outlined,
    Icons.edit_note_outlined,
    Icons.style_outlined,
    Icons.check_circle_outline,
    Icons.timer_outlined,
  ];
  static const _selIcons = [
    Icons.home,
    Icons.edit_note,
    Icons.style,
    Icons.check_circle,
    Icons.timer,
  ];

  void _go(int i) => setState(() => _tab = i);

  Widget _body(bool wide) {
    switch (_tab) {
      case 0:
        return DashboardView(
          store: store,
          onGo: _go,
          onOpenSubject: (s) {
            for (final c in s.chapters) {
              if (c.pages.isNotEmpty) {
                store.select(c.pages.first.id);
                break;
              }
            }
            _go(1);
          },
        );
      case 1:
        return NotesView(store: store, wide: wide);
      case 2:
        return FlashcardsView(store: store);
      case 3:
        return TasksView(store: store);
      default:
        return FocusView(store: store);
    }
  }

  Future<void> _exportCurrentPage(BuildContext context) async {
    final page = store.selectedPage;
    if (page == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportPagesPdf(page.title, [page]);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("L'export PDF a échoué")),
      );
    }
  }

  void _openSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final messenger = ScaffoldMessenger.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Mode sombre'),
                value: store.dark,
                onChanged: (_) {
                  store.toggleDark();
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Copier ma sauvegarde'),
                subtitle: const Text('Colle-la ensuite dans un fichier ou un message'),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: store.exportJson()));
                  if (ctx.mounted) Navigator.pop(ctx);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Sauvegarde copiée (les images ne sont pas incluses)'),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.restore_outlined),
                title: const Text('Restaurer depuis le presse-papiers'),
                subtitle: const Text('Remplace toutes tes données actuelles'),
                onTap: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  final text = data?.text ?? '';
                  if (!ctx.mounted) return;
                  final ok = await confirm(
                    ctx,
                    'Remplacer toutes tes données par la sauvegarde copiée ?',
                    action: 'Restaurer',
                  );
                  if (!ok) return;
                  final done = store.importJson(text);
                  if (ctx.mounted) Navigator.pop(ctx);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(done
                          ? 'Sauvegarde restaurée'
                          : "Ce texte n'est pas une sauvegarde valide"),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final wide = MediaQuery.of(context).size.width >= 840;
        final page = store.selectedPage;
        final bg = Theme.of(context).scaffoldBackgroundColor;
        final title = _tab == 1 && page != null
            ? (page.title.isEmpty ? 'Sans titre' : page.title)
            : _titles[_tab];

        final content = AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          child: KeyedSubtree(key: ValueKey(_tab), child: _body(wide)),
        );

        return Scaffold(
          appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(title, overflow: TextOverflow.ellipsis),
            actions: [
              if (_tab == 1) ...[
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
                if (page != null)
                  IconButton(
                    tooltip: 'Exporter en PDF',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => _exportCurrentPage(context),
                  ),
              ],
              IconButton(
                tooltip: 'Réglages',
                icon: const Icon(Icons.tune),
                onPressed: () => _openSettings(context),
              ),
            ],
          ),
          drawer: (_tab == 1 && !wide)
              ? Drawer(
                  child: Sidebar(
                    store: store,
                    onPicked: () => Navigator.of(context).pop(),
                  ),
                )
              : null,
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _tab,
                      onDestinationSelected: _go,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: bg,
                      destinations: [
                        for (var i = 0; i < _titles.length; i++)
                          NavigationRailDestination(
                            icon: Icon(_icons[i]),
                            selectedIcon: Icon(_selIcons[i]),
                            label: Text(_titles[i]),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: _go,
                  destinations: [
                    for (var i = 0; i < _titles.length; i++)
                      NavigationDestination(
                        icon: Icon(_icons[i]),
                        selectedIcon: Icon(_selIcons[i]),
                        label: _titles[i],
                      ),
                  ],
                ),
        );
      },
    );
  }
}
