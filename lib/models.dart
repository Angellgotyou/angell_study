import 'dart:math';

final _rng = Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}${_rng.nextInt(99999)}';

enum BlockType { text, h1, h2, bullet, todo, quote }

class Block {
  Block({
    String? id,
    this.type = BlockType.text,
    this.text = '',
    this.checked = false,
  }) : id = id ?? newId();

  final String id;
  BlockType type;
  String text;
  bool checked;

  Map<String, dynamic> toJson() =>
      {'id': id, 'type': type.name, 'text': text, 'checked': checked};

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String?,
        type: BlockType.values.firstWhere(
          (t) => t.name == j['type'],
          orElse: () => BlockType.text,
        ),
        text: (j['text'] as String?) ?? '',
        checked: (j['checked'] as bool?) ?? false,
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

class Subject {
  Subject({
    String? id,
    required this.name,
    required this.color,
    List<Chapter>? chapters,
  })  : id = id ?? newId(),
        chapters = chapters ?? [];

  final String id;
  String name;
  int color;
  List<Chapter> chapters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  factory Subject.fromJson(Map<String, dynamic> j) => Subject(
        id: j['id'] as String?,
        name: (j['name'] as String?) ?? 'Matiere',
        color: (j['color'] as int?) ?? 0xFF6C5CE7,
        chapters: ((j['chapters'] as List?) ?? [])
            .map((e) => Chapter.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
