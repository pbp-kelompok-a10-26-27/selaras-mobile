import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// The part of the photo (in image pixels) inside the square crop viewport.
///
/// The photo is first scaled to cover the [viewport]-sized square, then zoomed
/// by [scale] and moved by [translation].
ui.Rect visibleSquare({
  required ui.Size image,
  required double viewport,
  required double scale,
  required ui.Offset translation,
}) {
  final cover = viewport / math.min(image.width, image.height);
  final side = math.min(
    viewport / (scale * cover),
    math.min(image.width, image.height),
  );
  final left = (-translation.dx / (scale * cover)).clamp(
    0.0,
    image.width - side,
  );
  final top = (-translation.dy / (scale * cover)).clamp(
    0.0,
    image.height - side,
  );
  return ui.Rect.fromLTWH(left, top, side, side);
}

/// Draws [area] of the [source] image onto a [side]-pixel square PNG. At 512px
/// that stays well under the server's 2 MB limit.
Future<Uint8List> cropToPng(
  Uint8List source,
  ui.Rect area, {
  int side = 512,
}) async {
  final codec = await ui.instantiateImageCodec(source);
  final image = (await codec.getNextFrame()).image;
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    area,
    ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  final picture = recorder.endRecording();
  final output = await picture.toImage(side, side);
  final data = await output.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  output.dispose();
  image.dispose();
  codec.dispose();
  return data!.buffer.asUint8List();
}
