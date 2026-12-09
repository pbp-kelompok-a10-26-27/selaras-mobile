import 'dart:typed_data';

import '../models/ticket.dart';

/// The server's limits, checked before uploading.
const int maxAttachments = 5;
const int maxImageBytes = 5 * 1024 * 1024;
const int maxLinkLength = 500;

/// Whether the first bytes are those of a JPG, PNG, GIF or WebP.
bool _isImage(Uint8List b) {
  bool at(int offset, List<int> signature) {
    if (b.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (b[offset + i] != signature[i]) return false;
    }
    return true;
  }

  return at(0, const [0xFF, 0xD8, 0xFF]) ||
      at(0, const [0x89, 0x50, 0x4E, 0x47]) ||
      at(0, const [0x47, 0x49, 0x46, 0x38]) ||
      (at(0, const [0x52, 0x49, 0x46, 0x46]) &&
          at(8, const [0x57, 0x45, 0x42, 0x50]));
}

/// Why [image] cannot be attached, or `null` when it can.
String? imageProblem(PickedImage image) {
  if (!_isImage(image.bytes)) {
    return '${image.name} bukan gambar JPG, PNG, WebP, atau GIF.';
  }
  if (image.bytes.length > maxImageBytes) {
    return '${image.name} lebih dari 5 MB.';
  }
  return null;
}

/// Why [link] cannot be added to [added], or `null` when it can.
String? linkProblem(String link, List<String> added) {
  if (link.length > maxLinkLength) {
    return 'Tautan maksimal $maxLinkLength karakter.';
  }
  final uri = Uri.tryParse(link);
  if (uri == null ||
      !(uri.isScheme('http') || uri.isScheme('https')) ||
      uri.host.isEmpty ||
      link.contains(' ')) {
    return 'Tempel tautan lengkap yang diawali http:// atau https://.';
  }
  if (added.contains(link)) return 'Tautan itu udah ditambahin.';
  return null;
}
