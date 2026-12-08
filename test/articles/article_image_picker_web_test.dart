@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/features/articles/data/article_image_picker.dart';
import 'package:selaras_mobile/features/articles/models/article_draft.dart';
import 'package:web/web.dart' as web;

import 'fixtures.dart';

web.HTMLInputElement currentInput() =>
    web.document.querySelector('input[type=file]')! as web.HTMLInputElement;

void selectFile(Uint8List bytes, String name) {
  final input = currentInput();
  final transfer = web.DataTransfer();
  transfer.items.add(web.File([bytes.toJS].toJS, name));
  input.files = transfer.files;
  input.dispatchEvent(web.Event('change'));
}

void main() {
  test('loads selected bytes when Chrome blocks blob URL requests', () async {
    final policy = web.HTMLMetaElement()
      ..httpEquiv = 'Content-Security-Policy'
      ..content = 'connect-src ws: wss:';
    web.document.head!.appendChild(policy);

    final selection = pickArticleImage();
    expect(currentInput().accept, '.jpg,.jpeg,.png,.webp,.gif');
    selectFile(pngBytes, 'cover.png');

    final image = (await selection)!;
    expect(image.name, 'cover.png');
    expect(image.bytes, pngBytes);
    expect(validateImageSelection(image), isNull);
    expect(web.document.querySelector('input[type=file]'), isNull);
  });

  test('cancel closes the picker without returning an image', () async {
    final selection = pickArticleImage();
    currentInput().dispatchEvent(web.Event('cancel'));
    expect(await selection, isNull);
    expect(web.document.querySelector('input[type=file]'), isNull);
  });

  test('rejects a selected file larger than 5 MB', () async {
    final selection = pickArticleImage();
    final result = expectLater(
      selection,
      throwsA(isA<ArticleImageException>()),
    );
    selectFile(Uint8List(ArticleImage.maxBytes + 1), 'besar.png');
    await result;
    expect(web.document.querySelector('input[type=file]'), isNull);
  });
}
