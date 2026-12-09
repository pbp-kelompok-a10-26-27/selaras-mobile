import 'package:image_picker/image_picker.dart';

import '../models/ticket.dart';

enum AttachmentSource { camera, gallery }

/// Gets screenshots from the device. Tests swap [instance] for a fake.
class AttachmentPicker {
  static AttachmentPicker instance = AttachmentPicker();

  /// Up to [limit] pictures; empty when the user backs out. Throws when the
  /// camera or gallery cannot be used.
  Future<List<PickedImage>> pick(AttachmentSource source, int limit) async {
    final picker = ImagePicker();
    // Keeps screenshots readable while staying well under the upload limit
    const side = 2048.0;
    final List<XFile> files;
    // The multi picker refuses a limit below two
    if (source == AttachmentSource.gallery && limit > 1) {
      files = await picker.pickMultiImage(
        maxWidth: side,
        maxHeight: side,
        limit: limit,
      );
    } else {
      final file = await picker.pickImage(
        source: source == AttachmentSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: side,
        maxHeight: side,
      );
      files = [?file];
    }
    return [
      for (final file in files.take(limit))
        PickedImage(file.name, await file.readAsBytes()),
    ];
  }
}
