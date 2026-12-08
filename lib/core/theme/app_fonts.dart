import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Brand typefaces, matching the web design system.
class AppFonts {
  /// Body face, bundled with the app.
  static const String sans = 'PlusJakartaSans';

  /// Heading face. Falls back to [sans] until [loadDisplayFont] succeeds.
  static const String display = 'Transcity';

  /// The same file the website loads. It is a demo release whose license is
  /// unconfirmed, so it is fetched at runtime instead of being redistributed.
  static const String _displayUrl =
      'https://fonts.cdnfonts.com/s/40294/Transcity%20Demo.woff';

  static const TextStyle heading = TextStyle(
    fontFamily: display,
    fontFamilyFallback: [sans],
    fontWeight: FontWeight.w400, // Transcity has a single weight
    height: 1.2,
  );

  /// Best effort: offline, headings simply stay in [sans].
  static Future<void> loadDisplayFont() async {
    try {
      final response = await http
          .get(Uri.parse(_displayUrl))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return;
      final font = woffToSfnt(response.bodyBytes);
      final loader = FontLoader(display)
        ..addFont(Future.value(ByteData.sublistView(font)));
      await loader.load();
    } on Exception {
      // Network or format problem: keep the fallback face
    }
  }
}

/// Unpacks a WOFF 1.0 file into the TrueType/OpenType data inside it, since
/// Flutter's mobile and desktop engines do not reliably read WOFF.
/// Throws [FormatException] for anything that is not a valid WOFF file.
Uint8List woffToSfnt(Uint8List woff) {
  const headerSize = 44;
  const entrySize = 20;
  const maxFontSize = 5 * 1024 * 1024;

  final data = ByteData.sublistView(woff);
  if (woff.length < headerSize || data.getUint32(0) != 0x774F4646) {
    throw const FormatException('Not a WOFF font');
  }
  final tableCount = data.getUint16(12);
  if (tableCount == 0 || woff.length < headerSize + tableCount * entrySize) {
    throw const FormatException('Truncated WOFF table directory');
  }

  final tables = <({int tag, int checksum, Uint8List bytes})>[];
  var total = 12 + tableCount * 16;
  for (var i = 0; i < tableCount; i++) {
    final entry = headerSize + i * entrySize;
    final offset = data.getUint32(entry + 4);
    final packed = data.getUint32(entry + 8);
    final length = data.getUint32(entry + 12);
    if (offset + packed > woff.length || length > maxFontSize) {
      throw const FormatException('Invalid WOFF table');
    }
    var bytes = Uint8List.sublistView(woff, offset, offset + packed);
    if (packed < length) {
      bytes = Uint8List.fromList(const ZLibDecoder().decodeBytes(bytes));
    }
    if (bytes.length != length) {
      throw const FormatException('WOFF table has the wrong size');
    }
    tables.add((
      tag: data.getUint32(entry),
      checksum: data.getUint32(entry + 16),
      bytes: bytes,
    ));
    total += (length + 3) & ~3; // tables start on 4-byte boundaries
    if (total > maxFontSize) {
      throw const FormatException('Font is unreasonably large');
    }
  }

  final out = Uint8List(total);
  final view = ByteData.sublistView(out);
  var power = 1;
  var exponent = 0;
  while (power * 2 <= tableCount) {
    power *= 2;
    exponent++;
  }
  view
    ..setUint32(0, data.getUint32(4)) // flavor
    ..setUint16(4, tableCount)
    ..setUint16(6, power * 16)
    ..setUint16(8, exponent)
    ..setUint16(10, tableCount * 16 - power * 16);

  var cursor = 12 + tableCount * 16;
  for (var i = 0; i < tables.length; i++) {
    final table = tables[i];
    final record = 12 + i * 16;
    view
      ..setUint32(record, table.tag)
      ..setUint32(record + 4, table.checksum)
      ..setUint32(record + 8, cursor)
      ..setUint32(record + 12, table.bytes.length);
    out.setRange(cursor, cursor + table.bytes.length, table.bytes);
    cursor += (table.bytes.length + 3) & ~3;
  }
  return out;
}
