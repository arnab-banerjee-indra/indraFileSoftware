// Copyright (c) 2027 Arnab Banerjee (Indra). All rights reserved.
import 'dart:typed_data';
import 'package:image/image.dart' as im;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

im.Image decode(Uint8List b) {
  final i = im.decodeImage(b);
  if (i == null) throw 'This image is damaged or not supported.';
  return im.bakeOrientation(i);
}

Uint8List encode(im.Image i, String type) => switch (type) {
      'png' => im.encodePng(i),
      'bmp' => im.encodeBmp(i),
      'gif' => im.encodeGif(i),
      'tiff' => im.encodeTiff(i),
      _ => im.encodeJpg(i, quality: 92),
    };

/// Crop edges are fractions from 0 to 1.
im.Image crop(im.Image i, double l, double t, double r, double b) {
  final x = (l * i.width).floor().clamp(0, i.width - 1);
  final y = (t * i.height).floor().clamp(0, i.height - 1);
  return im.copyCrop(i,
      x: x,
      y: y,
      width: ((r - l) * i.width).round().clamp(1, i.width - x),
      height: ((b - t) * i.height).round().clamp(1, i.height - y));
}

Uint8List shrinkImage(im.Image i, int kb) {
  var cur = i;
  while (true) {
    for (var q = 90; q >= 30; q -= 15) {
      final out = im.encodeJpg(cur, quality: q);
      if (out.length <= kb * 1024) return out;
    }
    if (cur.width <= 50 || cur.height <= 50) throw 'Cannot reach $kb KB.';
    cur = im.copyResize(cur, width: (cur.width * 0.8).round());
  }
}

Future<List<Uint8List>> pdfPages(Uint8List b, double dpi) async {
  final out = <Uint8List>[];
  await for (final p in Printing.raster(b, dpi: dpi)) {
    out.add(await p.toPng());
  }
  if (out.isEmpty) throw 'No pages could be read from this PDF.';
  return out;
}

Future<Uint8List> imagesToPdf(List<Uint8List> images, {double dpi = 72}) {
  final doc = pw.Document();
  for (final b in images) {
    final i = decode(b);
    doc.addPage(pw.Page(
        pageFormat: PdfPageFormat(i.width * 72 / dpi, i.height * 72 / dpi),
        build: (_) => pw.Image(pw.MemoryImage(encode(i, 'jpg')))));
  }
  return doc.save();
}

Future<Uint8List> shrinkPdf(Uint8List b, int kb) async {
  for (final dpi in [120.0, 96.0, 72.0, 50.0]) {
    final pages = await pdfPages(b, dpi);
    final small = [for (final p in pages) encode(decode(p), 'jpg')];
    final out = await imagesToPdf(small, dpi: dpi);
    if (out.length <= kb * 1024) return out;
  }
  throw 'Cannot reach $kb KB without making pages unreadable.';
}
