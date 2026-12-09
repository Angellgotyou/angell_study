import 'dart:math';

final _rng = Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}${_rng.nextInt(99999)}';

enum BlockType {
  text,
  h1,
  h2,
  bullet,
  todo,
  quote,
  callout,
  divider,
  table,
  image,
}

class Block {
  Block({
    String? id,
    this.type = BlockType.text,
    this.text = '',
    this.checked = false,
    List<List<String>>? cells,
    this.path = '',
  })  : id = id ?? newId(),
        cells = cells ?? [];

  final String id;
  BlockType type;
  String text;
  bool checked;
  List<List<String>> cells;
  String path;

  void ensureTable() {
    if (cells.isEmpty) {
      cells = [
        ['', '', ''],
        ['', '', ''],
        ['', '', ''],
      ];
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'text': text,
        'checked': checked,
        'cells': cells,
        'path': path,
      };

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String?,
        type: BlockType.values.firstWhere(
          (t) => t.name == j['type'],
          orElse: () => BlockType.text,
        ),
        text: (j['text'] as String?) ?? '',
        checked: (j['checked'] as bool?) ?? false,
        cells: ((j['cells'] as List?) ?? [])
            .map((r) => (r as List).map((c) => c.toString()).toList())
            .toList(),
        path: (j['path'] as String?) ?? '',
      );
}

class PageDoc {
  PageDoc({
    String? id,
    this.title = '',
    List<String>? tags,
    List<Block>? blocks,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        tags = tags ?? [],
        blocks = blocks ?? [Block()],
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  String title;
  List<String> tags;
  List<Block> blocks;
  DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'tags': tags,
        'blocks': blocks.map((b) => b.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PageDoc.fromJson(Map<String, dynamic> j) {
    final blocks = ((j['blocks'] as List?) ?? [])
        .map((e) => Block.fromJson(e as Map<String, dynamic>))
        .toList();
    return PageDoc(
      id: j['id'] as String?,
      title: (j['title'] as String?) ?? '',
      tags: ((j['tags'] as List?) ?? []).map((e) => e.toString()).toList(),
      blocks: blocks.isEmpty ? [Block()] : blocks,
      updatedAt: DateTime.tryParse((j['updatedAt'] as String?) ?? ''),
    );
  }
}

class Chapter {
  Chapter({String? id, required this.name, List<PageDoc>? pages})
      : id = id ?? newId(),
        pages = pages ?? [];

  final String id;
  String name;
  List<PageDoc> pages;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'pages': pages.map((p) => p.toJson()).toList()};

  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
        id: j['id'] as String?,
        name: (j['name'] as String?) ?? 'Chapitre',
        pages: ((j['pages'] as List?) ?? [])
            .map((e) => PageDoc.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Flashcard {
  Flashcard({
    String? id,
    required this.front,
    required this.back,
    this.box = 0,
    DateTime? due,
  })  : id = id ?? newId(),
        due = due ?? DateTime.now();

  final String id;
  String front;
  String back;
  int box;
  DateTime due;

  bool get isDue => !due.isAfter(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
        'box': box,
        'due': due.toIso8601String(),
      };

  factory Flashcard.fromJson(Map<String, dynamic> j) => Flashcard(
        id: j['id'] as String?,
        front: (j['front'] as String?) ?? '',
        back: (j['back'] as String?) ?? '',
        box: (j['box'] as int?) ?? 0,
        due: DateTime.tryParse((j['due'] as String?) ?? ''),
      );
}

class Subject {
  Subject({
    String? id,
    required this.name,
    required this.color,
    this.emoji = '📘',
    List<Chapter>? chapters,
    List<Flashcard>? cards,
  })  : id = id ?? newId(),
        chapters = chapters ?? [],
        cards = cards ?? [];

  final String id;
  String name;
  int color;
  String emoji;
  List<Chapter> chapters;
  List<Flashcard> cards;

  int get pageCount => chapters.fold(0, (n, c) => n + c.pages.length);
  int get dueCount => cards.where((c) => c.isDue).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'emoji': emoji,
        'chapters': chapters.map((c) => c.toJson()).toList(),
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  factory Subject.fromJson(Map<String, dynamic> j) => Subject(
        id: j['id'] as String?,
        name: (j['name'] as String?) ?? 'Matière',
        color: (j['color'] as int?) ?? 0xFF6C5CE7,
        emoji: (j['emoji'] as String?) ?? '📘',
        chapters: ((j['chapters'] as List?) ?? [])
            .map((e) => Chapter.fromJson(e as Map<String, dynamic>))
            .toList(),
        cards: ((j['cards'] as List?) ?? [])
            .map((e) => Flashcard.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TaskItem {
  TaskItem({
    String? id,
    required this.title,
    this.done = false,
    this.due,
    this.subjectId,
  }) : id = id ?? newId();

  final String id;
  String title;
  bool done;
  DateTime? due;
  String? subjectId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'done': done,
        'due': due?.toIso8601String(),
        'subjectId': subjectId,
      };

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
        id: j['id'] as String?,
        title: (j['title'] as String?) ?? '',
        done: (j['done'] as bool?) ?? false,
        due: DateTime.tryParse((j['due'] as String?) ?? ''),
        subjectId: j['subjectId'] as String?,
      );
}
