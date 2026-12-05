import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Fills Examination/Subject, Date, Roll No. and Page No. onto
/// `assets/answerSheet.jpeg`.
///
/// All coordinates are in pixels of the source image (1054 x 1492), not screen
/// pixels, so the output looks the same on every device.
class AnswerSheetFiller {
  static const String _asset = 'assets/answerSheet.jpeg';

  // Each field: left edge of the line, right edge of the line, and the y of
  // the text baseline (just above the printed line).
  static const _subject = _Field(left: 256, right: 690, baseline: 259);
  static const _date = _Field(left: 796, right: 1004, baseline: 259);
  static const _roll = _Field(left: 142, right: 488, baseline: 299);
  static const _page = _Field(left: 636, right: 800, baseline: 299);

  static const double _fontSize = 21;
  static const Color _ink = Color(0xFF0B1F6B);

  /// Returns the filled sheet as PNG bytes.
  static Future<Uint8List> render({
    required String subject,
    required String rollNo,
    DateTime? dateTime,
    String pageNo = '1',
  }) async {
    final data = await rootBundle.load(_asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImage(image, ui.Offset.zero, ui.Paint());

    _draw(canvas, subject, _subject);
    _draw(canvas, _formatDateTime(dateTime ?? DateTime.now()), _date);
    _draw(canvas, rollNo, _roll);
    _draw(canvas, pageNo, _page);

    final out = await recorder.endRecording().toImage(image.width, image.height);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List();
  }

  /// Renders the sheet and writes it to the temp directory.
  static Future<File> renderToFile({
    required String subject,
    required String rollNo,
    DateTime? dateTime,
    String pageNo = '1',
  }) async {
    final bytes = await render(
      subject: subject,
      rollNo: rollNo,
      dateTime: dateTime,
      pageNo: pageNo,
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/answerSheet_filled.png');
    return file.writeAsBytes(bytes, flush: true);
  }

  static void _draw(ui.Canvas canvas, String text, _Field field) {
    if (text.trim().isEmpty) return;
    final maxWidth = field.right - field.left;
    var size = _fontSize;
    late TextPainter painter;
    // Shrink long text so it stays on its line.
    while (true) {
      painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: _ink,
            fontSize: size,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (painter.width <= maxWidth || size <= 10) break;
      size -= 1;
    }
    final baseline =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.paint(canvas, ui.Offset(field.left, field.baseline - baseline));
  }

  static String _formatDateTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final period = t.hour >= 12 ? 'PM' : 'AM';
    return '${two(t.day)}/${two(t.month)}/${t.year} ${two(hour12)}:${two(t.minute)} $period';
  }
}

class _Field {
  final double left;
  final double right;
  final double baseline;

  const _Field({
    required this.left,
    required this.right,
    required this.baseline,
  });
}
