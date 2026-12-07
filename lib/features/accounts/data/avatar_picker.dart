import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum AvatarSource { camera, gallery }

/// Gets a photo from the device. Tests swap [instance] for a fake.
class AvatarPicker {
  static AvatarPicker instance = AvatarPicker();

  /// The photo's bytes, or `null` when the user backs out. Throws when the
  /// camera or gallery cannot be used.
  Future<Uint8List?> pick(AvatarSource source) async {
    final file = await ImagePicker().pickImage(
      source: source == AvatarSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Plenty for a 512px crop, without decoding a huge photo
      maxWidth: 2048,
      maxHeight: 2048,
    );
    return file?.readAsBytes();
  }
}
