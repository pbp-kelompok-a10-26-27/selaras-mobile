import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/theme/app_fonts.dart';

/// A one-table WOFF file around [table].
Uint8List _woff(List<int> table, {required bool compress}) {
  final packed = compress ? const ZLibEncoder().encodeBytes(table) : table;
  final out = Uint8List(64 + packed.length);
  ByteData.sublistView(out)
    ..setUint32(0, 0x774F4646) // wOFF
    ..setUint32(4, 0x00010000) // flavor
    ..setUint16(12, 1) // one table
    ..setUint32(44, 0x74657374) // tag
    ..setUint32(48, 64) // offset
    ..setUint32(52, packed.length)
    ..setUint32(56, table.length)
    ..setUint32(60, 99); // checksum
  out.setRange(64, 64 + packed.length, packed);
  return out;
}

void main() {
  for (final compress in [true, false]) {
    test('unpacks a ${compress ? 'compressed' : 'stored'} WOFF table', () {
      final table = List.filled(201, 7);
      final font = woffToSfnt(_woff(table, compress: compress));
      final view = ByteData.sublistView(font);

      expect(view.getUint32(0), 0x00010000);
      expect(view.getUint16(4), 1);
      expect(view.getUint32(12), 0x74657374);
      expect(view.getUint32(16), 99);
      expect(view.getUint32(20), 28); // table offset
      expect(view.getUint32(24), 201);
      expect(font.sublist(28, 229), table);
      expect(font.length % 4, 0);
    });
  }

  test('rejects files that are not WOFF or are cut short', () {
    final valid = _woff(List.filled(50, 1), compress: false);
    for (final bad in [
      Uint8List(10),
      Uint8List(100),
      Uint8List.sublistView(valid, 0, 70),
    ]) {
      expect(() => woffToSfnt(bad), throwsFormatException);
    }
  });
}
