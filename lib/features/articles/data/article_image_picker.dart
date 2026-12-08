import '../models/article_draft.dart';
import 'article_image_picker_native.dart'
    if (dart.library.js_interop) 'article_image_picker_web.dart'
    as platform;

class ArticleImageException implements Exception {
  final String message;

  const ArticleImageException(this.message);
}

Future<ArticleImage?> pickArticleImage() async {
  final file = await platform.openArticleImage();
  if (file == null) return null;

  if (file.size > ArticleImage.maxBytes) {
    throw const ArticleImageException('Ukuran gambar maksimal 5 MB.');
  }

  return ArticleImage(name: file.name, bytes: await file.readBytes());
}

String? validateImageSelection(ArticleImage image) {
  if (image.bytes.length > ArticleImage.maxBytes) {
    return 'Ukuran gambar maksimal 5 MB.';
  }
  final extension = image.name.split('.').last.toLowerCase();
  final bytes = image.bytes;
  bool matches(List<int> signature, {int offset = 0}) =>
      bytes.length >= offset + signature.length &&
      signature.indexed.every((byte) => bytes[offset + byte.$1] == byte.$2);

  final validType = switch (extension) {
    'jpg' || 'jpeg' => matches([0xff, 0xd8, 0xff]),
    'png' => matches([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    'gif' => matches('GIF87a'.codeUnits) || matches('GIF89a'.codeUnits),
    'webp' => matches('RIFF'.codeUnits) && matches('WEBP'.codeUnits, offset: 8),
    _ => false,
  };
  return validType
      ? null
      : 'Pilih gambar JPEG, PNG, WEBP, atau GIF yang valid.';
}
