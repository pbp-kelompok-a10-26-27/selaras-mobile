import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../models/article_draft.dart';

Future<({String name, int size, Future<Uint8List> Function() readBytes})?>
openArticleImage() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = ArticleImage.extensions
        .map((extension) => '.$extension')
        .join(',')
    ..style.display = 'none';
  final selected = Completer<web.File?>();
  final change = input.onChange.listen(
    (_) => selected.complete(input.files?.item(0)),
  );
  final cancel = const web.EventStreamProvider<web.Event>('cancel')
      .forTarget(input)
      .listen((_) => selected.complete(null));
  web.document.body!.appendChild(input);

  final web.File? file;
  try {
    input.click();
    file = await selected.future;
  } finally {
    input.remove();
    unawaited(change.cancel());
    unawaited(cancel.cancel());
  }

  if (file == null) return null;
  final web.File selectedFile = file;
  // Read the selected File directly. Browser XFile reopens a blob URL with XHR,
  // which can be blocked by the page's connect-src policy.
  return (
    name: file.name,
    size: file.size,
    readBytes: () async =>
        (await selectedFile.arrayBuffer().toDart).toDart.asUint8List(),
  );
}
