// Copyright (c) 2027 Arnab Banerjee (Indra). All rights reserved.
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as im;
import 'logic.dart';

const appName = 'Indra Image & PDF Studio';
const tools = ['Resize by pixels', 'Crop', 'Reduce file size', 'Convert image', 'Image to PDF', 'PDF to image', 'Merge PDF'];
const images = ['jpg', 'jpeg', 'png', 'bmp', 'gif', 'tif', 'tiff', 'webp'];

void main() => runApp(MaterialApp(
    title: appName,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    darkTheme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
    home: const Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String tool = tools.first, type = 'jpg', status = '';
  List<PlatformFile> files = [];
  bool busy = false;
  RangeValues across = const RangeValues(0, 1), down = const RangeValues(0, 1);
  final w = TextEditingController(text: '800'), h = TextEditingController(text: '600'), kb = TextEditingController(text: '100');

  bool get multi => tool == 'Image to PDF' || tool == 'Merge PDF';
  List<String> get allowed => switch (tool) {
        'PDF to image' || 'Merge PDF' => ['pdf'],
        'Reduce file size' => [...images, 'pdf'],
        _ => images,
      };

  void select(String t) => setState(() {
        tool = t;
        files = [];
        status = '';
        across = down = const RangeValues(0, 1);
      });

  Future<void> open() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: allowed, allowMultiple: multi, withData: true);
    if (r == null) return;
    final bad = r.files.any((f) => f.bytes == null || f.size == 0 || f.size > 50 * 1024 * 1024 || !allowed.contains(f.extension?.toLowerCase()));
    setState(() {
      files = bad ? [] : r.files;
      status = bad ? 'Choose supported, non-empty files under 50 MB.' : '';
    });
  }

  int number(TextEditingController c, int min, int max) {
    final n = int.tryParse(c.text.trim());
    if (n == null || n < min || n > max) throw 'Enter a whole number from $min to $max.';
    return n;
  }

  Future<bool> save(List<int> data, String name) async {
    final bytes = Uint8List.fromList(data);
    final path = await FilePicker.platform.saveFile(fileName: name, bytes: bytes);
    if (path == null) return false;
    if (!Platform.isAndroid) await File(path).writeAsBytes(bytes);
    return true;
  }

  Future<void> start() async {
    if (files.isEmpty || (tool == 'Merge PDF' && files.length < 2)) {
      setState(() => status = tool == 'Merge PDF' ? 'Choose at least 2 PDF files.' : 'Open a file first.');
      return;
    }
    setState(() {
      busy = true;
      status = 'Working...';
    });
    await Future.delayed(const Duration(milliseconds: 100));
    var message = 'Saved.';
    try {
      final data = files.first.bytes!;
      var ok = true;
      switch (tool) {
        case 'Resize by pixels':
          final out = im.copyResize(decode(data), width: number(w, 1, 8000), height: number(h, 1, 8000));
          ok = await save(encode(out, type), 'resized.$type');
        case 'Crop':
          ok = await save(encode(crop(decode(data), across.start, down.start, across.end, down.end), type), 'cropped.$type');
        case 'Reduce file size':
          final limit = number(kb, 10, 20000);
          final isPdf = files.first.extension!.toLowerCase() == 'pdf';
          final out = isPdf ? await shrinkPdf(data, limit) : shrinkImage(decode(data), limit);
          ok = await save(out, isPdf ? 'smaller.pdf' : 'smaller.jpg');
        case 'Convert image':
          ok = await save(encode(decode(data), type), 'converted.$type');
        case 'Image to PDF':
          ok = await save(await imagesToPdf([for (final f in files) f.bytes!]), 'images.pdf');
        case 'PDF to image':
          final pages = await pdfPages(data, 150);
          for (var i = 0; ok && i < pages.length; i++) {
            ok = await save(pages[i], 'page_${i + 1}.png');
          }
        case 'Merge PDF':
          final all = <Uint8List>[];
          for (final f in files) {
            all.addAll(await pdfPages(f.bytes!, 150));
          }
          ok = await save(await imagesToPdf(all, dpi: 150), 'merged.pdf');
      }
      if (!ok) message = 'Save cancelled.';
    } catch (e) {
      message = '$e';
    }
    if (mounted) {
      setState(() {
        busy = false;
        status = message;
      });
    }
  }

  Widget field(TextEditingController c, String label) =>
      TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label));

  Widget cropView() => Column(children: [
        Stack(children: [
          Image.memory(files.first.bytes!),
          Positioned.fill(child: LayoutBuilder(builder: (_, box) => Stack(children: [
                    Positioned(
                        left: across.start * box.maxWidth,
                        top: down.start * box.maxHeight,
                        width: (across.end - across.start) * box.maxWidth,
                        height: (down.end - down.start) * box.maxHeight,
                        child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: Colors.red, width: 3))))
                  ]))),
        ]),
        const Text('Left and right'),
        RangeSlider(values: across, onChanged: (v) => setState(() => across = v)),
        const Text('Top and bottom'),
        RangeSlider(values: down, onChanged: (v) => setState(() => down = v)),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child: Column(children: [
          Row(children: [
            Expanded(
                child: MenuBar(children: [
              SubmenuButton(menuChildren: [
                MenuItemButton(onPressed: busy ? null : open, child: const Text('Open...')),
                for (final t in tools) MenuItemButton(onPressed: busy ? null : () => select(t), child: Text(t)),
              ], child: const Text('File')),
              MenuItemButton(
                  onPressed: () => showAboutDialog(context: context, applicationName: appName, applicationVersion: '1.0.0', applicationLegalese: '© 2027 Arnab Banerjee (Indra)'),
                  child: const Text('About')),
            ])),
          ]),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(20), children: [
            Text(appName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
            const Text('Owner: Arnab Banerjee (Indra)', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Text(tool, style: Theme.of(context).textTheme.titleLarge),
            OutlinedButton(onPressed: busy ? null : open, child: Text(multi ? 'Open files' : 'Open file')),
            for (final f in files) Text(f.name),
            if (tool == 'Resize by pixels') ...[field(w, 'Width (px)'), field(h, 'Height (px)')],
            if (tool == 'Reduce file size') field(kb, 'Maximum size (KB)'),
            if (['Resize by pixels', 'Crop', 'Convert image'].contains(tool))
              DropdownButton<String>(
                  value: type,
                  items: [for (final t in ['jpg', 'png', 'bmp', 'gif', 'tiff']) DropdownMenuItem(value: t, child: Text('Save as ${t.toUpperCase()}'))],
                  onChanged: (v) => setState(() => type = v!)),
            if (tool == 'Crop' && files.isNotEmpty) cropView(),
            const SizedBox(height: 12),
            FilledButton(onPressed: busy ? null : start, child: const Text('Start and save')),
            if (busy) const LinearProgressIndicator(),
            Text(status, textAlign: TextAlign.center),
          ])),
          const Text('© 2027 Arnab Banerjee (Indra)'),
        ])),
      );
}
