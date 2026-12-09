import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';
import 'store.dart';
import 'ui.dart';
import 'widgets.dart';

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
    if (!mounted) return;
    setState(() {});
    _touch();
  }

  void _split(Block b, String after) {
    final i = page.blocks.indexOf(b);
    if (i < 0) return;
    final listLike = b.type == BlockType.bullet ||
        b.type == BlockType.todo ||
        b.type == BlockType.quote ||
        b.type == BlockType.callout;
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

  Widget _cover(BuildContext context) {
    final s = widget.store.subjectOfPage(page.id);
    final colors = gradientFor(s?.color ?? 0xFF6C5CE7);
    return Container(
      height: 96,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text(s?.emoji ?? '📝', style: const TextStyle(fontSize: 38)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              s?.name ?? 'Note',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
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
    return FadeSlide(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 160),
            children: [
              _cover(context),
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
                  if (page.blocks.isNotEmpty) {
                    _node(page.blocks.first.id).requestFocus();
                  }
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
  _Cmd('Encadré', BlockType.callout),
  _Cmd('Tableau', BlockType.table),
  _Cmd('Image', BlockType.image),
  _Cmd('Séparateur', BlockType.divider),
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
    if (t == BlockType.table) b.ensureTable();
    widget.onStructure();
  }

  void _applyCommand(_Cmd cmd) {
    b.text = '';
    _c.clear();
    _setType(cmd.type);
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
      case BlockType.callout:
        return const Padding(
          padding: EdgeInsets.only(top: 6, right: 8, left: 10),
          child: Text('💡', style: TextStyle(fontSize: 18)),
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
      case BlockType.callout:
        return 'Encadré';
      default:
        return "Écris ici, ou tape '/' pour les commandes";
    }
  }

  Widget _menuButton(ColorScheme cs) {
    return PopupMenuButton<String>(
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
    );
  }

  Widget _frame(ColorScheme cs, Widget content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: content),
          _menuButton(cs),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (b.type) {
      case BlockType.divider:
        return _frame(cs, const Divider(height: 28, thickness: 1.5));
      case BlockType.table:
        b.ensureTable();
        return _frame(cs, TableBlock(block: b, onEdit: widget.onEdit));
      case BlockType.image:
        return _frame(cs, ImageBlock(block: b, onStructure: widget.onStructure));
      default:
        return _textBlock(cs);
    }
  }

  Widget _textBlock(ColorScheme cs) {
    final q = b.text.startsWith('/') ? b.text.substring(1).toLowerCase() : null;
    final matches = q == null
        ? <_Cmd>[]
        : _commands.where((c) => c.label.toLowerCase().contains(q)).toList();

    final row = Row(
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
        _menuButton(cs),
      ],
    );

    final isCallout = b.type == BlockType.callout;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isCallout)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withAlpha(120),
                borderRadius: BorderRadius.circular(14),
              ),
              child: row,
            )
          else
            row,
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

// ---------- Tableau ----------

class TableBlock extends StatefulWidget {
  const TableBlock({super.key, required this.block, required this.onEdit});

  final Block block;
  final VoidCallback onEdit;

  @override
  State<TableBlock> createState() => _TableBlockState();
}

class _TableBlockState extends State<TableBlock> {
  Block get b => widget.block;
  int get cols => b.cells.isEmpty ? 0 : b.cells.first.length;

  void _addRow() {
    setState(() => b.cells.add(List<String>.filled(cols, '', growable: true)));
    widget.onEdit();
  }

  void _addCol() {
    setState(() {
      for (final r in b.cells) {
        r.add('');
      }
    });
    widget.onEdit();
  }

  void _removeRow() {
    if (b.cells.length <= 1) return;
    setState(() => b.cells.removeLast());
    widget.onEdit();
  }

  void _removeCol() {
    if (cols <= 1) return;
    setState(() {
      for (final r in b.cells) {
        r.removeLast();
      }
    });
    widget.onEdit();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const FixedColumnWidth(140),
            border: TableBorder.all(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            children: [
              for (var r = 0; r < b.cells.length; r++)
                TableRow(
                  decoration: r == 0
                      ? BoxDecoration(color: cs.primaryContainer.withAlpha(120))
                      : null,
                  children: [
                    for (var c = 0; c < b.cells[r].length; c++)
                      TextFormField(
                        key: ValueKey('${b.id}-$r-$c'),
                        initialValue: b.cells[r][c],
                        maxLines: null,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: r == 0 ? FontWeight.w700 : FontWeight.w400,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(10),
                        ),
                        onChanged: (v) {
                          b.cells[r][c] = v;
                          widget.onEdit();
                        },
                      ),
                  ],
                ),
            ],
          ),
        ),
        Wrap(
          spacing: 4,
          children: [
            TextButton.icon(
              onPressed: _addRow,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Ligne'),
            ),
            TextButton.icon(
              onPressed: _addCol,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Colonne'),
            ),
            TextButton.icon(
              onPressed: _removeRow,
              icon: const Icon(Icons.remove, size: 16),
              label: const Text('Ligne'),
            ),
            TextButton.icon(
              onPressed: _removeCol,
              icon: const Icon(Icons.remove, size: 16),
              label: const Text('Colonne'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------- Image ----------

class ImageBlock extends StatefulWidget {
  const ImageBlock({super.key, required this.block, required this.onStructure});

  final Block block;
  final VoidCallback onStructure;

  @override
  State<ImageBlock> createState() => _ImageBlockState();
}

class _ImageBlockState extends State<ImageBlock> {
  Block get b => widget.block;

  Future<void> _pick() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final imgDir = Directory('${dir.path}/images');
      if (!await imgDir.exists()) await imgDir.create(recursive: true);
      final dest = '${imgDir.path}/${newId()}.jpg';
      await File(x.path).copy(dest);
      if (!mounted) return;
      b.path = dest;
      widget.onStructure();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ajouter l'image")),
      );
    }
  }

  void _open() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(
          child: Image.file(File(b.path)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (b.path.isEmpty) {
      return InkWell(
        onTap: _pick,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_photo_alternate_outlined, size: 30),
              SizedBox(height: 6),
              Text('Choisir une image'),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        GestureDetector(
          onTap: _open,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(b.path),
              width: double.infinity,
              height: 240,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 110,
                color: cs.surfaceContainerHighest,
                alignment: Alignment.center,
                child: const Text('Image introuvable'),
              ),
            ),
          ),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: IconButton.filledTonal(
            onPressed: _pick,
            icon: const Icon(Icons.swap_horiz, size: 18),
            tooltip: "Changer l'image",
          ),
        ),
      ],
    );
  }
}
