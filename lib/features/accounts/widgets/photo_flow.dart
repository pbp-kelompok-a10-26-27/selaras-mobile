import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../data/auth_api.dart';
import '../data/avatar_picker.dart';
import '../screens/avatar_crop_screen.dart';
import '../state/profile_controller.dart';

enum _PhotoAction { camera, gallery, remove }

/// The whole "change my photo" journey: choose a source, crop, upload; or
/// remove the current photo.
Future<void> changeProfilePhoto(
  BuildContext context,
  ProfileController profile,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final hasPhoto = profile.auth.user?.avatarUrl.isNotEmpty ?? false;

  final action = await showOptionSheet<_PhotoAction>(
    context,
    title: 'Foto profil',
    options: [
      const SheetOption(
        value: _PhotoAction.camera,
        label: 'Ambil dari kamera',
        icon: LucideIcons.camera,
      ),
      const SheetOption(
        value: _PhotoAction.gallery,
        label: 'Pilih dari galeri',
        icon: LucideIcons.image,
      ),
      if (hasPhoto)
        const SheetOption(
          value: _PhotoAction.remove,
          label: 'Hapus foto',
          icon: LucideIcons.trash2,
          danger: true,
        ),
    ],
  );
  if (action == null || !context.mounted) return;

  if (action == _PhotoAction.remove) {
    await _remove(context, profile, messenger);
    return;
  }

  try {
    final photo = await AvatarPicker.instance.pick(
      action == _PhotoAction.camera
          ? AvatarSource.camera
          : AvatarSource.gallery,
    );
    if (photo == null) return;

    final uploaded = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AvatarCropScreen(photo: photo, onUse: profile.uploadAvatar),
      ),
    );
    if (uploaded == true) {
      showToast(
        messenger,
        title: 'Foto barumu udah kepasang',
        message: 'Kelihatan makin kece!',
      );
    }
  } on Exception catch (error) {
    // Denied permission, no camera on this device, unreadable file
    debugPrint('Could not get a photo: ${error.runtimeType}');
    showToast(
      messenger,
      type: ToastType.warning,
      title: 'Fotonya belum bisa diambil',
      message: 'Cek izin kamera atau galeri, terus coba lagi, ya.',
    );
  }
}

Future<void> _remove(
  BuildContext context,
  ProfileController profile,
  ScaffoldMessengerState messenger,
) async {
  final sure = await showConfirmSheet(
    context,
    title: 'Hapus foto profil?',
    message: 'Nanti fotomu diganti inisial nama. Bisa pasang lagi kapan aja.',
    confirmLabel: 'Hapus',
    danger: true,
  );
  if (!sure) return;

  try {
    await profile.removeAvatar();
    showToast(
      messenger,
      title: 'Foto profil udah dihapus',
      message: 'Kamu bisa pasang foto baru kapan aja.',
    );
  } on AuthException catch (error) {
    showToast(
      messenger,
      type: ToastType.warning,
      title: 'Belum kehapus',
      message: error.message,
    );
  }
}
