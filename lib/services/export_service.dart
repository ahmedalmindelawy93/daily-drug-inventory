import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// Turns the on-screen report into PNG / PDF files and shares them.
///
/// The report is rasterised by Flutter's own text engine, so Arabic letters
/// are shaped and ordered correctly. The PDF embeds those images page by
/// page (its text is therefore not selectable).
class ExportService {
  /// Pixel density used when rasterising the report.
  static const double pixelRatio = 3.0;

  /// Captures the widget under [boundaryKey] (a [RepaintBoundary]) as PNG.
  Future<Uint8List> capturePng(GlobalKey boundaryKey) async {
    final BuildContext? context = boundaryKey.currentContext;
    if (context == null) {
      throw StateError('Report is not on screen');
    }
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Report boundary not found');
    }
    final ui.Image image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('Could not encode PNG');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Builds an A4 PDF from a PNG, splitting tall reports across pages.
  Future<Uint8List> buildPdf(Uint8List pngBytes) async {
    final ui.Codec codec = await ui.instantiateImageCodec(pngBytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    final ui.Image full = frame.image;
    try {
      final int width = full.width;
      final int height = full.height;
      final double pageWidth = PdfPageFormat.a4.width;
      final double pageHeight = PdfPageFormat.a4.height;
      final int sliceHeight = (width * pageHeight / pageWidth).floor();

      final pw.Document document = pw.Document();
      for (int top = 0; top < height; top += sliceHeight) {
        final int partHeight =
            top + sliceHeight > height ? height - top : sliceHeight;
        final Uint8List slice = await _cropToPng(full, top, width, partHeight);
        final pw.MemoryImage pageImage = pw.MemoryImage(slice);
        final double drawHeight = pageWidth * partHeight / width;
        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (pw.Context context) {
              return pw.Align(
                alignment: pw.Alignment.topCenter,
                child: pw.Image(
                  pageImage,
                  width: pageWidth,
                  height: drawHeight,
                  fit: pw.BoxFit.fill,
                ),
              );
            },
          ),
        );
      }
      return await document.save();
    } finally {
      full.dispose();
      codec.dispose();
    }
  }

  Future<Uint8List> _cropToPng(
    ui.Image source,
    int top,
    int width,
    int height,
  ) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    final ui.Rect target = ui.Rect.fromLTWH(
      0,
      0,
      width.toDouble(),
      height.toDouble(),
    );
    canvas.drawRect(target, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawImageRect(
      source,
      ui.Rect.fromLTWH(0, top.toDouble(), width.toDouble(), height.toDouble()),
      target,
      ui.Paint(),
    );
    final ui.Picture picture = recorder.endRecording();
    final ui.Image part = await picture.toImage(width, height);
    try {
      final ByteData? data = await part.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('Could not encode PDF page');
      }
      return data.buffer.asUint8List();
    } finally {
      part.dispose();
      picture.dispose();
    }
  }

  /// Writes [bytes] to the app cache folder and returns the file.
  Future<File> saveToCache(Uint8List bytes, String fileName) async {
    final Directory cache = await getTemporaryDirectory();
    final Directory folder = Directory(p.join(cache.path, 'exports'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final File file = File(p.join(folder.path, fileName));
    return file.writeAsBytes(bytes, flush: true);
  }

  /// Opens the system share sheet (save to Files, Drive, WhatsApp, ...).
  Future<void> share(
    File file, {
    required String mimeType,
    required String subject,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: mimeType)],
        subject: subject,
        text: subject,
      ),
    );
  }
}
