import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class SearchHit {
  SearchHit(this.page, this.path, this.snippet);
  final PageDoc page;
  final String path;
  final String snippet;
}

class AppStore extends ChangeNotifier {
  List<Subject> subjects = [];
  List<TaskItem> tasks = [];
  Map<String, int> focusByDay = {};
  Map<String, int> focusBySubject = {};
  Set<String> activeDays = {};
  bool dark = false;
  String? selectedPageId;
  Timer? _timer;

  late final FocusController focus = FocusController(this);

  static const palette = [
    0xFF6C5CE7,
    0xFF00B894,
    0xFFE17055,
    0xFF0984E3,
    0xFFE84393,
    0xFFF39C12,
  ];

  static const _intervals = [0, 1, 2, 4, 7, 14];

  // ---------- Chargement / sauvegarde ----------

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    dark = prefs.getBool('dark') ?? false;
    final raw = prefs.getString('data');
    if (raw != null) {
      try {
        _loadFrom(jsonDecode(raw));
      } catch (_) {
        subjects = [];
      }
    }
    if (subjects.isEmpty) _seed();
    selectedPageId ??= _firstPageId();
    notifyListeners();
  }

  void _loadFrom(dynamic d) {
    if (d is List) {
      subjects = d
          .map((e) => Subject.fromJson(e as Map<String, dynamic>))
          .toList();
      return;
    }
    final m = d as Map<String, dynamic>;
    subjects = ((m['subjects'] as List?) ?? [])
        .map((e) => Subject.fromJson(e as Map<String, dynamic>))
        .toList();
    tasks = ((m['tasks'] as List?) ?? [])
        .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
        .toList();
    focusByDay = ((m['focusByDay'] as Map?) ?? {})
        .map<String, int>((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    focusBySubject = ((m['focusBySubject'] as Map?) ?? {})
        .map<String, int>((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    activeDays =
        ((m['activeDays'] as List?) ?? []).map((e) => e.toString()).toSet();
  }

  Map<String, dynamic> _toMap() => {
        'v': 2,
        'subjects': subjects.map((s) => s.toJson()).toList(),
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'focusByDay': focusByDay,
        'focusBySubject': focusBySubject,
        'activeDays': activeDays.toList(),
      };

  String exportJson() => jsonEncode(_toMap());

  bool importJson(String raw) {
    try {
      _loadFrom(jsonDecode(raw));
      selectedPageId = _firstPageId();
      changed();
      return true;
    } catch (_) {
      return false;
    }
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
              'Crée des matières, des chapitres et des pages dans le menu de gauche.'),
      Block(
          type: BlockType.bullet,
          text: "Tape / au début d'une ligne pour changer le type de bloc."),
      Block(type: BlockType.todo, text: 'Essaie de cocher cette tâche'),
      Block(
          type: BlockType.callout,
          text: 'Tout est enregistré automatiquement.'),
      Block(type: BlockType.table, cells: [
        ['Fonction', 'Où ?'],
        ['Cartes', "Onglet Cartes"],
        ['Focus', 'Onglet Focus'],
      ]),
    ]);
    final subject = Subject(
      name: 'Mes cours',
      color: palette[0],
      emoji: '📘',
      chapters: [
        Chapter(name: 'Démarrage', pages: [page]),
      ],
      cards: [
        Flashcard(
            front: 'Comment changer le type d\'un bloc ?',
            back: "Tape / au début de la ligne, puis choisis le type."),
        Flashcard(
            front: 'À quoi servent les flashcards ?',
            back: 'À réviser avec des rappels espacés.'),
      ],
    );
    subjects = [subject];
    tasks = [
      TaskItem(
        title: 'Créer ma première matière',
        due: DateTime.now(),
        subjectId: subject.id,
      ),
    ];
    selectedPageId = page.id;
    changed(notify: false);
  }

  /// Sauvegarde avec un petit délai. [notify] = false pour la frappe de texte.
  void changed({bool notify = true}) {
    if (notify) notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('data', jsonEncode(_toMap()));
  }

  void toggleDark() {
    dark = !dark;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setBool('dark', dark));
  }

  // ---------- Recherche d'éléments ----------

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

  Subject? subjectOfPage(String id) {
    for (final s in subjects) {
      for (final c in s.chapters) {
        for (final p in c.pages) {
          if (p.id == id) return s;
        }
      }
    }
    return null;
  }

  Subject? subjectById(String? id) {
    if (id == null) return null;
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  void select(String? id) {
    selectedPageId = id;
    notifyListeners();
  }

  // ---------- Statistiques ----------

  int get dueCards => subjects.fold(0, (n, s) => n + s.dueCount);
  int get totalCards => subjects.fold(0, (n, s) => n + s.cards.length);
  int get totalPages => subjects.fold(0, (n, s) => n + s.pageCount);
  int get openTasks => tasks.where((t) => !t.done).length;
  int get focusToday => focusByDay[dayKey(DateTime.now())] ?? 0;

  List<int> get focusWeek {
    final now = DateTime.now();
    return [
      for (var i = 6; i >= 0; i--)
        focusByDay[dayKey(now.subtract(Duration(days: i)))] ?? 0,
    ];
  }

  int get streak {
    var n = 0;
    var d = DateTime.now();
    if (!activeDays.contains(dayKey(d))) {
      d = d.subtract(const Duration(days: 1));
    }
    while (activeDays.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  void markActive() => activeDays.add(dayKey(DateTime.now()));

  // ---------- Matières ----------

  Subject addSubject(String name, [String emoji = '📘']) {
    final s = Subject(
      name: name,
      emoji: emoji,
      color: palette[subjects.length % palette.length],
    );
    subjects.add(s);
    changed();
    return s;
  }

  void editSubject(Subject s, String name, String emoji) {
    s.name = name;
    s.emoji = emoji;
    changed();
  }

  void deleteSubject(Subject s) {
    subjects.remove(s);
    for (final t in tasks) {
      if (t.subjectId == s.id) t.subjectId = null;
    }
    _fixSelection();
    changed();
  }

  // ---------- Chapitres ----------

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

  // ---------- Pages ----------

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

  // ---------- Flashcards ----------

  Flashcard addCard(Subject s, String front, String back) {
    final c = Flashcard(front: front, back: back);
    s.cards.add(c);
    changed();
    return c;
  }

  void editCard(Flashcard c, String front, String back) {
    c.front = front;
    c.back = back;
    changed();
  }

  void deleteCard(Subject s, Flashcard c) {
    s.cards.remove(c);
    changed();
  }

  void rate(Flashcard c, bool known) {
    if (known) {
      c.box = c.box + 1 > 5 ? 5 : c.box + 1;
      c.due = DateTime.now().add(Duration(days: _intervals[c.box]));
    } else {
      c.box = 0;
      c.due = DateTime.now();
    }
    markActive();
    changed();
  }

  // ---------- Tâches ----------

  TaskItem addTask(String title, {DateTime? due, String? subjectId}) {
    final t = TaskItem(title: title, due: due, subjectId: subjectId);
    tasks.add(t);
    changed();
    return t;
  }

  void updateTask(TaskItem t, String title, DateTime? due, String? subjectId) {
    t.title = title;
    t.due = due;
    t.subjectId = subjectId;
    changed();
  }

  void toggleTask(TaskItem t) {
    t.done = !t.done;
    if (t.done) markActive();
    changed();
  }

  void deleteTask(TaskItem t) {
    tasks.remove(t);
    changed();
  }

  // ---------- Focus ----------

  void addFocus(int minutes, String? subjectId) {
    final k = dayKey(DateTime.now());
    focusByDay[k] = (focusByDay[k] ?? 0) + minutes;
    if (subjectId != null) {
      focusBySubject[subjectId] = (focusBySubject[subjectId] ?? 0) + minutes;
    }
    markActive();
    changed();
  }

  // ---------- Recherche ----------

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

  @override
  void dispose() {
    _timer?.cancel();
    focus.dispose();
    super.dispose();
  }
}

/// Minuteur Pomodoro (vit en dehors des onglets pour continuer en arrière-plan).
class FocusController extends ChangeNotifier {
  FocusController(this.store);

  final AppStore store;

  bool breakMode = false;
  int focusMinutes = 25;
  int breakMinutes = 5;
  bool running = false;
  bool justFinished = false;
  int lastMinutes = 0;
  String? subjectId;

  DateTime? _endAt;
  Duration _paused = const Duration(minutes: 25);
  Timer? _timer;

  int get targetMinutes => breakMode ? breakMinutes : focusMinutes;
  Duration get total => Duration(minutes: targetMinutes);

  Duration get remaining {
    if (running && _endAt != null) {
      final r = _endAt!.difference(DateTime.now());
      return r.isNegative ? Duration.zero : r;
    }
    return _paused;
  }

  double get progress {
    final t = total.inSeconds;
    if (t == 0) return 0;
    return 1 - remaining.inSeconds / t;
  }

  void start() {
    if (running) return;
    justFinished = false;
    _endAt = DateTime.now().add(_paused);
    running = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _paused = remaining;
    running = false;
    _timer?.cancel();
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    running = false;
    _paused = total;
    notifyListeners();
  }

  void setMinutes(int m) {
    if (running) return;
    if (breakMode) {
      breakMinutes = m;
    } else {
      focusMinutes = m;
    }
    _paused = total;
    notifyListeners();
  }

  void setBreak(bool b) {
    if (running) return;
    breakMode = b;
    _paused = total;
    notifyListeners();
  }

  void setSubject(String? id) {
    subjectId = id;
    notifyListeners();
  }

  void ack() {
    justFinished = false;
    notifyListeners();
  }

  void _tick() {
    if (remaining == Duration.zero) {
      _finish();
    } else {
      notifyListeners();
    }
  }

  void _finish() {
    _timer?.cancel();
    running = false;
    if (!breakMode) {
      lastMinutes = focusMinutes;
      store.addFocus(focusMinutes, subjectId);
      justFinished = true;
    }
    HapticFeedback.heavyImpact();
    breakMode = !breakMode;
    _paused = total;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
