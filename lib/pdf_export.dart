import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'models.dart';

/// Police PDF standard : on remplace/retire les caractères hors Latin-1.
String _clean(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r < 256) {
      b.writeCharCode(r);
    } else if (r == 0x2019 || r == 0x2018) {
      b.write("'");
    } else if (r == 0x2026) {
      b.write('...');
    } else if (r == 0x2013 || r == 0x2014 || r == 0x2022) {
      b.write('-');
    } else if (r == 0x153) {
      b.write('oe');
    }
  }
  return b.toString();
}

List<pw.Widget> _pageWidgets(PageDoc p) {
  final out = <pw.Widget>[];
  out.add(pw.Text(
    _clean(p.title.isEmpty ? 'Sans titre' : p.title),
    style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold),
  ));
  if (p.tags.isNotEmpty) {
    out.add(pw.Padding(
      padding: const pw.EdgeInsets.only(top: 4),
      child: pw.Text(
        _clean(p.tags.map((t) => '#$t').join('  ')),
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
      ),
    ));
  }
  out.add(pw.SizedBox(height: 14));

  for (final b in p.blocks) {
    final text = _clean(b.text);
    switch (b.type) {
      case BlockType.h1:
        out.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(text,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        ));
        break;
      case BlockType.h2:
        out.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Text(text,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        ));
        break;
      case BlockType.bullet:
        out.add(pw.Text('-  $text', style: const pw.TextStyle(fontSize: 12)));
        break;
      case BlockType.todo:
        out.add(pw.Text('${b.checked ? '[x]' : '[ ]'}  $text',
            style: const pw.TextStyle(fontSize: 12)));
        break;
      case BlockType.quote:
        out.add(pw.Container(
          padding: const pw.EdgeInsets.only(left: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: PdfColors.deepPurple, width: 2),
            ),
          ),
          child: pw.Text(text, style: const pw.TextStyle(fontSize: 12)),
        ));
        break;
      case BlockType.callout:
        out.add(pw.Container(
          padding: const pw.EdgeInsets.all(8),
          color: PdfColors.grey200,
          child: pw.Text(text, style: const pw.TextStyle(fontSize: 12)),
        ));
        break;
      case BlockType.divider:
        out.add(pw.Divider());
        break;
      case BlockType.table:
        if (b.cells.isNotEmpty) {
          out.add(pw.TableHelper.fromTextArray(
            data: b.cells.map((r) => r.map(_clean).toList()).toList(),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ));
        }
        break;
      case BlockType.image:
        try {
          final f = File(b.path);
          if (b.path.isNotEmpty && f.existsSync()) {
            out.add(pw.Image(
              pw.MemoryImage(f.readAsBytesSync()),
              height: 220,
              fit: pw.BoxFit.contain,
            ));
          }
        } catch (_) {}
        break;
      case BlockType.text:
        out.add(pw.Text(text, style: const pw.TextStyle(fontSize: 12, lineSpacing: 2)));
        break;
    }
    out.add(pw.SizedBox(height: 5));
  }
  return out;
}

/// Ouvre la boite d'impression / "Enregistrer au format PDF".
Future<void> exportPagesPdf(String name, List<PageDoc> pages) async {
  final doc = pw.Document();
  final widgets = <pw.Widget>[];
  for (var i = 0; i < pages.length; i++) {
    if (i > 0) widgets.add(pw.NewPage());
    widgets.addAll(_pageWidgets(pages[i]));
  }
  if (widgets.isEmpty) widgets.add(pw.Text('(vide)'));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (_) => widgets,
  ));
  final bytes = await doc.save();
  await Printing.layoutPdf(
    onLayout: (_) async => bytes,
    name: _clean(name.isEmpty ? 'Angell Study' : name),
  );
}
