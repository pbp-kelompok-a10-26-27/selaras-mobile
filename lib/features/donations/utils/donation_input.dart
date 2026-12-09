import 'dart:typed_data';

import '../../../core/utils/rupiah.dart' show groupThousands;

const proofExtensions = [
  'bmp',
  'gif',
  'jpg',
  'jpeg',
  'png',
  'tif',
  'tiff',
  'webp',
  'pdf',
];
const maxProofBytes = 5 * 1024 * 1024;

String normalizeAmount(String input) => input.trim().replaceAll(',', '.');

String? validateAmount(String input) {
  final amount = normalizeAmount(input);
  if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(amount)) {
    return 'Masukkan hingga 10 digit dan 2 angka desimal, tanpa pemisah ribuan.';
  }
  return double.parse(amount) > 0 ? null : 'Nominal harus lebih dari nol.';
}

String? validateProof(String name, int size, [Uint8List? bytes]) {
  if (size <= 0) return 'File bukti kosong.';
  if (size > maxProofBytes) return 'Ukuran bukti maksimal 5 MiB.';
  final dot = name.lastIndexOf('.');
  final extension = dot > 0 ? name.substring(dot + 1).toLowerCase() : '';
  if (!proofExtensions.contains(extension)) {
    return 'Pilih gambar atau PDF yang didukung.';
  }
  if (bytes == null) return null;

  bool startsWith(List<int> signature, [int offset = 0]) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  final matches = switch (extension) {
    'bmp' => startsWith('BM'.codeUnits),
    'gif' => startsWith('GIF87a'.codeUnits) || startsWith('GIF89a'.codeUnits),
    'jpg' || 'jpeg' => startsWith([255, 216, 255]),
    'png' => startsWith([137, 80, 78, 71, 13, 10, 26, 10]),
    'pdf' => startsWith('%PDF-'.codeUnits),
    'tif' ||
    'tiff' => startsWith([73, 73, 42, 0]) || startsWith([77, 77, 0, 42]),
    'webp' => startsWith('RIFF'.codeUnits) && startsWith('WEBP'.codeUnits, 8),
    _ => false,
  };
  return matches ? null : 'Isi file tidak sesuai dengan jenis filenya.';
}

/// Donation amounts travel in sen (cents); the rest follows [groupThousands].
String rupiah(int sen) {
  final fraction = sen.abs() % 100;
  final suffix = fraction == 0 ? '' : ',${fraction.toString().padLeft(2, '0')}';
  final whole = groupThousands(sen.abs() ~/ 100);
  return '${sen < 0 ? '-' : ''}Rp $whole$suffix';
}
