import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../accounts/state/auth_scope.dart';
import '../models/feed_post.dart';

/// Photos picked from the gallery, several at once.
Future<List<XFile>> pickPhotosFromGallery() =>
    ImagePicker().pickMultiImage(maxWidth: 2000, imageQuality: 85);

/// Writing a post on its own page, like Twitter's composer: who you are, a
/// big field with the keyboard already open, photos below it, and "Posting"
/// that wakes up only once there is something to say.
class PostComposerScreen extends StatefulWidget {
  static const maxLength = 2000;
  static const maxPhotos = 10;

  /// Replaced in tests, since there is no gallery there.
  static Future<List<XFile>> Function() photoPicker = pickPhotosFromGallery;

  final Future<FeedPost> Function(String content, List<XFile> images) onSubmit;

  const PostComposerScreen({super.key, required this.onSubmit});

  @override
  State<PostComposerScreen> createState() => _PostComposerScreenState();
}

class _PostComposerScreenState extends State<PostComposerScreen> {
  final _text = TextEditingController();
  final List<XFile> _images = [];
  final List<Uint8List> _previews = [];
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _hasDraft => _text.text.trim().isNotEmpty || _images.isNotEmpty;
  bool get _canPost => !_sending && _text.text.trim().isNotEmpty;

  Future<void> _addPhotos() async {
    final List<XFile> picked;
    try {
      picked = await PostComposerScreen.photoPicker();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Foto tidak bisa dibuka.');
      }
      return;
    }
    if (picked.isEmpty || !mounted) return;
    final room = PostComposerScreen.maxPhotos - _images.length;
    final taken = picked.take(room).toList();
    final previews = [for (final photo in taken) await photo.readAsBytes()];
    if (!mounted) return;
    setState(() {
      _images.addAll(taken);
      _previews.addAll(previews);
      _error = picked.length > room
          ? 'Maksimal ${PostComposerScreen.maxPhotos} foto per postingan.'
          : null;
    });
  }

  void _removePhoto(int index) => setState(() {
    _images.removeAt(index);
    _previews.removeAt(index);
    _error = null;
  });

  Future<void> _post() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final post = await widget.onSubmit(_text.text.trim(), List.of(_images));
      if (mounted) Navigator.pop(context, post);
    } on FeedApiException catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = error.message;
        });
      }
    }
  }

  Future<void> _close() async {
    if (!_hasDraft || _sending) {
      Navigator.pop(context);
      return;
    }
    final discard = await showConfirmSheet(
      context,
      title: 'Buang postingan ini?',
      message: 'Tulisan dan fotomu belum terkirim, nanti hilang.',
      confirmLabel: 'Buang',
      cancelLabel: 'Lanjut nulis',
      danger: true,
    );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final user = auth.user;
    final remaining = PostComposerScreen.maxLength - _text.text.length;
    return PopScope(
      canPop: !_hasDraft || _sending,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            key: const Key('composer-close'),
            tooltip: 'Tutup',
            icon: const Icon(LucideIcons.x),
            onPressed: _close,
          ),
          title: const Text('Postingan baru'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                key: const Key('composer-post'),
                onPressed: _canPost ? _post : null,
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Posting'),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(
                        name: user?.displayName ?? '',
                        imageUrl: user?.avatarUrl ?? '',
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          key: const Key('composer-text'),
                          controller: _text,
                          autofocus: true,
                          minLines: 4,
                          maxLines: null,
                          maxLength: PostComposerScreen.maxLength,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(fontSize: 18, height: 1.4),
                          decoration: const InputDecoration(
                            hintText: 'Apa kabar hijau hari ini?',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            counterText: '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_previews.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 130,
                      // Ten at most, so every one can be built at once
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < _previews.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Stack(
                                  key: Key('composer-photo-$i'),
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.memory(
                                        _previews[i],
                                        width: 130,
                                        height: 130,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          width: 130,
                                          height: 130,
                                          color: AppColors.neutral400,
                                          child: const Icon(LucideIcons.image),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        key: Key('composer-remove-$i'),
                                        onTap: () => _removePhoto(i),
                                        child: const CircleAvatar(
                                          radius: 12,
                                          backgroundColor: Colors.black54,
                                          child: Icon(
                                            LucideIcons.x,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.tertiary900),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.neutral400)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('composer-add-photo'),
                      tooltip: 'Tambah foto',
                      onPressed:
                          _sending ||
                              _images.length >= PostComposerScreen.maxPhotos
                          ? null
                          : _addPhotos,
                      icon: const Icon(
                        LucideIcons.image,
                        color: AppColors.secondary600,
                      ),
                    ),
                    const Spacer(),
                    if (_text.text.length >= PostComposerScreen.maxLength - 100)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '$remaining',
                          key: const Key('composer-remaining'),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: remaining <= 20
                                ? AppColors.tertiary900
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
