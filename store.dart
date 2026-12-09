import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class SearchHit {
  SearchHit(this.page, this.path, this.snippet);
  final PageDoc page;
  final String path;
  final String snippet;
}

class AppStore extends ChangeNotifier {
  List<Subject> subjects = [];
  bool dark = false;
  String? selectedPageId;
  Timer? _timer;

  static const palette = [
    0xFF6C5CE7,
    0xFF00B894,
    0xFFE17055,
    0xFF0984E3,
    0xFFFDCB6E,
    0xFFE84393,
  ];

  PageDoc? get selectedPage => findPage(selectedPageId);

  PageDoc? findPage(String? id) {
    if (id == null) return null;
    for (final s in subjects) {
      for (final c in s.chapters) {
        for (final p in c.pages) {
          if (p.id == id) return p;
        }
      }
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    dark = prefs.getBool('dark') ?? false;
    final raw = prefs.getString('data');
    if (raw != null) {
      try {
        subjects = (jsonDecode(raw) as List)
            .map((e) => Subject.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        subjects = [];
      }
    }
    if (subjects.isEmpty) _seed();
    selectedPageId ??= _firstPageId();
    notifyListeners();
  }

  String? _firstPageId() {
    for (final s in subjects) {
      for (final c in s.chapters) {
        if (c.pages.isNotEmpty) return c.pages.first.id;
      }
    }
    return null;
  }

  void _seed() {
    final page = PageDoc(title: 'Bienvenue sur Angell Study', blocks: [
      Block(type: BlockType.h1, text: 'Bienvenue 👋'),
      Block(
          text:
              'Cree des matieres, des chapitres et des pages dans le menu a gauche.'),
      Block(
          type: BlockType.bullet,
          text: "Tape / au debut d'une ligne pour changer le type de bloc."),
      Block(type: BlockType.todo, text: 'Essaie de cocher cette tache'),
      Block(type: BlockType.quote, text: 'Tout est enregistre automatiquement.'),
    ]);
    subjects = [
      Subject(name: 'Mes cours', color: palette[0], chapters: [
        Chapter(name: 'Demarrage', pages: [page]),
      ]),
    ];
    selectedPageId = page.id;
    changed(notify: false);
  }

  /// Sauvegarde (avec petit delai). [notify] = false pour la frappe de texte.
  void changed({bool notify = true}) {
    if (notify) notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'data', jsonEncode(subjects.map((s) => s.toJson()).toList()));
  }

  void toggleDark() {
    dark = !dark;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setBool('dark', dark));
  }

  void select(String? id) {
    selectedPageId = id;
    notifyListeners();
  }

  // ---- Matieres ----
  Subject addSubject(String name) {
    final s = Subject(name: name, color: palette[subjects.length % palette.length]);
    subjects.add(s);
    changed();
    return s;
  }

  void renameSubject(Subject s, String name) {
    s.name = name;
    changed();
  }

  void deleteSubject(Subject s) {
    subjects.remove(s);
    _fixSelection();
    changed();
  }

  // ---- Chapitres ----
  Chapter addChapter(Subject s, String name) {
    final c = Chapter(name: name);
    s.chapters.add(c);
    changed();
    return c;
  }

  void renameChapter(Chapter c, String name) {
    c.name = name;
    changed();
  }

  void deleteChapter(Subject s, Chapter c) {
    s.chapters.remove(c);
    _fixSelection();
    changed();
  }

  // ---- Pages ----
  PageDoc addPage(Chapter c, [String title = '']) {
    final p = PageDoc(title: title);
    c.pages.add(p);
    selectedPageId = p.id;
    changed();
    return p;
  }

  void renamePage(PageDoc p, String title) {
    p.title = title;
    p.updatedAt = DateTime.now();
    changed();
  }

  void deletePage(Chapter c, PageDoc p) {
    c.pages.remove(p);
    _fixSelection();
    changed();
  }

  void _fixSelection() {
    if (findPage(selectedPageId) == null) selectedPageId = null;
  }

  // ---- Recherche ----
  List<SearchHit> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final out = <SearchHit>[];
    for (final s in subjects) {
      for (final c in s.chapters) {
        for (final p in c.pages) {
          String? snippet;
          if (p.title.toLowerCase().contains(q)) {
            snippet = '';
          } else if (p.tags.any((t) => t.toLowerCase().contains(q))) {
            snippet = p.tags.map((t) => '#$t').join(' ');
          } else {
            for (final b in p.blocks) {
              if (b.text.toLowerCase().contains(q)) {
                snippet = b.text;
                break;
              }
            }
          }
          if (snippet != null) {
            out.add(SearchHit(p, '${s.name} › ${c.name}', snippet));
          }
        }
      }
    }
    return out;
  }
}
