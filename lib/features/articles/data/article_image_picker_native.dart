import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../models/article_draft.dart';

Future<({String name, int size, Future<Uint8List> Function() readBytes})?>
openArticleImage() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Gambar artikel',
        extensions: ArticleImage.extensions,
        mimeTypes: ['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
        uniformTypeIdentifiers: [
          'public.jpeg',
          'public.png',
          'org.webmproject.webp',
          'com.compuserve.gif',
        ],
      ),
    ],
  );
  if (file == null) return null;
  return (
    name: file.name,
    size: await file.length(),
    readBytes: file.readAsBytes,
  );
}
