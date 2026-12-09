import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'store.dart';
import 'ui.dart';

class PageEditor extends StatefulWidget {
  const PageEditor({super.key, required this.store, required this.page});

  final AppStore store;
  final PageDoc page;

  @override
  State<PageEditor> createState() => _PageEditorState();
}

class _PageEditorState extends State<PageEditor> {
  late final TextEditingController _title;
  final Map<String, FocusNode> _nodes = {};

  PageDoc get page => widget.page;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: page.title);
  }

  @override
  void dispose() {
    _title.dispose();
    for (final n in _nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  FocusNode _node(String id) => _nodes.putIfAbsent(id, () => FocusNode());

  void _focusLater(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node(id).requestFocus();
    });
  }

  void _touch() {
    page.updatedAt = DateTime.now();
    widget.store.changed(notify: false);
  }

  void _structure() {
    setState(() {});
    _touch();
  }

  void _split(Block b, String after) {
    final i = page.blocks.indexOf(b);
    if (i < 0) return;
    final listLike = b.type == BlockType.bullet ||
        b.type == BlockType.todo ||
        b.type == BlockType.quote;
    if (b.text.isEmpty && after.isEmpty && listLike) {
      b.type = BlockType.text;
      _structure();
      return;
    }
    final keep = b.type == BlockType.bullet || b.type == BlockType.todo;
    final nb = Block(type: keep ? b.type : BlockType.text, text: after);
    page.blocks.insert(i + 1, nb);
    _structure();
    _focusLater(nb.id);
  }

  void _delete(Block b, {bool focusPrev = false}) {
    final i = page.blocks.indexOf(b);
    if (i < 0) return;
    page.blocks.remove(b);
    if (page.blocks.isEmpty) page.blocks.add(Block());
    _structure();
    if (focusPrev && i > 0) _focusLater(page.blocks[i - 1].id);
  }

  Widget _tags(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final t in page.tags)
          InputChip(
            label: Text('#$t'),
            visualDensity: VisualDensity.compact,
            onDeleted: () {
              setState(() => page.tags.remove(t));
              widget.store.changed(notify: false);
            },
          ),
        ActionChip(
          avatar: const Icon(Icons.add, size: 16),
          label: const Text('Tag'),
          visualDensity: VisualDensity.compact,
          onPressed: () async {
            final raw = await askText(context, 'Nouveau tag');
            if (raw == null || !mounted) return;
            final t = raw.replaceAll('#', '').trim();
            if (t.isEmpty || page.tags.contains(t)) return;
            setState(() => page.tags.add(t));
            widget.store.changed(notify: false);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 160),
          children: [
            TextField(
              controller: _title,
              maxLines: null,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Sans titre',
              ),
              onChanged: (v) {
                page.title = v;
                page.updatedAt = DateTime.now();
                widget.store.changed();
              },
              onSubmitted: (_) {
                if (page.blocks.isNotEmpty) _node(page.blocks.first.id).requestFocus();
              },
            ),
            const SizedBox(height: 4),
            _tags(context),
            const SizedBox(height: 12),
            for (final b in page.blocks)
              BlockTile(
                key: ValueKey(b.id),
                block: b,
                focusNode: _node(b.id),
                onEdit: _touch,
                onStructure: _structure,
                onSplit: (after) => _split(b, after),
                onBackspaceEmpty: () => _delete(b, focusPrev: true),
                onDelete: () => _delete(b),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un bloc'),
                onPressed: () {
                  final nb = Block();
                  page.blocks.add(nb);
                  _structure();
                  _focusLater(nb.id);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cmd {
  const _Cmd(this.label, this.type);
  final String label;
  final BlockType type;
}

const _commands = <_Cmd>[
  _Cmd('Texte', BlockType.text),
  _Cmd('Titre 1', BlockType.h1),
  _Cmd('Titre 2', BlockType.h2),
  _Cmd('Liste', BlockType.bullet),
  _Cmd('Tâche', BlockType.todo),
  _Cmd('Citation', BlockType.quote),
];

class BlockTile extends StatefulWidget {
  const BlockTile({
    super.key,
    required this.block,
    required this.focusNode,
    required this.onEdit,
    required this.onStructure,
    required this.onSplit,
    required this.onBackspaceEmpty,
    required this.onDelete,
  });

  final Block block;
  final FocusNode focusNode;
  final VoidCallback onEdit;
  final VoidCallback onStructure;
  final void Function(String after) onSplit;
  final VoidCallback onBackspaceEmpty;
  final VoidCallback onDelete;

  @override
  State<BlockTile> createState() => _BlockTileState();
}

class _BlockTileState extends State<BlockTile> {
  late final TextEditingController _c;

  Block get b => widget.block;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: b.text);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _changed(String v) {
    final nl = v.indexOf('\n');
    if (nl >= 0) {
      final before = v.substring(0, nl);
      final after = v.substring(nl + 1).replaceAll('\n', ' ');
      _c.value = TextEditingValue(
        text: before,
        selection: TextSelection.collapsed(offset: before.length),
      );
      b.text = before;
      widget.onSplit(after);
      return;
    }
    b.text = v;
    widget.onEdit();
    setState(() {});
  }

  void _setType(BlockType t) {
    b.type = t;
    widget.onStructure();
  }

  void _applyCommand(_Cmd cmd) {
    b.type = cmd.type;
    b.text = '';
    _c.clear();
    widget.onStructure();
    widget.focusNode.requestFocus();
  }

  TextStyle _style(ColorScheme cs) {
    TextStyle s = const TextStyle(fontSize: 16, height: 1.5);
    switch (b.type) {
      case BlockType.h1:
        s = const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.3);
        break;
      case BlockType.h2:
        s = const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3);
        break;
      case BlockType.quote:
        s = s.copyWith(fontStyle: FontStyle.italic);
        break;
      default:
        break;
    }
    if (b.type == BlockType.todo && b.checked) {
      s = s.copyWith(
        decoration: TextDecoration.lineThrough,
        color: cs.onSurface.withAlpha(120),
      );
    }
    return s;
  }

  Widget _leading(ColorScheme cs) {
    switch (b.type) {
      case BlockType.bullet:
        return const Padding(
          padding: EdgeInsets.only(top: 4, right: 8, left: 6),
          child: Text('•', style: TextStyle(fontSize: 20)),
        );
      case BlockType.todo:
        return Checkbox(
          value: b.checked,
          visualDensity: VisualDensity.compact,
          onChanged: (v) {
            b.checked = v ?? false;
            widget.onStructure();
          },
        );
      case BlockType.quote:
        return Container(
          width: 3,
          height: 26,
          margin: const EdgeInsets.only(top: 6, right: 10, left: 4),
          color: cs.primary,
        );
      default:
        return const SizedBox(width: 6);
    }
  }

  String _hint() {
    switch (b.type) {
      case BlockType.h1:
        return 'Titre 1';
      case BlockType.h2:
        return 'Titre 2';
      case BlockType.bullet:
        return 'Liste';
      case BlockType.todo:
        return 'Tâche';
      case BlockType.quote:
        return 'Citation';
      default:
        return "Écris ici, ou tape '/' pour les commandes";
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = b.text.startsWith('/') ? b.text.substring(1).toLowerCase() : null;
    final matches = q == null
        ? <_Cmd>[]
        : _commands.where((c) => c.label.toLowerCase().contains(q)).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _leading(cs),
              Expanded(
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.backspace &&
                        _c.text.isEmpty) {
                      widget.onBackspaceEmpty();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _c,
                    focusNode: widget.focusNode,
                    style: _style(cs),
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: _hint(),
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    onChanged: _changed,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz, size: 18, color: cs.onSurface.withAlpha(110)),
                tooltip: 'Options du bloc',
                padding: EdgeInsets.zero,
                onSelected: (v) {
                  if (v == 'delete') {
                    widget.onDelete();
                  } else {
                    final cmd = _commands.firstWhere((c) => c.type.name == v);
                    _setType(cmd.type);
                  }
                },
                itemBuilder: (_) => [
                  for (final c in _commands)
                    PopupMenuItem(value: c.type.name, child: Text(c.label)),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'delete', child: Text('Supprimer le bloc')),
                ],
              ),
            ],
          ),
          if (matches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Wrap(
                spacing: 6,
                children: [
                  for (final c in matches)
                    ActionChip(
                      label: Text(c.label),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _applyCommand(c),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
